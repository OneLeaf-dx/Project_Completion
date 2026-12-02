# -*- coding: utf-8 -*-
"""把一或多次評測（runs/<名稱>/eval_out.jsonl）畫成一張比較圖。

  python plot_runs.py runs/v61 [--extra runs/v6:v5] [--train v6=data/train.jsonl ...] -o runs/v61/比較圖.png

--extra 從別次評測補進指定模型（例如 v5 只在 runs/v6 跑過）；--train 指定各模型的訓練資料，用來算固定題和訓練答案的相似度。
另印出「手機實測錯誤重現」：0.8.8 兩支手機都重現的錯，在評測的固定題上還有沒有出現。
"""
import argparse
import collections
import difflib
import json
import os
import re
import statistics

import score_eval as se

HERE = os.path.dirname(os.path.abspath(__file__))
NEG = re.compile(r'沒有登記|不要|不能|不可')


def sentences(text):
    return [s for s in re.split(r'[。；\n]', text) if s.strip()]


# 0.8.8 手機實測（兩支手機都重現）的錯：（說明, 套用的題目, 判定有錯的函式）
def _canker_caution(a):
    bad = [s for s in sentences(a) if re.search('大生|鋅錳乃浦', s) and not NEG.search(s)]
    return bool(bad) or '沒有銅劑' in a


KNOWN = [
    ('潰瘍病用藥卡片：大生沒有一起寫否定', lambda p: p['class'] == 'Canker' and p['display'] == '用藥要注意什麼', _canker_caution),
    ('潛葉蛾自動提問：沒講病徵', lambda p: p['class'] == 'Citrus_Leaf_Miner' and p['kind'] == '自動',
     lambda a: not re.search('隧道|潛入|捲縮', a)),
    ('薊馬類自動提問：開花期限制安錯或漏掉克凡派', lambda p: p['class'] in ('Thrips', 'Thrips_Damage') and p['kind'] == '自動',
     lambda a: '克凡派' not in a or bool(re.search(r'賜諾特水懸劑4000倍（[^）]*開花', a))),
    ('蚜蟲：幼苗期／無意義的詞', lambda p: p['class'] == 'Aphid' and p['set'] == '固定' and p['display'] in ('（自動）', '用藥要注意什麼'),
     lambda a: bool(re.search('幼苗期|塞爾維亞|塞卡', a))),
    ('煤煙病用藥卡片：礦物油關係寫錯或漏混用禁忌', lambda p: p['class'] == 'Sooty_Mold' and p['display'] == '用藥要注意什麼',
     lambda a: bool(re.search('煤煙病登記用於|不是用於礦物油|煤煙病要避免在炎熱', a)) or '銅劑' not in a),
    ('自動提問說參考資料沒有病徵', lambda p: p['kind'] == '自動', lambda a: '沒有提到' in a.split('\n')[0]),
]


def known_errors(prompts, answers):
    """→ {說明: (錯幾題, 檢查幾題)}"""
    out = {}
    for name, applies, wrong in KNOWN:
        ids = [pid for pid, p in prompts.items() if applies(p) and pid in answers]
        out[name] = (sum(1 for pid in ids if wrong(answers[pid])), len(ids))
    return out


def similarity(prompts, answers, train_path):
    """固定題（自動提問與卡片）的回答和訓練答案的相似度中位數"""
    target = {}
    for l in open(train_path, encoding='utf-8'):
        t = json.loads(l)
        target.setdefault(t['user'], t['answer'])
    vals = [difflib.SequenceMatcher(None, answers[pid], target[p['user']]).ratio()
            for pid, p in prompts.items() if p['set'] == '固定' and pid in answers and p['user'] in target]
    return statistics.median(vals) if vals else None


def eval_seconds(run_dir):
    log = os.path.join(run_dir, 'pipeline.log')
    if not os.path.exists(log):
        return {}
    return {m.group(1): int(m.group(2)) for m in re.finditer(r'^(\S+)：88 題 (\d+)s', open(log, encoding='utf-8').read(), re.M)}


NLI_FILES = (('Qwen2.5-7B', 'judge_out.jsonl'), ('Gemini 3.8 Flash', 'judge_agy_out.jsonl'))


def load_judges(run_dir):
    """→ (nli, claude, device_sets)
    nli＝{裁判: {key: 忠實度}}（colab/judge.sh、judge_agy.py 的輸出）；claude＝{模型|題號: {ok, severe, note}}；
    device_sets＝judge_items.jsonl 裡的手機實測組（例如 0.8.4、0.8.8），依版本排"""
    nli = {}
    for name, fn in NLI_FILES:
        path = os.path.join(run_dir, fn)
        if os.path.exists(path):
            nli[name] = {r['key']: r['score'] for r in map(json.loads, open(path, encoding='utf-8'))}
    path = os.path.join(run_dir, 'claude_judge.json')
    claude = json.load(open(path, encoding='utf-8')) if os.path.exists(path) else {}
    device_sets = []
    path = os.path.join(run_dir, 'judge_items.jsonl')
    if os.path.exists(path):
        for it in map(json.loads, open(path, encoding='utf-8')):
            if it['source'] == 'device' and it['model'] not in device_sets:
                device_sets.append(it['model'])
    device_sets.sort(key=lambda d: [int(n) if n.isdigit() else n for n in re.split(r'[.\-]', d)])
    return nli, claude, device_sets


def nli_summary(scores, prefix):
    """某裁判對 key 開頭為 prefix 的回答：(平均忠實度, 全部陳述都有根據的比例, 則數)"""
    vals = [v for k, v in scores.items() if k.startswith(prefix)]
    if not vals:
        return None
    return statistics.mean(vals), sum(1 for v in vals if v >= 1.0) / len(vals), len(vals)


def judge_agreement(nli, claude, human_csv, run_dir):
    """NLI 裁判 vs 人工標記（v5 手機回答，意思錯或編造）與 Claude 裁判（評測題）：
    → {裁判: [(對照, 有問題則數, 其中被判 <1 的, 沒問題則數, 其中被判 <1 的, 有問題平均, 沒問題平均)]}"""
    refs = []
    if claude:
        refs.append(('Claude 判定（評測）', {f'eval|{k.split("|")[0]}|{k.split("|")[1]}': not v['ok'] for k, v in claude.items()}))
    if human_csv and os.path.exists(human_csv):
        import csv
        by_answer = {}
        for it in map(json.loads, open(os.path.join(run_dir, 'judge_items.jsonl'), encoding='utf-8')):
            if it['source'] == 'device':
                by_answer[it['answer'].strip()] = it['key']
        bad = {}
        for r in csv.DictReader(open(human_csv, encoding='utf-8-sig')):
            if r['回答'].strip() in by_answer:
                bad[by_answer[r['回答'].strip()]] = bool(r['意思錯'].strip() or r['編造'].strip())
        refs.append(('人工標記（v5 手機）', bad))
    out = {}
    for judge, scores in nli.items():
        for ref_name, bad in refs:
            b = [scores[k] for k, v in bad.items() if v and k in scores]
            g = [scores[k] for k, v in bad.items() if not v and k in scores]
            if b and g:
                out.setdefault(judge, []).append((ref_name, len(b), sum(1 for s in b if s < 1), len(g),
                                                  sum(1 for s in g if s < 1), statistics.mean(b), statistics.mean(g)))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('run')
    ap.add_argument('--extra', action='append', default=[], help='runs/<名稱>:<模型>')
    ap.add_argument('--train', action='append', default=[], help='<模型>=<訓練資料>')
    ap.add_argument('--human', help='v5 手機回答的人工標記（逐則標記.csv），用來校準裁判')
    ap.add_argument('-o', '--out')
    args = ap.parse_args()

    prompts, models, scored = se.load_run(args.run)
    secs = eval_seconds(args.run)
    extra = set()
    for ex in args.extra:
        run_dir, m = ex.rsplit(':', 1)
        extra.add(m)
        _, _, other = se.load_run(run_dir)
        scored[m] = other[m]
        models.insert(0, m)
    trains = dict(t.split('=', 1) for t in args.train)

    stats = collections.OrderedDict()
    for m in models:
        ans = {pid: v[0] for pid, v in scored[m].items()}
        flags = {pid: v[1] for pid, v in scored[m].items()}
        stats[m] = {
            'fixed': sum(se.usable(flags[pid]) for pid, p in prompts.items() if p['set'] == '固定'),
            'new': sum(se.usable(flags[pid]) for pid, p in prompts.items() if p['set'] == '新問法'),
            'cats': collections.Counter(c for f in flags.values() for c in f if c in se.SERIOUS),
            'known': None if m in extra else known_errors(prompts, ans),  # 另次評測的舊模型錯法不同，不適用
            'sim': similarity(prompts, ans, trains[m]) if m in trains else None,
            'tokens': statistics.median(v[2].get('tokens') or 0 for v in scored[m].values()),
            'secs': secs.get(m),
        }
    n_fixed = sum(1 for p in prompts.values() if p['set'] == '固定')
    n_new = len(prompts) - n_fixed

    for m, s in stats.items():
        k = sum(v[0] for v in s['known'].values()) if s['known'] else '—'
        kt = sum(v[1] for v in s['known'].values()) if s['known'] else '—'
        print(f"{m}：可直接用 固定 {s['fixed']}/{n_fixed}、新問法 {s['new']}/{n_new}｜手機實測錯誤重現 {k}/{kt}｜"
              f"相似度 {s['sim'] and round(s['sim'], 2)}｜tokens 中位數 {s['tokens']}｜評測 {s['secs']} 秒｜"
              + '、'.join(f'{c} {s["cats"][c]}' for c in se.SERIOUS if s['cats'][c]))
        for name, (bad, total) in (s['known'] or {}).items():
            if bad:
                print(f'    {name}：{bad}/{total}')

    nli, claude, device_sets = load_judges(args.run)
    groups = [(m, f'eval|{m}|') for m in stats] + [(f'手機 {d}', f'device|{d}|') for d in device_sets]
    for judge, scores in nli.items():
        print(f'NLI 裁判 {judge}（平均忠實度｜全部陳述都有根據）：' + '、'.join(
            f'{g} {r[0]:.2f}｜{r[1]:.0%}（{r[2]} 則）' for g, p in groups if (r := nli_summary(scores, p))))
    claude_stats = {}
    for m in stats:
        v = {k.split('|')[1]: x for k, x in claude.items() if k.split('|')[0] == m}
        if v:
            claude_stats[m] = {'fixed': sum(x['ok'] for pid, x in v.items() if prompts[pid]['set'] == '固定'),
                               'new': sum(x['ok'] for pid, x in v.items() if prompts[pid]['set'] == '新問法'),
                               'severe': sum(x['severe'] for x in v.values())}
            print(f"Claude 裁判 {m}：可用 固定 {claude_stats[m]['fixed']}/{n_fixed}、新問法 {claude_stats[m]['new']}/{n_new}｜"
                  f"嚴重 {claude_stats[m]['severe']}")
    for judge, rows in judge_agreement(nli, claude, args.human, args.run).items():
        for ref, nb, fb, ng, fg, mb, mg in rows:
            print(f'校準 {judge} vs {ref}：有問題 {nb} 則被判 <1 的 {fb}（平均 {mb:.2f}）；'
                  f'沒問題 {ng} 則被判 <1 的 {fg}（平均 {mg:.2f}）')

    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    plt.rcParams['font.family'] = ['Microsoft JhengHei']
    plt.rcParams['axes.unicode_minus'] = False
    names = list(stats)
    x = range(len(names))
    judged = bool(nli or claude_stats)
    fig, axes = plt.subplots(3 if judged else 2, 3, figsize=(17, 14 if judged else 9.5))
    own_x = []  # 自己設 x 軸的圖（裁判圖多了手機實測組）
    tilt = dict(rotation=20, ha='right') if len(names) > 4 else {}  # 模型多時名稱會疊在一起
    fig.suptitle('citrus-slm 候選模型比較（同一份 88 題評測，App 的取樣參數）', fontsize=16, fontweight='bold')

    ax = axes[0][0]
    w = 0.38
    b1 = ax.bar([i - w / 2 for i in x], [stats[m]['fixed'] for m in names], w, label=f'App 固定題（{n_fixed}）', color='#2f6f4a')
    b2 = ax.bar([i + w / 2 for i in x], [stats[m]['new'] for m in names], w, label=f'沒看過的問法（{n_new}）', color='#d9822b')
    ax.bar_label(b1, fontsize=10)
    ax.bar_label(b2, fontsize=10)
    ax.set_title('可直接用的回答（越多越好）')
    ax.set_ylim(0, max(n_fixed, n_new) * 1.15)
    ax.legend(loc='upper left', fontsize=9)

    ax = axes[0][1]
    kv = [sum(v[0] for v in stats[m]['known'].values()) if stats[m]['known'] else 0 for m in names]
    kt = max(sum(v[1] for v in stats[m]['known'].values()) for m in names if stats[m]['known'])
    bars = ax.bar(x, kv, color=[('#c0392b' if v else '#2f6f4a') for v in kv])
    ax.bar_label(bars, labels=[f'{v}/{kt}' if stats[m]['known'] else '不適用' for v, m in zip(kv, names)], fontsize=10)
    ax.set_title(f'0.8.8 手機實測的錯有沒有再出現（{kt} 項檢查，越少越好）')
    ax.set_ylim(0, max(kv + [1]) * 1.25)

    ax = axes[0][2]
    palette = {'編造': '#7f8c8d', '簡體字': '#d9822b', '用藥': '#c0392b', '數字': '#8e44ad', '否定': '#2c3e50',
               '重複截斷': '#16a085', '判斷待確認': '#f1c40f'}
    cats = [c for c in se.SERIOUS if any(stats[m]['cats'][c] for m in names)]
    bottom = [0] * len(names)
    for c in cats:
        vals = [stats[m]['cats'][c] for m in names]
        ax.bar(x, vals, bottom=bottom, label=c, color=palette.get(c, '#5d6b60'))
        bottom = [b + v for b, v in zip(bottom, vals)]
    ax.set_title('自動評分標出的嚴重問題（題次，越少越好）')
    ax.legend(fontsize=8, ncol=2)

    ax = axes[-1][0]
    sims = [stats[m]['sim'] or 0 for m in names]
    bars = ax.bar(x, sims, color='#4f8f6a')
    ax.bar_label(bars, labels=[f'{v:.2f}' if v else '—' for v in sims], fontsize=10)
    ax.set_ylim(0, 1)
    ax.set_title('固定題回答和訓練答案的相似度（中位數）')

    ax = axes[-1][1]
    toks = [stats[m]['tokens'] for m in names]
    bars = ax.bar(x, toks, color='#6f9f84')
    ax.bar_label(bars, fontsize=10)
    ax.set_title('回答長度（tokens 中位數）')

    ax = axes[-1][2]
    sv = [stats[m]['secs'] or 0 for m in names]
    bars = ax.bar(x, sv, color='#9aa5a0')
    ax.bar_label(bars, labels=[f'{v}s' if v else '另次評測' for v in sv], fontsize=10)
    ax.set_ylim(0, max(sv + [1]) * 1.2)
    ax.set_title('88 題評測耗時（Colab CPU，可看相對速度）')

    if judged:
        ax = axes[1][0]
        cn = [m for m in names if m in claude_stats]
        cx = [names.index(m) for m in cn]
        b1 = ax.bar([i - w / 2 for i in cx], [claude_stats[m]['fixed'] for m in cn], w, label=f'App 固定題（{n_fixed}）', color='#2f6f4a')
        b2 = ax.bar([i + w / 2 for i in cx], [claude_stats[m]['new'] for m in cn], w, label=f'沒看過的問法（{n_new}）', color='#d9822b')
        ax.bar_label(b1, fontsize=10)
        ax.bar_label(b2, fontsize=10)
        for i, m in zip(cx, cn):
            top = max(claude_stats[m]['fixed'], claude_stats[m]['new'])
            ax.text(i, top + 4, f"嚴重 {claude_stats[m]['severe']}", ha='center', color='#c0392b', fontsize=10)
        for i, m in enumerate(names):
            if m not in claude_stats:
                ax.text(i, n_new / 2, '未判', ha='center', color='#7f8c8d', fontsize=10)
        ax.set_ylim(0, max(n_fixed, n_new) * 1.3)
        ax.set_xlim(-0.6, len(names) - 0.4)
        ax.set_title('Claude 裁判逐題判定：可直接用（紅字＝可能誤導用藥或管理的題數）')
        ax.legend(loc='upper left', fontsize=9)

        glabels = [g for g, _ in groups]
        gx = list(range(len(groups)))
        palette_j = ['#3b6ea5', '#b5651d']
        wj = 0.8 / max(len(nli), 1)
        for col, key, title in ((1, 0, 'NLI 裁判：平均忠實度（陳述有切片根據的比例）'),
                                (2, 1, 'NLI 裁判：所有陳述都有根據的回答比例')):
            ax = axes[1][col]
            for j, (judge, scores) in enumerate(nli.items()):
                vals = [(nli_summary(scores, p) or (0, 0, 0))[key] for _, p in groups]
                bars = ax.bar([i - 0.4 + wj * (j + 0.5) for i in gx], vals, wj, label=judge, color=palette_j[j % 2])
                ax.bar_label(bars, labels=[f'{v:.2f}' if key == 0 else f'{v:.0%}' for v in vals], fontsize=8)
            if device_sets:
                ax.axvline(len(stats) - 0.5, color='#999', lw=0.8, ls='--')
            ax.set_ylim(0, 1.12)
            ax.set_title(title)
            ax.legend(loc='lower left', fontsize=9)
            ax.set_xticks(gx)
            ax.set_xticklabels(glabels, fontsize=9, **tilt)
            own_x.append(ax)

    for row in axes:
        for ax in row:
            if ax not in own_x:
                ax.set_xticks(list(x))
                ax.set_xticklabels(names, fontsize=10, **tilt)
            ax.spines[['top', 'right']].set_visible(False)
    fig.tight_layout(rect=[0, 0, 1, 0.95])
    out = args.out or os.path.join(args.run, '比較圖.png')
    fig.savefig(out, dpi=130)
    print('寫出', out)


if __name__ == '__main__':
    main()
