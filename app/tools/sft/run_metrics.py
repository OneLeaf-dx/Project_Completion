# -*- coding: utf-8 -*-
"""一次 pipeline 評測（runs/<名稱>）加上平板實測的生成端指標彙整，算法與 stage_metrics.py（階段性評測）相同。

  python run_metrics.py runs/gemma --device D:/Downloads/APP0.9.3test [--mem <dumpsys 記錄>]

輸入：run_metrics_items.py 的輸出、三位裁判的判定（judge_out／faith_7b_out、judge_agy_out、claude_answers.tsv、
ans_7b_out、ans_agy_out）、colab/metrics.sh 的 e2e_model_out.jsonl、average_accuracy.json、claude_judge.json。
輸出：run_metrics.json 與 fig/*.png。檢索類指標與 Context Recall 不隨語言模型改變，從 runs/stage_0810 帶入。
"""
import argparse
import csv
import json
import os
import re
import statistics

import matplotlib
import matplotlib.pyplot as plt

import stage_metrics as sm

HERE = os.path.dirname(os.path.abspath(__file__))
JUDGES = ('7b', 'agy', 'claude')
NAMES = {'v6.1-q8_0': 'SFT v6.1 Q8_0\n（現行，Qwen2.5-0.5B）', 'gemma4-e2b': 'Gemma 4 E2B\nQ4_K_M',
         'gemma4-e2b-q8_0': 'Gemma 4 E2B\nQ8_0', 'gemma3-1b': 'Gemma 3 1B\nQ4_K_M', 'gemma3-1b-q8_0': 'Gemma 3 1B\nQ8_0'}
COLOR = {'v6.1-q8_0': '#8a8f98', 'gemma4-e2b': '#2a78d6', 'gemma4-e2b-q8_0': '#184f95',
         'gemma3-1b': '#eb9b6a', 'gemma3-1b-q8_0': '#c95a1e'}


def all_supported(r):
    cl = (r or {}).get('claims') or []
    return 1.0 if cl and all(c.get('supported') is True for c in cl) else 0.0


def judge_rows(run):
    faith = {'7b': {}, 'agy': {}}
    for name in ('judge_out.jsonl', 'faith_7b_out.jsonl'):
        for r in sm.jl(os.path.join(run, name)):
            faith['7b'][r['key']] = r
    for r in sm.jl(os.path.join(run, 'judge_agy_out.jsonl')):
        faith['agy'][r['key']] = r
    claude = {r['key'][3:]: r for r in csv.DictReader(open(os.path.join(run, 'claude_answers.tsv'), encoding='utf-8'), delimiter='\t')}
    ans = {'7b': {r['key'][3:]: r.get('score') for r in sm.jl(os.path.join(run, 'ans_7b_out.jsonl'))},
           'agy': {r['key'][3:]: r.get('score') for r in sm.jl(os.path.join(run, 'ans_agy_out.jsonl'))},
           'claude': {k: float(r['ansrel']) for k, r in claude.items()}}
    return faith, claude, ans


def group_metrics(keys, faith, claude, ans):
    row = {'n': len(keys)}
    for j in ('7b', 'agy'):
        rs = [faith[j].get(k) for k in keys]
        row[f'faith_all_{j}'] = sm.mean([all_supported(r) if r else None for r in rs])
        row[f'faith_score_{j}'] = sm.mean([r.get('score') if r else None for r in rs])
        row[f'faith_cov_{j}'] = sum(1 for r in rs if r)
    row['faith_all_claude'] = sm.mean([float(claude[k]['faith']) for k in keys])
    for j in JUDGES:
        row[f'ansrel_{j}'] = sm.mean([ans[j].get(k) for k in keys])
        row[f'ansrel_cov_{j}'] = sum(1 for k in keys if ans[j].get(k) is not None)
    row['faith_all_mean3'] = sm.mean([row[f'faith_all_{j}'] for j in JUDGES])
    row['ansrel_mean3'] = sm.mean([row[f'ansrel_{j}'] for j in JUDGES])
    return row


def e2e_metrics(pairs):
    row = {'n': len(pairs), 'bleu_corpus': sm.bleu([sm.toks(p['candidate']) for p in pairs], [sm.toks(p['reference']) for p in pairs])}
    for k in ('bertscore_f1', 'bertscore_f1_raw', 'semantic_sim', 'rouge_l', 'bleu_sent'):
        row[k] = sm.mean([p.get(k) for p in pairs])
    return row


def device_speed(root):
    """平板匯出：每個模型、每種題型（自動提問／卡片）的首字、解碼、總時間中位數"""
    rows = []
    for folder in sorted(os.listdir(root)):
        path = os.path.join(root, folder, 'result.json')
        if not os.path.exists(path):
            continue
        r = json.load(open(path, encoding='utf-8'))
        for t in r['conversation']:
            if t.get('fromModel'):
                s = t['stats']
                rows.append({'model': t['model'].removeprefix('citrus-slm-').removesuffix('.gguf').removesuffix('-q4_k_m'),
                             'kind': '自動提問' if not t.get('displayQuestion') else '卡片',
                             'first_s': s['firstTokenMs'] / 1000, 'total_s': s['totalMs'] / 1000,
                             'tps': s['decodeTokensPerSecond'], 'tokens': s['tokens'],
                             'prefill_tps': (s['promptTokens'] - s['reusedTokens']) / (s['firstTokenMs'] / 1000)})
    out = {}
    for m in sorted({x['model'] for x in rows}):
        for kind in ('自動提問', '卡片', '全部'):
            g = [x for x in rows if x['model'] == m and (kind == '全部' or x['kind'] == kind)]
            out[f'{m}|{kind}'] = {k: statistics.median(x[k] for x in g) for k in ('first_s', 'total_s', 'tps', 'tokens', 'prefill_tps')} | {'n': len(g)}
    return out


def device_memory(log):
    """dumpsys meminfo 的記錄（每行：時間 TOTAL PSS: kB ...）→ 每段的平均與最大（MB）；段落依時間切"""
    if not log or not os.path.exists(log):
        return None
    pts = []
    for line in open(log, encoding='utf-8'):
        m = re.match(r'(\d+):(\d+):(\d+)\s+TOTAL PSS:\s*(\d+)', line)
        if m:
            pts.append((int(m.group(1)) * 3600 + int(m.group(2)) * 60 + int(m.group(3)), int(m.group(4)) / 1024))
    return pts


def setup():
    sm.setup_fonts()
    plt.rcParams.update({'axes.titlesize': 10.5, 'font.size': 9})


def fig_accuracy(acc, models, path):
    fig, ax = plt.subplots(figsize=(7.2, 2.7), dpi=200)
    series = [('自動評分', 0, '#b9bdc4'), ('Claude', 1, '#6da7ec'), ('Gemini（全部陳述有根據）', 2, '#eba26a')]
    w = 0.2
    x = range(len(models))
    for k, (name, idx, color) in enumerate(series):
        ax.bar([i + (k - 1.5) * w for i in x], [acc[m]['全部'][idx] / acc[m]['全部'][3] for m in models], w, label=name, color=color)
    avg = [acc[m]['全部'][4] for m in models]
    b = ax.bar([i + 1.5 * w for i in x], avg, w, label='平均正確率', color=[COLOR[m] for m in models])
    ax.bar_label(b, labels=[f'{v:.1%}' for v in avg], fontsize=8.5, fontweight='bold', padding=1)
    ax.set_xticks(list(x))
    ax.set_xticklabels([NAMES[m] for m in models], fontsize=8)
    sm.style_axis(ax, 1.08)
    ax.legend(loc='upper center', ncol=4, fontsize=7.5, frameon=False, bbox_to_anchor=(0.5, -0.2))
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


def fig_metrics(gen, e2e, models, path):
    metrics = [('Faithfulness\n（三位裁判平均）', lambda m: gen[m]['faith_all_mean3']),
               ('Answer Relevance\n（三位裁判平均）', lambda m: gen[m]['ansrel_mean3']),
               ('BERTScore F1\n（固定題 47）', lambda m: e2e[m]['bertscore_f1']),
               ('語意相似度\n（固定題 47）', lambda m: e2e[m]['semantic_sim']),
               ('ROUGE-L\n（固定題 47）', lambda m: e2e[m]['rouge_l']),
               ('BLEU-4\n（固定題 47）', lambda m: e2e[m]['bleu_corpus'])]
    fig, ax = plt.subplots(figsize=(7.2, 2.8), dpi=200)
    w = 0.16
    for k, m in enumerate(models):
        vals = [fn(m) for _, fn in metrics]
        b = ax.bar([i + (k - 2) * w for i in range(len(metrics))], vals, w, label=NAMES[m].replace('\n', ' '), color=COLOR[m])
        ax.bar_label(b, labels=[f'{v:.2f}' for v in vals], fontsize=6.5, padding=1, rotation=90)
    ax.set_xticks(range(len(metrics)))
    ax.set_xticklabels([n for n, _ in metrics], fontsize=7.5)
    sm.style_axis(ax, 1.12, pct=False)
    ax.legend(loc='upper center', ncol=5, fontsize=6.5, frameon=False, bbox_to_anchor=(0.5, -0.2))
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


def fig_device(speed, mem, path):
    models = ['v6.1-q8_0', 'gemma4-e2b']
    label = {'v6.1-q8_0': 'SFT v6.1 Q8_0（現行）', 'gemma4-e2b': 'Gemma 4 E2B Q4_K_M'}
    fig, axes = plt.subplots(1, 3, figsize=(7.2, 2.5), dpi=200, gridspec_kw={'width_ratios': [1.25, 0.8, 1.1]})
    cats = [('首字（秒）', 'first_s'), ('總時間（秒）', 'total_s')]
    ax = axes[0]
    w = 0.38
    for k, m in enumerate(models):
        vals = [speed[f'{m}|全部'][key] for _, key in cats]
        b = ax.bar([i + (k - 0.5) * w for i in range(len(cats))], vals, w, color=COLOR[m], label=label[m])
        ax.bar_label(b, labels=[f'{v:.1f}' for v in vals], fontsize=7.5, padding=1)
    ax.set_xticks(range(len(cats)))
    ax.set_xticklabels([c for c, _ in cats])
    sm.style_axis(ax, 60, pct=False)
    ax.set_title('每則回答的時間（中位數）')
    ax.legend(fontsize=6.5, frameon=False, loc='upper left')
    ax = axes[1]
    vals = [speed[f'{m}|全部']['tps'] for m in models]
    b = ax.bar(range(len(models)), vals, 0.55, color=[COLOR[m] for m in models])
    ax.bar_label(b, labels=[f'{v:.1f}' for v in vals], fontsize=7.5, padding=1)
    ax.set_xticks(range(len(models)))
    ax.set_xticklabels(['v6.1 Q8_0', 'Gemma 4 E2B'], fontsize=7.5)
    sm.style_axis(ax, 42, pct=False)
    ax.set_title('解碼速度（tok/s）')
    ax = axes[2]
    if mem:
        t0 = mem[0][0]
        ax.plot([(t - t0) / 60 for t, _ in mem], [v / 1024 for _, v in mem], color='#52514e', lw=1)
        for name, lo, hi, color in mem_segments:
            ax.axvspan((lo - t0) / 60, (hi - t0) / 60, color=color, alpha=0.18, lw=0)
            if hi - lo >= 90:  # 太短的段落（例如載入瞬間）不標名稱
                ax.text(((lo + hi) / 2 - t0) / 60, 3.35, name, ha='center', fontsize=6.5, color=INK2)
        ax.set_ylim(0, 3.6)
        ax.set_xlabel('分鐘', fontsize=7.5)
        ax.grid(axis='x', visible=False)
    ax.set_title('App 記憶體（PSS，GB）')
    fig.tight_layout()
    fig.savefig(path)
    plt.close(fig)


INK2 = '#52514e'
mem_segments = []


def main():
    global mem_segments
    ap = argparse.ArgumentParser()
    ap.add_argument('run')
    ap.add_argument('--device', help='adb pull 下來的平板匯出資料夾')
    ap.add_argument('--mem', help='dumpsys meminfo 的記錄')
    ap.add_argument('--mem-segments', default='', help='「名稱=開始-結束」（時:分:秒），以分號分隔')
    args = ap.parse_args()
    run = args.run
    faith, claude, ans = judge_rows(run)
    acc = json.load(open(os.path.join(run, 'average_accuracy.json'), encoding='utf-8'))
    usable = json.load(open(os.path.join(run, 'claude_judge.json'), encoding='utf-8'))
    models = list(acc)
    gen = {m: group_metrics([k for k in claude if k.startswith(f'eval|{m}|')], faith, claude, ans) for m in models}
    pairs = sm.jl(os.path.join(run, 'e2e_pairs.jsonl'))
    model_out = {r['key']: r for r in sm.jl(os.path.join(run, 'e2e_model_out.jsonl'))}
    for p in pairs:
        p['rouge_l'] = sm.rouge_l(p['candidate'], p['reference'])
        p['bleu_sent'] = sm.bleu([sm.toks(p['candidate'])], [sm.toks(p['reference'])], smooth=True)
        p.update({k: v for k, v in model_out.get(p['key'], {}).items() if k != 'key'})
    e2e = {m: e2e_metrics([p for p in pairs if p['group'] == 'eval' and p['model'] == m]) for m in models}
    device = {}
    for label in sorted({k.split('|')[1] for k in claude if k.startswith('device|')}):
        keys = [k for k in claude if k.startswith(f'device|{label}|')]
        device[label] = group_metrics(keys, faith, claude, ans) | {
            'e2e': e2e_metrics([p for p in pairs if p['group'] == f'device {label}'])}
    speed = device_speed(args.device) if args.device else {}
    stage = json.load(open(os.path.join(HERE, 'runs', 'stage_0810', 'stage_metrics.json'), encoding='utf-8'))
    shared = {'retrieval_k2': {k: stage['retrieval']['final']['全部'][k] for k in ('hit@2', 'mrr', 'ndcg@2', 'p@2', 'r@2', 'ctx_rel')},
              'context_recall': {j: stage['generation']['context_recall'][j]['mean'] for j in JUDGES}}
    shared['context_recall']['mean3'] = sm.mean(list(shared['context_recall'].values()))
    severe = {m: sum(v['severe'] for k, v in usable.items() if k.startswith(f'{m}|')) for m in models}
    mem = device_memory(args.mem)
    for seg in filter(None, args.mem_segments.split(';')):
        name, span = seg.split('=')
        lo, hi = (sum(int(x) * f for x, f in zip(t.split(':'), (3600, 60, 1))) for t in span.split('-'))
        mem_segments.append((name, lo, hi, COLOR['gemma4-e2b'] if 'Gemma' in name else COLOR['v6.1-q8_0']))
    mem_summary = {name: {'mean_mb': sm.mean([v for t, v in mem if lo <= t <= hi]), 'max_mb': max(v for t, v in mem if lo <= t <= hi)}
                   for name, lo, hi, _ in mem_segments} if mem else None
    out = {'average_accuracy': acc, 'severe': severe, 'generation': gen, 'end_to_end': e2e, 'device': device,
           'device_speed': speed, 'device_memory': mem_summary, 'shared_from_stage_0810': shared}
    json.dump(out, open(os.path.join(run, 'run_metrics.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

    os.makedirs(os.path.join(run, 'fig'), exist_ok=True)
    setup()
    fig_accuracy(acc, models, os.path.join(run, 'fig', 'average_accuracy.png'))
    fig_metrics(gen, e2e, models, os.path.join(run, 'fig', 'generation_metrics.png'))
    if speed:
        fig_device(speed, mem, os.path.join(run, 'fig', 'device_tablet.png'))

    for m in models:
        g, e = gen[m], e2e[m]
        print(f"{m}：Faithfulness 7B {g['faith_all_7b']:.3f}／Gemini {g['faith_all_agy']:.3f}／Claude {g['faith_all_claude']:.3f}"
              f"（平均 {g['faith_all_mean3']:.3f}）｜Answer Relevance {g['ansrel_7b']:.3f}／{g['ansrel_agy']:.3f}／{g['ansrel_claude']:.3f}"
              f"（平均 {g['ansrel_mean3']:.3f}，覆蓋 {g['ansrel_cov_agy']}）｜BERTScore {e['bertscore_f1']:.3f}｜語意 {e['semantic_sim']:.3f}｜"
              f"ROUGE-L {e['rouge_l']:.3f}｜BLEU {e['bleu_corpus']:.3f}（{e['n']} 對）｜嚴重 {severe[m]}")
    for label, d in device.items():
        print(f"平板 {label}：Faithfulness {d['faith_all_7b']:.2f}／{d['faith_all_agy']:.2f}／{d['faith_all_claude']:.2f}｜"
              f"Answer Relevance {d['ansrel_7b']:.2f}／{d['ansrel_agy']:.2f}／{d['ansrel_claude']:.2f}｜BERTScore {d['e2e']['bertscore_f1']:.3f}｜"
              f"ROUGE-L {d['e2e']['rouge_l']:.3f}（{d['n']} 則）")
    for k, v in speed.items():
        print('速度', k, {kk: round(vv, 2) for kk, vv in v.items()})
    print('記憶體', mem_summary)
    print('沿用', shared)


if __name__ == '__main__':
    main()
