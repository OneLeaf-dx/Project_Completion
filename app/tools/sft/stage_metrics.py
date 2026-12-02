# -*- coding: utf-8 -*-
"""階段性評測（App 0.8.10）：彙整三位裁判與端到端指標，輸出數字與圖表。

  python stage_metrics.py runs/stage_0810

讀 metrics_items.py、colab/metrics.sh、judge_agy_metrics.py 的輸出與 Claude 的判定（claude_answers.tsv、
rel_claude_out.jsonl、rec_claude_out.jsonl），加上 runs/v61 原有的忠實度判定，寫出：
- stage_metrics.json：全部數字
- fig/*.png：報告用圖
- 終端機印出摘要表

定義（K 是送進模型的切片數；App 每題送 2 筆，前 5 筆由 dump_rankings_test.dart 以 App 的檢索程式排出）：
- 切片相關度：三位裁判各給 0／1／2，取中位數為最終標註；2 分算「相關」
- Hit Rate@K：前 K 筆有相關切片的題數比例；MRR：第一筆相關切片名次的倒數（前 5 筆都沒有記 0）
- NDCG@K：增益 2^分數−1、折損 log2(名次+1)，理想排序取全部 34 筆切片
- Precision@K＝前 K 筆中相關的筆數／K；Recall@K＝前 K 筆中相關的筆數／整個知識庫相關的筆數
- 沒有任何 2 分切片的題目（知識庫沒有答案）不列入 Hit／MRR／Precision／Recall，另外計數
- Context Relevance：App 實際送出的 2 筆切片的平均分數／2（0～1）
- Faithfulness：全部陳述都有切片根據的回答比例（三位裁判）；7B 與 Gemini 另有陳述層級的平均忠實度
- Answer Relevance：回答相關性分數（1／0.5／0）的平均
- Context Recall：標準答案的陳述能由送出的切片支持的比例（47 題固定題）
- 端到端：BERTScore F1（bert-base-chinese，基準線縮放）、語意相似度（bge-large-zh-v1.5 餘弦）、
  ROUGE-L F1 與 BLEU-4（都以字為單位；英數字串與標點各算一個 token）
"""
import collections
import csv
import json
import math
import os
import random
import re
import sys

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib import font_manager  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = ['v6', 'v6.1-q8_0']
LABEL = {'v6': 'v6（0.8.8 預設）', 'v6.1-q8_0': 'v6.1 Q8_0（0.8.10 預設）'}
JUDGES = ['7b', 'agy', 'claude']
JUDGE_NAME = {'7b': 'Qwen2.5-7B', 'agy': 'Gemini 3.8 Flash High', 'claude': 'Claude Opus 5.5'}
DUP = 'Xiaomi/20261007-190849_03_Sooty_Mold_00000'  # Xiaomi 重做的 03，與 0.8.9 人工判讀相同不列入
KS = (1, 2, 3, 5)

# 圖表：淺色版面，系列顏色依實體固定（validate_palette.js 驗證過）
SURFACE, INK, INK2, GRID = '#fcfcfb', '#0b0b0b', '#52514e', '#e4e3df'
COLOR = {'v6.1-q8_0': '#2a78d6', 'v6': '#eb6834'}
BLUE_RAMP = ['#f0efec', '#cde2fb', '#9ec5f4', '#6da7ec', '#3987e5', '#256abf', '#184f95', '#0d366b']


def jl(path):
    return [json.loads(l) for l in open(path, encoding='utf-8') if l.strip()] if os.path.exists(path) else []


def mean(xs):
    xs = [x for x in xs if x is not None]
    return sum(xs) / len(xs) if xs else None


def boot_ci(xs, n=2000, seed=0):
    xs = [x for x in xs if x is not None]
    if not xs:
        return None
    rnd = random.Random(seed)
    ms = sorted(sum(rnd.choice(xs) for _ in xs) / len(xs) for _ in range(n))
    return ms[int(0.025 * n)], ms[int(0.975 * n) - 1]


# ---------------- 檢索 ----------------

def retrieval(run):
    questions = json.load(open(os.path.join(run, 'questions.json'), encoding='utf-8'))
    slices = [s['id'] for s in jl(os.path.join(run, 'kb_slices.jsonl'))]
    labels = {j: {} for j in JUDGES}
    for j, name in (('7b', 'rel_7b_out'), ('agy', 'rel_agy_out'), ('claude', 'rel_claude_out')):
        for r in jl(os.path.join(run, f'{name}.jsonl')):
            if r.get('grade') in (0, 1, 2):
                labels[j][r['key']] = r['grade']
    final = {}
    for pid in questions:
        for s in slices:
            k = f'rel|{pid}|{s}'
            gs = [labels[j][k] for j in JUDGES if k in labels[j]]
            final[k] = sorted(gs)[len(gs) // 2] if len(gs) == 3 else (round(mean(gs)) if gs else 0)
    coverage = {j: len(labels[j]) for j in JUDGES}

    def scores(lab, thr=2):
        per_q = {}
        for pid, q in questions.items():
            g = {s: lab.get(f'rel|{pid}|{s}', 0) for s in slices}
            ranked = q['ranked']
            rel = {s for s, v in g.items() if v >= thr}
            ideal = sorted(g.values(), reverse=True)
            row = {'n_rel': len(rel), 'ctx_rel': mean([g[s] / 2 for s in q['slices']])}
            for k in KS:
                top = ranked[:k]
                dcg = sum((2 ** g[s] - 1) / math.log2(i + 2) for i, s in enumerate(top))
                idcg = sum((2 ** v - 1) / math.log2(i + 2) for i, v in enumerate(ideal[:k]))
                row[f'ndcg@{k}'] = dcg / idcg if idcg else None
                if rel:
                    hit = [s for s in top if s in rel]
                    row[f'hit@{k}'] = 1.0 if hit else 0.0
                    row[f'p@{k}'] = len(hit) / k
                    row[f'r@{k}'] = len(hit) / len(rel)
            if rel:
                rank = next((i + 1 for i, s in enumerate(ranked[:5]) if s in rel), None)
                row['mrr'] = 1 / rank if rank else 0.0
            per_q[pid] = row
        return per_q

    def summarize(per_q, ids=None):
        ids = ids or list(per_q)
        keys = ['ctx_rel', 'mrr'] + [f'{m}@{k}' for m in ('hit', 'ndcg', 'p', 'r') for k in KS]
        out = {k: mean([per_q[i].get(k) for i in ids]) for k in keys}
        out['n'] = len(ids)
        out['n_with_rel'] = sum(1 for i in ids if per_q[i]['n_rel'])
        return out

    per_q = scores(final)
    subsets = {
        '全部': list(questions),
        '固定題（自動提問與卡片）': [p for p, q in questions.items() if q['set'] == '固定'],
        '新問法（打字）': [p for p, q in questions.items() if q['kind'] == '打字'],
        '問別種病蟲害': [p for p, q in questions.items() if q['kind'] == '問別種'],
    }
    by_topic = collections.defaultdict(list)
    for p, q in questions.items():
        by_topic[q['display'] if q['kind'] != '問別種' else '問別種病蟲害'].append(p)
    res = {
        'coverage': coverage,
        'final': {name: summarize(per_q, ids) for name, ids in subsets.items()},
        'final_ge1': summarize(scores(final, thr=1)),
        'per_judge': {j: summarize(scores(labels[j])) for j in JUDGES},
        'by_topic': {t: summarize(per_q, ids) for t, ids in by_topic.items()},
        'no_relevant': [p for p in questions if per_q[p]['n_rel'] == 0],
        'misses': [p for p in questions if per_q[p]['n_rel'] and per_q[p].get('hit@2') == 0],
        'label_dist': {j: dict(collections.Counter(labels[j].values())) for j in JUDGES},
        'final_dist': dict(collections.Counter(final.values())),
    }
    # 裁判一致性：完全一致比例與二次加權 kappa
    agree = {}
    for a, b in (('7b', 'agy'), ('7b', 'claude'), ('agy', 'claude')):
        ks = [k for k in labels[a] if k in labels[b]]
        if not ks:
            continue
        xs, ys = [labels[a][k] for k in ks], [labels[b][k] for k in ks]
        agree[f'{a}-{b}'] = {'n': len(ks), 'exact': mean([x == y for x, y in zip(xs, ys)]), 'kappa_w': weighted_kappa(xs, ys)}
    res['agreement'] = agree
    return res, per_q, questions


def weighted_kappa(xs, ys, cats=(0, 1, 2)):
    n = len(xs)
    idx = {c: i for i, c in enumerate(cats)}
    k = len(cats)
    obs = [[0] * k for _ in range(k)]
    for x, y in zip(xs, ys):
        obs[idx[x]][idx[y]] += 1
    rx = [sum(obs[i]) for i in range(k)]
    ry = [sum(obs[i][j] for i in range(k)) for j in range(k)]
    w = [[((i - j) ** 2) / ((k - 1) ** 2) for j in range(k)] for i in range(k)]
    num = sum(w[i][j] * obs[i][j] for i in range(k) for j in range(k))
    den = sum(w[i][j] * rx[i] * ry[j] / n for i in range(k) for j in range(k))
    return 1 - num / den if den else None


# ---------------- 生成 ----------------

def generation(run):
    v61 = os.path.join(HERE, 'runs', 'v61')
    claude = {r['key'][3:]: r for r in csv.DictReader(open(os.path.join(run, 'claude_answers.tsv'), encoding='utf-8'), delimiter='\t')}
    faith = {'7b': {}, 'agy': {}}
    for r in jl(os.path.join(v61, 'judge_out.jsonl')) + jl(os.path.join(run, 'faith_7b_out.jsonl')):
        faith['7b'][r['key']] = r
    for r in jl(os.path.join(v61, 'judge_agy_out.jsonl')):
        faith['agy'][r['key']] = r
    ans = {'7b': {r['key'][3:]: r.get('score') for r in jl(os.path.join(run, 'ans_7b_out.jsonl'))},
           'agy': {r['key'][3:]: r.get('score') for r in jl(os.path.join(run, 'ans_agy_out.jsonl'))},
           'claude': {k: float(r['ansrel']) for k, r in claude.items()}}

    def all_supported(r):
        cl = r.get('claims') or []
        return 1.0 if cl and all(c.get('supported') is True for c in cl) else 0.0

    groups = {}
    for m in MODELS:
        groups[f'電腦 88 題｜{m}'] = [k for k in claude if k.startswith(f'eval|{m}|')]
    groups['手機 0.8.8｜v6'] = [k for k in claude if k.startswith('device|0.8.8|')]
    groups['手機 0.8.9｜v6.1-q8_0'] = [k for k in claude if k.startswith('device|0.8.9|') and DUP not in k]
    out = {}
    for g, keys in groups.items():
        row = {'n': len(keys)}
        for j in ('7b', 'agy'):
            rs = [faith[j].get(k) for k in keys]
            row[f'faith_all_{j}'] = mean([all_supported(r) if r else None for r in rs])
            row[f'faith_score_{j}'] = mean([r.get('score') if r else None for r in rs])
            row[f'faith_cov_{j}'] = sum(1 for r in rs if r)
        row['faith_all_claude'] = mean([float(claude[k]['faith']) for k in keys])
        for j in JUDGES:
            row[f'ansrel_{j}'] = mean([ans[j].get(k) for k in keys])
            row[f'ansrel_cov_{j}'] = sum(1 for k in keys if ans[j].get(k) is not None)
        row['faith_all_mean3'] = mean([row['faith_all_7b'], row['faith_all_agy'], row['faith_all_claude']])
        row['ansrel_mean3'] = mean([row[f'ansrel_{j}'] for j in JUDGES])
        row['faith_ci_claude'] = boot_ci([float(claude[k]['faith']) for k in keys])
        out[g] = row
    # 三位裁判在忠實度（全部陳述有根據）上的一致性
    agree = {}
    keys = [k for k in claude if DUP not in k]
    vals = {'claude': {k: float(claude[k]['faith']) for k in keys},
            '7b': {k: all_supported(faith['7b'][k]) for k in keys if k in faith['7b']},
            'agy': {k: all_supported(faith['agy'][k]) for k in keys if k in faith['agy']}}
    for a, b in (('7b', 'agy'), ('7b', 'claude'), ('agy', 'claude')):
        ks = [k for k in vals[a] if k in vals[b]]
        agree[f'{a}-{b}'] = {'n': len(ks), 'exact': mean([vals[a][k] == vals[b][k] for k in ks])}
    # 電腦 88 題 v6.1 Q8_0 − v6：每題取三位裁判的平均，配對 bootstrap（5,000 次）
    paired = {}
    ids = sorted({k.split('|')[2] for k in claude if k.startswith('eval|')})
    per = {
        'faith_all': lambda m, i: mean([all_supported(faith['7b'][f'eval|{m}|{i}']), all_supported(faith['agy'][f'eval|{m}|{i}']),
                                        float(claude[f'eval|{m}|{i}']['faith'])]),
        'ansrel': lambda m, i: mean([ans[j].get(f'eval|{m}|{i}') for j in JUDGES]),
    }
    for name, fn in per.items():
        d = [fn('v6.1-q8_0', i) - fn('v6', i) for i in ids]
        rnd = random.Random(0)
        bs = sorted(sum(rnd.choice(d) for _ in d) / len(d) for _ in range(5000))
        paired[name] = {'diff': mean(d), 'ci95': (bs[125], bs[4874]), 'better': sum(x > 0 for x in d), 'worse': sum(x < 0 for x in d)}
    rec = {}
    for j, name in (('7b', 'rec_7b_out'), ('agy', 'rec_agy_out'), ('claude', 'rec_claude_out')):
        rs = jl(os.path.join(run, f'{name}.jsonl'))
        rec[j] = {'mean': mean([r.get('score') for r in rs]), 'n': sum(1 for r in rs if r.get('score') is not None)}
    return {'groups': out, 'faith_agreement': agree, 'context_recall': rec, 'paired_eval': paired}


# ---------------- 端到端 ----------------

TOKEN = re.compile(r'[\u3400-\u9fff\uf900-\ufaff]|[A-Za-z0-9.%]+|[^\sA-Za-z0-9.%\u3400-\u9fff\uf900-\ufaff]')


def toks(text):
    return TOKEN.findall(text or '')


def lcs(a, b):
    prev = [0] * (len(b) + 1)
    for x in a:
        cur = [0]
        for j, y in enumerate(b):
            cur.append(prev[j] + 1 if x == y else max(prev[j + 1], cur[j]))
        prev = cur
    return prev[-1]


def rouge_l(c, r):
    a, b = toks(c), toks(r)
    if not a or not b:
        return 0.0
    m = lcs(a, b)
    if not m:
        return 0.0
    p, rc = m / len(a), m / len(b)
    return 2 * p * rc / (p + rc)


def ngrams(ts, n):
    return collections.Counter(tuple(ts[i:i + n]) for i in range(len(ts) - n + 1))


def bleu(cands, refs, smooth=False):
    """BLEU-4，cands／refs 為 token 串列的串列；smooth 時對 0 計數加 1（Chen & Cherry method 1 的簡化），用於單句"""
    match, total = [0] * 4, [0] * 4
    clen = rlen = 0
    for c, r in zip(cands, refs):
        clen += len(c)
        rlen += len(r)
        for n in range(1, 5):
            cn, rn = ngrams(c, n), ngrams(r, n)
            match[n - 1] += sum(min(v, rn[g]) for g, v in cn.items())
            total[n - 1] += max(len(c) - n + 1, 0)
    if smooth:
        precs = [(m + 1) / (t + 1) if n else m / t for n, (m, t) in enumerate(zip(match, total)) if t]
    else:
        if not all(match) or not all(total):
            return 0.0
        precs = [m / t for m, t in zip(match, total)]
    if len(precs) < 4 or min(precs) == 0:
        return 0.0
    bp = 1.0 if clen > rlen else math.exp(1 - rlen / clen) if clen else 0.0
    return bp * math.exp(sum(math.log(p) for p in precs) / 4)


def end_to_end(run):
    pairs = jl(os.path.join(run, 'e2e_pairs.jsonl'))
    model_out = {r['key']: r for r in jl(os.path.join(run, 'e2e_model_out.jsonl'))}
    for p in pairs:
        p['rouge_l'] = rouge_l(p['candidate'], p['reference'])
        p['bleu_sent'] = bleu([toks(p['candidate'])], [toks(p['reference'])], smooth=True)
        p.update({k: v for k, v in model_out.get(p['key'], {}).items() if k != 'key'})
    groups = collections.OrderedDict()
    for g in ('eval', 'seeds'):
        for m in MODELS:
            groups[f'{g}|{m}'] = [p for p in pairs if p['group'] == g and p['model'] == m]
            groups[f'{g}|{m}|不含改寫 7 題'] = [p for p in pairs if p['group'] == g and p['model'] == m and not p['rewritten_v61']]
    groups['device 0.8.8|v6'] = [p for p in pairs if p['group'] == 'device 0.8.8']
    groups['device 0.8.9|v6.1-q8_0'] = [p for p in pairs if p['group'] == 'device 0.8.9' and DUP not in p['id']]
    out = {}
    for g, ps in groups.items():
        row = {'n': len(ps), 'bleu_corpus': bleu([toks(p['candidate']) for p in ps], [toks(p['reference']) for p in ps])}
        for k in ('bertscore_f1', 'bertscore_f1_raw', 'semantic_sim', 'rouge_l', 'bleu_sent'):
            vals = [p.get(k) for p in ps]
            row[k] = mean(vals)
            row[f'{k}_ci'] = boot_ci(vals)
        out[g] = row
    return out, pairs


# ---------------- 圖表 ----------------

def setup_fonts():
    for path in (r'C:\Windows\Fonts\msjh.ttc', r'C:\Windows\Fonts\NotoSansTC-VF.ttf'):
        if os.path.exists(path):
            font_manager.fontManager.addfont(path)
            plt.rcParams['font.family'] = font_manager.FontProperties(fname=path).get_name()
            break
    plt.rcParams.update({
        'figure.facecolor': SURFACE, 'axes.facecolor': SURFACE, 'savefig.facecolor': SURFACE,
        'axes.edgecolor': GRID, 'axes.labelcolor': INK2, 'xtick.color': INK2, 'ytick.color': INK2,
        'text.color': INK, 'axes.grid': True, 'grid.color': GRID, 'grid.linewidth': 0.8,
        'axes.axisbelow': True, 'axes.spines.top': False, 'axes.spines.right': False,
        'font.size': 10, 'axes.titlesize': 11, 'axes.titleweight': 'bold', 'axes.titlelocation': 'left',
    })


def style_axis(ax, ymax=1.0, pct=True):
    ax.set_ylim(0, ymax)
    ax.grid(axis='x', visible=False)
    if pct:
        ax.yaxis.set_major_formatter(matplotlib.ticker.FuncFormatter(lambda v, _: f'{v:.0%}'))


def bar_label(ax, rects, fmt='{:.0%}'):
    for r in rects:
        h = r.get_height()
        ax.text(r.get_x() + r.get_width() / 2, h + 0.015, fmt.format(h), ha='center', va='bottom', fontsize=9, color=INK)


def fig_retrieval(res, path):
    f = res['final']['全部']
    names = ['Hit Rate', 'MRR', 'NDCG', 'Precision', 'Recall', 'Context\nRelevance']
    vals = [f['hit@2'], f['mrr'], f['ndcg@2'], f['p@2'], f['r@2'], f['ctx_rel']]
    fig, ax = plt.subplots(figsize=(7.2, 3.4), dpi=150)
    rects = ax.bar(names, vals, width=0.55, color=COLOR['v6.1-q8_0'], edgecolor=SURFACE, linewidth=2)
    bar_label(ax, rects)
    style_axis(ax, 1.12)
    ax.set_title(f'檢索指標（K＝2，App 實際送出的切片數；{f["n_with_rel"]} 題有相關切片）')
    fig.tight_layout(rect=(0, 0.05, 1, 1))
    fig.text(0.99, 0.01, 'MRR 看前 5 筆；相關＝三位裁判中位數 2 分', ha='right', fontsize=8, color=INK2)
    fig.savefig(path)
    plt.close(fig)


def fig_retrieval_k(res, path):
    f = res['final']['全部']
    fig, axes = plt.subplots(1, 3, figsize=(8.4, 2.8), dpi=150, sharey=True)
    for ax, (m, title) in zip(axes, (('hit', 'Hit Rate@K'), ('r', 'Recall@K'), ('ndcg', 'NDCG@K'))):
        ys = [f[f'{m}@{k}'] for k in KS]
        ax.plot(KS, ys, color=COLOR['v6.1-q8_0'], linewidth=2, marker='o', markersize=6,
                markeredgecolor=SURFACE, markeredgewidth=2)
        for k, y in zip(KS, ys):
            ax.text(k, y + 0.04, f'{y:.0%}', ha='center', fontsize=8.5)
        ax.axvline(2, color=INK2, linewidth=0.8, linestyle=(0, (3, 3)))
        ax.set_xticks(KS)
        ax.set_xlabel('K（虛線＝App 的 2 筆）')
        ax.set_title(title)
        style_axis(ax, 1.12)
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


def fig_by_type(res, path):
    order = ['固定題（自動提問與卡片）', '新問法（打字）', '問別種病蟲害']
    rows = [res['final'][k] for k in order]
    fig, axes = plt.subplots(1, 2, figsize=(8.4, 3.0), dpi=150, sharey=True)
    for ax, (key, title) in zip(axes, (('hit@2', 'Hit Rate@2（只算有相關切片的題）'), ('ctx_rel', 'Context Relevance（全部題目）'))):
        vals = [r[key] or 0 for r in rows]
        rects = ax.barh([f'{k}\n{r["n"]} 題，{r["n_with_rel"]} 題有相關切片' for k, r in zip(order, rows)], vals, height=0.5,
                        color=COLOR['v6.1-q8_0'], edgecolor=SURFACE, linewidth=2)
        for rc, v in zip(rects, vals):
            ax.text(v + 0.02, rc.get_y() + rc.get_height() / 2, f'{v:.0%}', va='center', fontsize=9)
        ax.set_xlim(0, 1.15)
        ax.xaxis.set_major_formatter(matplotlib.ticker.FuncFormatter(lambda v, _: f'{v:.0%}'))
        ax.grid(axis='y', visible=False)
        ax.set_title(title)
    axes[0].invert_yaxis()  # 共用 y 軸，只翻一次
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


def fig_agreement(res, gen, path):
    fig, axes = plt.subplots(1, 2, figsize=(8.0, 3.0), dpi=150)
    pairs = [('7b', 'agy'), ('7b', 'claude'), ('agy', 'claude')]
    names = [f'{JUDGE_NAME[a].split()[0]}\n× {JUDGE_NAME[b].split()[0]}' for a, b in pairs]
    rel = [res['agreement'].get(f'{a}-{b}', {}) for a, b in pairs]
    fai = [gen['faith_agreement'].get(f'{a}-{b}', {}) for a, b in pairs]
    for ax, data, title in ((axes[0], [(r.get('exact') or 0, r.get('kappa_w')) for r in rel], '切片相關度（兩位都判過的切片）'),
                            (axes[1], [(r.get('exact') or 0, None) for r in fai], f'忠實度：全部陳述有根據（{fai[0].get("n", 0)} 則）')):
        vals = [d[0] for d in data]
        rects = ax.bar(names, vals, width=0.5, color=COLOR['v6.1-q8_0'], edgecolor=SURFACE, linewidth=2)
        for rc, (v, kw) in zip(rects, data):
            ax.text(rc.get_x() + rc.get_width() / 2, v + 0.02, f'{v:.0%}' + (f'\nκw={kw:.2f}' if kw is not None else ''),
                    ha='center', va='bottom', fontsize=8.5)
        style_axis(ax, 1.25)
        ax.set_title(title)
        ax.set_ylabel('判定完全一致的比例')
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


def grouped(ax, cats, series, ymax=1.0, fmt='{:.0%}', pct=True):
    """series: [(model, [values])]；每組兩根，顏色跟著模型"""
    n = len(series)
    w = 0.36
    for i, (m, vals) in enumerate(series):
        xs = [x + (i - (n - 1) / 2) * w for x in range(len(cats))]
        rects = ax.bar(xs, [v or 0 for v in vals], width=w, color=COLOR[m], edgecolor=SURFACE, linewidth=2, label=LABEL[m])
        for rc, v in zip(rects, vals):
            if v is not None:
                ax.text(rc.get_x() + rc.get_width() / 2, v + ymax * 0.015, fmt.format(v), ha='center', va='bottom', fontsize=8.5)
    ax.set_xticks(range(len(cats)))
    ax.set_xticklabels(cats)
    style_axis(ax, ymax * 1.15, pct=pct)


def fig_generation(gen, path):
    g = gen['groups']
    fig, axes = plt.subplots(2, 1, figsize=(8.0, 5.6), dpi=150)
    cats = [JUDGE_NAME[j] for j in JUDGES] + ['三位平均']
    for ax, key, title in ((axes[0], 'faith_all', 'Faithfulness：全部陳述都有切片根據的回答比例（電腦 88 題）'),
                           (axes[1], 'ansrel', 'Answer Relevance：回答相關性平均分數（電腦 88 題）')):
        series = []
        for m in MODELS:
            row = g[f'電腦 88 題｜{m}']
            series.append((m, [row[f'{key}_{j}'] for j in JUDGES] + [row[f'{key}_mean3']]))
        grouped(ax, cats, series)
        ax.set_title(title)
    axes[0].legend(loc='upper right', frameon=False, ncol=2, bbox_to_anchor=(1.0, 1.28))
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


def fig_device(gen, path):
    g = gen['groups']
    fig, axes = plt.subplots(1, 2, figsize=(8.4, 3.2), dpi=150, sharey=True)
    cats = [JUDGE_NAME[j].split()[0] for j in JUDGES] + ['平均']
    for ax, key, title in ((axes[0], 'faith_all', 'Faithfulness（手機實測 52 則）'),
                           (axes[1], 'ansrel', 'Answer Relevance（手機實測 52 則）')):
        rows = {'v6': g['手機 0.8.8｜v6'], 'v6.1-q8_0': g['手機 0.8.9｜v6.1-q8_0']}
        grouped(ax, cats, [(m, [rows[m][f'{key}_{j}'] for j in JUDGES] + [rows[m][f'{key}_mean3']]) for m in MODELS])
        ax.set_title(title)
    axes[0].legend(loc='upper left', frameon=False, ncol=2, bbox_to_anchor=(0.0, 1.32), fontsize=8.5)
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


def fig_e2e(e2e, path):
    metrics = [('bertscore_f1', 'BERTScore F1'), ('semantic_sim', '語意相似度'), ('rouge_l', 'ROUGE-L F1'), ('bleu_corpus', 'BLEU-4')]
    cats = ['電腦單次\n（47 題）', '電腦多種子\n（235 則）', '手機實測\n（52 則）']
    keys = {'v6': ['eval|v6', 'seeds|v6', 'device 0.8.8|v6'], 'v6.1-q8_0': ['eval|v6.1-q8_0', 'seeds|v6.1-q8_0', 'device 0.8.9|v6.1-q8_0']}
    fig, axes = plt.subplots(2, 2, figsize=(8.4, 5.6), dpi=150)
    for ax, (k, title) in zip(axes.flat, metrics):
        series = [(m, [e2e[g].get(k) for g in keys[m]]) for m in MODELS]
        top = max(v or 0 for _, vs in series for v in vs)
        grouped(ax, cats, series, ymax=max(top * 1.1, 0.1), fmt='{:.2f}', pct=False)
        ax.set_title(title)
    axes[0][0].legend(loc='upper left', frameon=False, ncol=2, bbox_to_anchor=(0.0, 1.3), fontsize=8.5)
    fig.tight_layout(rect=(0, 0.03, 1, 1))
    fig.text(0.99, 0.005, '與人工審過的標準答案比較；手機 v6 為 0.8.8、v6.1 Q8_0 為 0.8.9', ha='right', fontsize=8, color=INK2)
    fig.savefig(path)
    plt.close(fig)


def fig_accuracy(path):
    """平均正確率（自動評分、Claude、Gemini 三者可直接用比例的平均；數字見 stage_metrics.json 的 average_accuracy）"""
    acc = AVERAGE_ACCURACY
    fig, ax = plt.subplots(figsize=(6.4, 3.0), dpi=150)
    grouped(ax, ['電腦 88 題', '手機實測 52 則'], [(m, [acc['電腦'][m], acc['手機'][m]]) for m in MODELS])
    ax.set_title('平均正確率（自動評分、Claude、Gemini 三者「可直接用」比例的平均）')
    ax.legend(loc='upper left', frameon=False, ncol=2, fontsize=8.5)
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


def fig_latency(path):
    """手機實測速度（中位數，秒；analyze_answers.py 的輸出，同一人同一支手機）"""
    cats = ['自動提問\n總時間', '追問\n總時間', '自動提問\n首字', '追問\n首字']
    fig, axes = plt.subplots(1, 2, figsize=(8.4, 3.2), dpi=150, sharey=True)
    for ax, (phone, rows) in zip(axes, LATENCY.items()):
        grouped(ax, cats, [(m, rows[m]) for m in MODELS], ymax=40, fmt='{:.1f}', pct=False)
        ax.set_title(phone)
        ax.set_ylabel('秒')
    axes[0].legend(loc='upper left', frameon=False, ncol=2, bbox_to_anchor=(0.0, 1.32), fontsize=8.5)
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


LATENCY = {'Samsung Galaxy A33 5G（Exynos 1280）': {'v6': [35.2, 25.1, 14.5, 10.3], 'v6.1-q8_0': [29.9, 23.9, 9.8, 8.7]},
           'Xiaomi 2201116SG（Snapdragon 695）': {'v6': [36.2, 27.9, 14.2, 12.0], 'v6.1-q8_0': [36.8, 34.4, 13.2, 12.1]}}

# 2026-10-07 重算（runs/v61 的自動評分、claude_judge.json、judge_agy_out.jsonl 與 0.8.9 人工判讀；見 APP commit 166b3af）
AVERAGE_ACCURACY = {'電腦': {'v6': 0.708, 'v6.1-q8_0': 0.769}, '手機': {'v6': 0.712, 'v6.1-q8_0': 0.840}}


def main():
    run = sys.argv[1]
    os.makedirs(os.path.join(run, 'fig'), exist_ok=True)
    res, per_q, questions = retrieval(run)
    gen = generation(run)
    e2e, _ = end_to_end(run)
    json.dump({'retrieval': res, 'retrieval_per_question': per_q, 'generation': gen, 'end_to_end': e2e,
               'average_accuracy': AVERAGE_ACCURACY},
              open(os.path.join(run, 'stage_metrics.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    setup_fonts()
    # 檔名依 report 庫 SPECIFICATION §5.3：<對象>_<圖表類型>_<條件>
    fig_path = lambda name: os.path.join(run, 'fig', name + '.png')  # noqa: E731
    slm = 'qwen25_05b_sft_v6_vs_v61_q8_metrics_curve_'
    fig_accuracy(fig_path(slm + 'average_accuracy'))
    fig_retrieval(res, fig_path('citrus_rag_metrics_curve_retrieval_k2'))
    fig_retrieval_k(res, fig_path('citrus_rag_metrics_curve_retrieval_by_k'))
    fig_by_type(res, fig_path('citrus_rag_metrics_curve_retrieval_by_question_type'))
    fig_agreement(res, gen, fig_path('llm_judge_metrics_curve_agreement'))
    fig_generation(gen, fig_path(slm + 'generation_eval'))
    fig_device(gen, fig_path(slm + 'generation_device'))
    fig_e2e(e2e, fig_path(slm + 'end_to_end'))
    fig_latency(fig_path(slm + 'device_latency'))

    f = res['final']['全部']
    print('裁判標註筆數', res['coverage'])
    print(f"檢索（K=2，{f['n_with_rel']}/{f['n']} 題有相關切片）Hit {f['hit@2']:.3f}｜MRR {f['mrr']:.3f}｜NDCG {f['ndcg@2']:.3f}｜"
          f"P {f['p@2']:.3f}｜R {f['r@2']:.3f}｜Context Relevance {f['ctx_rel']:.3f}")
    print('沒有相關切片的題目', res['no_relevant'])
    print('前 2 筆沒撈到相關切片', res['misses'])
    print('相關度一致性', res['agreement'])
    for g, row in gen['groups'].items():
        print(g, {k: (round(v, 3) if isinstance(v, float) else v) for k, v in row.items() if not k.endswith('_ci')})
    print('忠實度一致性', gen['faith_agreement'])
    print('Context Recall', gen['context_recall'])
    print('電腦 88 題 v6.1 − v6（配對 bootstrap）', gen['paired_eval'])
    for g, row in e2e.items():
        print(g, {k: round(v, 3) for k, v in row.items() if isinstance(v, float)}, row['n'])


if __name__ == '__main__':
    main()
