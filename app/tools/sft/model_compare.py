# -*- coding: utf-8 -*-
"""平板加測 Gemma 4 E2B：和 v6.1 Q8_0 比較。

用法：
  python model_compare.py report [--v61 RUN] [--v61-typed RUN] [--gemma RUN]
      → 印出並寫 runs/model_compare/results.md

資料：0.8.9 手機 v6.1（runs/v61/device_089_scores.jsonl，只做過 0.8.9 題組）、
平板 v6.1 Q8_0（--v61 全部＋--v61-typed 裡 kind 為「其他」的打字題）、平板 Gemma 4 E2B（--gemma 全部）。
題組定義見 regression_check.SETS。
"""
import argparse
import os
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import regression_check as rc  # noqa: E402
import regression_compare as rcmp  # noqa: E402

OUT = os.path.join(HERE, 'runs', 'model_compare', 'results.md')
BASELINE = '0.8.9 手機 v6.1'  # 只做過 0.8.9 題組
BASELINE_SET = '0.8.9 題組'

r1 = lambda x: round(x, 3)  # noqa: E731
avg = lambda sel: r1(rc.accuracy(sel)[4])  # noqa: E731
cell = lambda sel: f'{avg(sel):.1%}（{len(sel)}）' if sel else '—'  # noqa: E731
pts = lambda x: f'{x * 100:+.1f} 點'  # noqa: E731


def check_run(run):
    for name in ('items.jsonl', 'claude_judge.json'):
        path = os.path.join(run, name)
        if not os.path.exists(path):
            sys.exit(f'找不到 {path}')


def report(v61, v61_typed, gemma):
    for r in (v61, v61_typed, gemma):
        check_run(r)
    if not os.path.exists(rc.BASELINE_089):
        sys.exit(f'找不到 {rc.BASELINE_089}')

    data = {
        BASELINE: rc.load_baseline_089(),
        '平板 v6.1 Q8_0': (rc.judged_rows(v61)[1] +
                          [it for it in rc.judged_rows(v61_typed)[1] if it['kind'] == '其他']),
        '平板 Gemma 4 E2B': rc.judged_rows(gemma)[1],
    }

    lines = [
        '# 平板加測 Gemma 4 E2B：和 v6.1 Q8_0 比較',
        '',
        '同一台天璣 8300 平板（LENOVO TB373FU）、同一份 App 1.0.0，語言模型分別用 citrus-slm v6.1 Q8_0（預設）與 citrus-slm Gemma 4 E2B Q4_K_M（開發者模式的候選），知識庫、每題切片數（2）與溫度（0.3）都相同。題組分兩種，分開計算：',
        '',
        '- 0.8.9 題組（每台 26 則）：每張自動提問、點「用藥要注意什麼」；02、07 另打「要用什麼藥？」「採收前多久要停藥？」；11 號背景圖點「日常栽培管理」「平時怎麼預防」。0.8.9 手機實測就是這個題組。',
        '- 1.0 題組（每台 73 則）：每張自動提問、點 4 張卡片（11 號 2 張），再用「測試問題」選單打字追問「獨立 1」「獨立 2」。1.0.0 回歸就是這個題組。',
        '',
        '兩組有 22 則相同（自動提問、「用藥要注意什麼」、11 號的兩張卡片），合計 77 則。02、07 的打字題由人在平板上輸入（adb 無法輸入中文）。平板 v6.1 的 1.0 題組沿用 `runs/regression_100/`，補打的 4 則在 `runs/v61_typed089_tablet/`；Gemma 的 77 則在 `runs/gemma_e2b_tablet/`；0.8.9 手機是兩位組員各 26 則（A33、Xiaomi）。',
        '',
        '平均正確率＝自動評分、Claude、Gemini（全部陳述有根據）三者判定可直接用的比例取平均。括號是則數。',
        '',
        '## 平均正確率',
        '',
        '| 題組 | ' + ' | '.join(data.keys()) + ' |',
        '| --- |' + ' ---: |' * len(data),
    ]
    for set_label, fn in rc.SETS:
        cells = ['—' if name == BASELINE and set_label != BASELINE_SET else cell([it for it in rows if fn(it)])
                 for name, rows in data.items()]
        lines.append(f'| {set_label} | ' + ' | '.join(cells) + ' |')

    lines += ['', '## 三位裁判', '',
              '| 資料｜題組 | 則數 | 自動評分 | Claude | Gemini | 平均正確率 | 可能誤導用藥 |',
              '| --- | ---: | ---: | ---: | ---: | ---: | ---: |']
    for name, rows in data.items():
        for set_label, fn in rc.SETS:
            if name == BASELINE and set_label != BASELINE_SET:
                continue
            sel = [it for it in rows if fn(it)]
            if not sel:
                continue
            n, a, c, g, avg_acc = rc.accuracy(sel)
            m_str = '—' if name == BASELINE else str(sum(bool(it.get('misleading', False)) for it in sel))
            lines.append(f'| {name}｜{set_label} | {n} | {a:.1%} | {c:.1%} | {g:.1%} | **{avg_acc:.1%}** | {m_str} |')

    lines += ['', '## 各題型', '',
              '| 題型 | ' + ' | '.join(data.keys()) + ' |',
              '| --- |' + ' ---: |' * len(data)]
    for label, fn in [(l.replace('（只有 0.8.9）', ''), fn) for l, fn in rcmp.KINDS]:
        lines.append(f'| {label} | ' + ' | '.join(cell([it for it in rows if fn(it)]) for rows in data.values()) + ' |')

    lines += ['', '## 速度（中位數）', '',
              '| 模型｜題型 | 首字（秒） | 每則（秒） | 解碼（tok/s） |',
              '| --- | ---: | ---: | ---: |']
    for model_name in ('平板 v6.1 Q8_0', '平板 Gemma 4 E2B'):
        rows = data[model_name]
        for kind_label, fn in (('自動提問', lambda it: it['kind'] == '自動'),
                               ('卡片與追問', lambda it: it['kind'] != '自動')):
            sel = [it for it in rows if fn(it)]
            ft = [it['firstTokenMs'] / 1000 for it in sel if it.get('firstTokenMs')]
            tt = [it['totalMs'] / 1000 for it in sel if it.get('totalMs')]
            tp = [it['tps'] for it in sel if it.get('tps')]
            if ft and tt and tp:
                lines.append(f'| {model_name}｜{kind_label} | {statistics.median(ft):.1f} | '
                             f'{statistics.median(tt):.1f} | {statistics.median(tp):.1f} |')

    lines += ['', '## 差距', '']
    gemma_rows = data['平板 Gemma 4 E2B']
    v61_rows = data['平板 v6.1 Q8_0']
    base_rows = data['0.8.9 手機 v6.1']

    for set_label, fn in rc.SETS:
        g_sel = [it for it in gemma_rows if fn(it)]
        v_sel = [it for it in v61_rows if fn(it)]
        if g_sel and v_sel:
            a = avg(g_sel)
            b = avg(v_sel)
            lines.append(f'- {set_label}：Gemma {a:.1%}，v6.1 {b:.1%}，差 {pts(a - b)}')

    base_089 = [it for it in base_rows if rc.in_set_089(it)]
    g_089 = [it for it in gemma_rows if rc.in_set_089(it)]
    v_089 = [it for it in v61_rows if rc.in_set_089(it)]
    if base_089 and g_089 and v_089:
        n = len(base_089)
        base_avg = avg(base_089)
        a = avg(g_089)
        b = avg(v_089)
        lines.append(f'- 0.8.9 題組和 0.8.9 手機（v6.1，{n} 則）比：'
                     f'Gemma {a:.1%}，差 {pts(a - base_avg)}；'
                     f'平板 v6.1 {b:.1%}，差 {pts(b - base_avg)}')

    text = '\n'.join(lines) + '\n'
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    print(text)


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest='cmd', required=True)
    r = sub.add_parser('report')
    r.add_argument('--v61', default=os.path.join(HERE, 'runs', 'regression_100'))
    r.add_argument('--v61-typed', default=os.path.join(HERE, 'runs', 'v61_typed089_tablet'))
    r.add_argument('--gemma', default=os.path.join(HERE, 'runs', 'gemma_e2b_tablet'))
    args = ap.parse_args()
    if args.cmd == 'report':
        report(args.v61, args.v61_typed, args.gemma)
