# -*- coding: utf-8 -*-
"""0.8.9 手機實測和 1.0 回歸的同題型比較。

0.8.9 的題組（每張只點「用藥要注意什麼」，02、07 另打兩題）和 1.0 的不同（4 張卡片＋獨立 1、2），
原本的評分不變，這支程式另外把兩邊切成同題型（regression_check.same_as_089）重算，並說明差距從哪裡來。

  python regression_compare.py baseline <A33 匯出資料夾> <Xiaomi 匯出資料夾>
      → runs/v61/device_089_scores.jsonl（0.8.9 逐則的自動評分、Claude、Gemini 判定；不含姓名與回答）
  python regression_compare.py report [runs/<名稱> ...]
      → 印出並寫 runs/regression_compare/results.md（預設比較 runs/regression_100*）

baseline 的來源：自動評分用 regression_check.gather 重算（需要 opencc）；Gemini 是 runs/v61/judge_agy_out.jsonl
的 device|0.8.9 判定；Claude 是 2026-10-07 人工判讀（CLAUDE_BAD_089 以外都可用）。Xiaomi 重做的 03 不列入，
和 0.8.9 的 84.0% 相同。
"""
import argparse
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import regression_check as rc  # noqa: E402

DUP_089 = '20261007-190849_03_Sooty_Mold_00000'  # Xiaomi 重做的 03（同 stage_metrics.DUP）
CLAUDE_BAD_089 = {  # 0.8.9 人工判讀有錯的 7 則（README 已知問題 13）
    'A33': {'01|1', '03|1', '11|2'},
    'Xiaomi': {'03|1', '04|1', '05|1', '11|2'},
}
OUT = os.path.join(HERE, 'runs', 'regression_compare', 'results.md')


def baseline(a33, xiaomi):
    gem = {}
    for l in open(os.path.join(HERE, 'runs', 'v61', 'judge_agy_out.jsonl'), encoding='utf-8'):
        r = json.loads(l)
        if r['key'].startswith('device|0.8.9|'):
            gem[r['key']] = r
    rows = []
    for who, root in (('A33', a33), ('Xiaomi', xiaomi)):
        for it in rc.gather(root, skip=(DUP_089,)):
            if not it['fromModel']:
                continue
            g = gem[f'device|0.8.9|{who}/{it["dir"]}|{it["turn"]}']
            rows.append({'who': who, 'key': it['key'], 'photo': it['photo'], 'turn': it['turn'],
                         'kind': it['kind'], 'question': it['question'], 'auto_usable': bool(it['auto_usable']),
                         'claude': it['key'] not in CLAUDE_BAD_089[who], 'gemini': g['score'] >= 1.0})
    with open(rc.BASELINE_089, 'w', encoding='utf-8', newline='\n') as f:
        for r in rows:
            f.write(json.dumps(r, ensure_ascii=False) + '\n')
    n, a, c, g, avg = rc.accuracy(rows)
    print(f'{len(rows)} 則 → {rc.BASELINE_089}；平均正確率 {avg:.1%}（自動 {a:.1%}、Claude {c:.1%}、Gemini {g:.1%}）')


def load_run(run):
    """runs/<名稱> 的模型回答，補上 claude、gemini 判定（同 regression_check.report）"""
    gem = {r['key']: r for r in map(json.loads, open(os.path.join(run, 'judge_agy_out.jsonl'), encoding='utf-8'))}
    claude = json.load(open(os.path.join(run, 'claude_judge.json'), encoding='utf-8'))
    rows = []
    for l in open(os.path.join(run, 'items.jsonl'), encoding='utf-8'):
        it = json.loads(l)
        if it['fromModel']:
            g = gem.get(it['key'])
            it['claude'] = bool(claude.get(it['key'], {}).get('usable'))
            it['gemini'] = g is not None and g['score'] >= 1.0
            rows.append(it)
    return rows


# 題型列：(標籤, 篩選)；0.8.9 的打字題 kind 是「其他」
KINDS = (
    ('自動提問', lambda it: it['kind'] == '自動'),
    ('用藥要注意什麼', lambda it: it['kind'] == '用藥要注意什麼'),
    ('11 號：日常栽培管理＋平時怎麼預防', lambda it: it['photo'] == '11' and it['kind'] in ('日常栽培管理', '平時怎麼預防')),
    ('要用什麼藥？／採收前多久要停藥？（只有 0.8.9）', lambda it: it['kind'] == '其他'),
    ('怎麼確認是這個病', lambda it: it['kind'] == '怎麼確認是這個病'),
    ('防治方法與用藥時機', lambda it: it['kind'] == '防治方法與用藥時機'),
    ('平時怎麼預防（01～10）', lambda it: it['photo'] != '11' and it['kind'] == '平時怎麼預防'),
    ('獨立 1', lambda it: it['kind'] == '獨立 1'),
    ('獨立 2', lambda it: it['kind'] == '獨立 2'),
)


def report(runs):
    sets = {'0.8.9 A33＋Xiaomi': rc.load_baseline_089()}
    if not sets['0.8.9 A33＋Xiaomi']:
        sys.exit(f'找不到 {rc.BASELINE_089}，先跑 baseline')
    for run in runs:
        rows = load_run(run)
        device = next((it.get('device') for it in rows if it.get('device')), None) or os.path.basename(run)
        sets[f'1.0.0 {device}'] = rows
    pooled = [it for name, rows in sets.items() if name.startswith('1.0.0') for it in rows]

    def cell(sel):
        return f'{rc.accuracy(sel)[4]:.1%}（{len(sel)}）' if sel else '—'

    lines = ['# 0.8.9 手機實測 vs 1.0.0 回歸：同題型比較', '',
             '0.8.9 每張只點「用藥要注意什麼」，02、07 另打「要用什麼藥？」「採收前多久要停藥？」；1.0.0 每張點 4 張卡片，'
             '再打字追問「獨立 1」「獨立 2」。兩次的語言模型（citrus-slm v6.1 Q8_0）與知識庫相同，題組不同，'
             '所以除了原本的評分，另外比同題型（自動提問、「用藥要注意什麼」、11 號背景圖的兩張卡片）。'
             '各台的差距說明在各自的 `results.md`。', '',
             '平均正確率＝自動評分、Claude、Gemini（全部陳述有根據）三者判定可直接用的比例取平均。括號是則數。', '',
             '| 範圍 | 則數 | 自動評分 | Claude | Gemini | 平均正確率 |', '| --- | ---: | ---: | ---: | ---: | ---: |']
    groups = list(sets.items()) + ([('1.0.0 兩台合計', pooled)] if len(runs) > 1 else [])
    for name, rows in groups:
        for label, sel in (('全部（原本的評分）', rows), ('同題型', [it for it in rows if rc.same_as_089(it)]),
                           ('只有這次有的題', [it for it in rows if not rc.same_as_089(it)])):
            n, a, c, g, avg = rc.accuracy(sel)
            lines.append(f'| {name}｜{label} | {n} | {a:.1%} | {c:.1%} | {g:.1%} | **{avg:.1%}** |')
    lines += ['', '## 各題型', '', '| 題型 | ' + ' | '.join(sets) + ' |', '| --- |' + ' ---: |' * len(sets)]
    for label, fn in KINDS:
        lines.append(f'| {label} | ' + ' | '.join(cell([it for it in rows if fn(it)]) for rows in sets.values()) + ' |')
    if len(runs) > 1:
        lines += [line.replace('## 和 0.8.9 手機實測比較（同題型）', '## 差距說明（1.0.0 兩台合計）')
                  for line in rc.compare_089(pooled, '兩台合計')]
    text ='\n'.join(lines) + '\n'
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, 'w', encoding='utf-8', newline='\n').write(text)
    print(text)


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest='cmd', required=True)
    b = sub.add_parser('baseline')
    b.add_argument('a33')
    b.add_argument('xiaomi')
    r = sub.add_parser('report')
    r.add_argument('runs', nargs='*')
    args = ap.parse_args()
    if args.cmd == 'baseline':
        baseline(args.a33, args.xiaomi)
    else:
        report(args.runs or sorted(glob.glob(os.path.join(HERE, 'runs', 'regression_100*'))))
