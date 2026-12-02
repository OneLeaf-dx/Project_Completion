# -*- coding: utf-8 -*-
"""v5／v6 回答自動評分（不需要標準答案，只看回答和參考切片）。

  python score_eval.py runs/<名稱>          → 印出摘要，寫出 runs/<名稱>/eval_comparison.xlsx
  python score_eval.py --calibrate <逐則標記.csv>
      → 用 2026-10-04 人工標記的 65 則 v5 實機回答（D:/Downloads/APP回答品質診斷-20261004/逐則標記.csv），檢查自動評分抓不抓得到

嚴重問題（有任何一項就不算「可直接用」）：編造、用藥、數字、否定寫反（兩個方向：該否定的藥沒否定、該用的藥寫成不要用）、簡體字、重複或截斷、判斷待確認（開頭「會／不能」等是非判斷，程式無法驗證）
小問題（只統計）：天數沒寫「最後一次施藥後」、長度、開頭照念、套話、條列、警語
"""
import collections
import csv
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.abspath(os.path.join(HERE, '..', '..'))  # APP repo 根目錄
DATA = os.path.join(HERE, 'data')
UPSTREAM = os.path.join(APP, '..', 'citrus-ragas-eval', 'scripts')  # 上游 validate_kb.py
sys.path.insert(0, UPSTREAM)
import validate_kb as vk  # noqa: E402
from check_answers import answer_problems  # noqa: E402
from grounding import blocked_drugs, negation_flips, ungrounded, verdict  # noqa: E402

SERIOUS = ('編造', '用藥', '數字', '否定', '簡體字', '重複截斷', '判斷待確認')
MINOR = ('天數', '長度', '開頭照念', '套話', '條列', '警語')
REPEAT = re.compile(r'(.{2,15})\1{3,}')
NAMES = vk.load_names()


def score(answer, kind, ctx, truncated=False):
    flags = collections.defaultdict(list)
    for cat, msg in answer_problems(answer, kind, ctx, NAMES):
        flags[cat].append(msg)
    for sent, cov, miss in ungrounded(answer, ctx):
        flags['編造'].append(sent)
    for f in negation_flips(answer, ctx, NAMES):
        flags['否定'].append(f)
    for f in blocked_drugs(answer, ctx, NAMES):
        flags['否定'].append(f'寫成不要用 {f}')
    v = verdict(answer)
    if v:
        flags['判斷待確認'].append(f'開頭「{v}」，切片不一定支持，要人看')
    if truncated or REPEAT.search(answer):
        flags['重複截斷'].append('截斷' if truncated else '重複')
    return dict(flags)


def usable(flags):
    return not any(c in flags for c in SERIOUS)


def summary(results, label):
    n = len(results)
    ok = sum(usable(f) for f in results)
    cnt = collections.Counter(c for f in results for c in f)
    parts = [f'{c} {cnt[c]}' for c in SERIOUS + MINOR if cnt[c]]
    return f'{label}：可直接用 {ok}/{n}（{ok * 100 // max(n, 1)}%）｜' + '、'.join(parts)


def load_run(run_dir):
    """eval_out.jsonl → (prompts, models, scored)；models 依出現順序，第一個是對照組；scored[模型][題號] = (回答, flags, 原始紀錄)"""
    prompts = {json.loads(l)['id']: json.loads(l) for l in open(os.path.join(DATA, 'eval_prompts.jsonl'), encoding='utf-8')}
    models, scored = [], collections.defaultdict(dict)
    for l in open(os.path.join(run_dir, 'eval_out.jsonl'), encoding='utf-8'):
        o = json.loads(l)
        if o['model'] not in models:
            models.append(o['model'])
        p = prompts[o['id']]
        scored[o['model']][o['id']] = (o['answer'], score(o['answer'], p['kind'], p['user'], o.get('truncated')), o)
    return prompts, models, scored


def run(run_dir, focus=None):
    prompts, models, scored = load_run(run_dir)
    base, focus = models[0], focus or models[-1]
    lines = []
    for m in models:
        for s in ('固定', '新問法', None):
            rs = [scored[m][pid][1] for pid, p in prompts.items() if pid in scored[m] and (s is None or p['set'] == s)]
            lines.append(summary(rs, f'{m} {s or "全部"}'))
    for m in models[1:]:
        both = [pid for pid in prompts if pid in scored[base] and pid in scored[m]]
        better = sum(1 for pid in both if not usable(scored[base][pid][1]) and usable(scored[m][pid][1]))
        worse = sum(1 for pid in both if usable(scored[base][pid][1]) and not usable(scored[m][pid][1]))
        lines.append(f'{m} 對 {base}：變好 {better} 題、變差 {worse} 題')
    print('\n'.join(lines))
    notes_path = os.path.join(run_dir, 'claude_notes.json')
    notes = json.load(open(notes_path, encoding='utf-8')) if os.path.exists(notes_path) else {}
    write_xlsx(prompts, models, scored, lines, os.path.join(run_dir, 'eval_comparison.xlsx'), notes, focus)


def fmt(flags):
    return '\n'.join(f'【{c}】' + '；'.join(v)[:120] for c, v in flags.items()) or '（沒有問題）'


def write_xlsx(prompts, models, scored, lines, path, notes=None, focus=None):
    notes = notes or {}
    focus = focus or models[-1]
    from openpyxl import Workbook
    from openpyxl.styles import Alignment, Font, PatternFill
    wb = Workbook()
    ws = wb.active
    ws.title = '摘要'
    ws.column_dimensions['A'].width = 120
    ws.append([f'citrus-slm {"、".join(models)} 自動評分'])
    ws['A1'].font = Font(bold=True, size=16)
    for l in lines:
        ws.append([l])
    ws.append([])
    ws.append([f'「比較」分頁最上面是 {focus} 被標紅的題目；Claude 讀過的題目在「Claude 判讀」欄寫了誤報或真的錯。'])
    ws.append(['你只要看這些紅色題目，確認判讀對不對，有不同意見寫在「你的判斷」。'])
    cmp = wb.create_sheet('比較')
    head = ['編號', '題組', '類型', '偵測結果', '問題']
    for m in models:
        head += [f'{m} 回答', f'{m} 問題']
    head += ['Claude 判讀', '你的判斷']
    cmp.append(head)
    widths = [8, 7, 6, 9, 22] + [40, 22] * len(models) + [30, 10]
    from openpyxl.utils import get_column_letter
    for i, w in enumerate(widths, 1):
        cmp.column_dimensions[get_column_letter(i)].width = w
    bad = PatternFill('solid', fgColor='FFC7CE')
    good = PatternFill('solid', fgColor='C6EFCE')
    order = sorted(prompts, key=lambda pid: (pid not in scored[focus] or usable(scored[focus][pid][1]), pid))
    for pid in order:
        p = prompts[pid]
        row = [pid, p['set'], p['kind'], p['class'] or '健康', p['display']]
        for m in models:
            a, f, _ = scored[m].get(pid, ('', {}, None))
            row += [a, fmt(f) if a else '']
        cmp.append(row + [notes.get(pid, ''), ''])
        for j, m in enumerate(models):
            if pid in scored[m]:
                cmp.cell(row=cmp.max_row, column=7 + 2 * j).fill = good if usable(scored[m][pid][1]) else bad
    for row in cmp.iter_rows(min_row=2):
        for c in row:
            c.alignment = Alignment(vertical='top', wrap_text=True)
    for c in cmp[1]:
        c.font = Font(bold=True)
    cmp.freeze_panes = 'F2'
    wb.save(path)
    print('寫出', path)


def calibrate(path):
    """人工標記（意思錯、編造、錯字或簡體 任一項）vs 自動評分「不可直接用」"""
    import subprocess
    kb_by_version = {}

    def slices_of(version):
        # 各版 App 當時的知識庫（0.8.4～0.8.7 各自不同）
        if version not in kb_by_version:
            raw = subprocess.run(['git', '-C', APP, 'show',
                                  f'app-v{version}:assets/knowledge/citrus_hierarchical_kb.json'],
                                 capture_output=True, check=True).stdout.decode('utf-8')
            kb_by_version[version] = {d['id']: d['symptoms'] + ' ' + d['prevention_and_treatment'] for d in json.loads(raw)}
        return kb_by_version[version]
    rows = list(csv.DictReader(open(path, encoding='utf-8-sig')))
    tp = fn = fp = tn = 0
    misses = []
    for r in rows:
        slices = slices_of(r['版本與手機'].split()[0])
        ctx = '\n'.join(slices.get(s, '') for s in r['切片'].split()) + '\n' + r['問題']
        human_bad = any(r[k].strip() for k in ('意思錯', '編造', '錯字或簡體'))
        auto_bad = not usable(score(r['回答'], r['類型'], ctx))
        if human_bad and auto_bad:
            tp += 1
        elif human_bad:
            fn += 1
            misses.append(f'{r["編號"]} {r["類型"]} {r["問題"][:20]}')
        elif auto_bad:
            fp += 1
        else:
            tn += 1
    print(f'人工判定有問題 {tp + fn} 則，自動評分抓到 {tp}（漏掉 {fn}）；人工判定沒問題 {fp + tn} 則，自動誤判 {fp}')
    for m in misses:
        print('  漏掉', m)


if __name__ == '__main__':
    if sys.argv[1] == '--calibrate':
        calibrate(sys.argv[2])
    else:
        run(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None)
