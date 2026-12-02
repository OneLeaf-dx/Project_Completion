# -*- coding: utf-8 -*-
"""手機匯出（Download/OneLeaf/<時間>_<照片>/result.json）的回答自動評分，規則和 score_eval.py 相同。

  python score_exports.py <資料夾> [<資料夾> ...] [-o 輸出.xlsx]

資料夾可以是一個 OneLeaf 匯出資料夾，也可以是放了好幾位測試者、解壓後還有好幾層的資料夾（會往下找 result.json）。
印出每個「App 版本 × 語言模型」的可直接用比例（自動提問、卡片、打字分開算），並寫出 xlsx：
摘要、逐輪明細，以及同一張照片同一個問題在不同版本的並排比較（例如 0.8.4 的 v5 對 0.8.8 的 v6）。
"""
import argparse
import collections
import hashlib
import json
import os
import re

import score_eval as se

HERE = os.path.dirname(os.path.abspath(__file__))
IMAGES = os.path.join(HERE, '..', '..', 'testing', 'images')  # 11 張固定測試圖
CARDS = {'病因與防治', '怎麼確認是這個病', '防治方法與用藥時機', '用藥要注意什麼', '平時怎麼預防', '日常栽培管理'}
KINDS = ('自動', '卡片', '打字')
LIMIT = '長度上限'  # lib/chat.dart LlmRunStats.stopByLimit


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()


_KNOWN = None


def photo_no(export_dir, result):
    """照片編號 01～11：先看檔名；相簿換過檔名時（例如 1000006256.png）用內容比對固定測試圖"""
    global _KNOWN
    m = re.match(r'(\d\d)_', (result.get('photo') or {}).get('name') or '')
    if m:
        return m.group(1)
    if _KNOWN is None:
        _KNOWN = {sha256(os.path.join(IMAGES, f)): f[:2] for f in os.listdir(IMAGES)} if os.path.isdir(IMAGES) else {}
    for f in os.listdir(export_dir):
        if f.lower().endswith(('.jpg', '.jpeg', '.png')):
            no = _KNOWN.get(sha256(os.path.join(export_dir, f)))
            if no:
                return no
    m = re.search(r'_(\d\d)_', os.path.basename(export_dir))
    return m.group(1) if m else '?'


def model_label(file_name):
    m = re.search(r'citrus-slm-(v\d+)', file_name or '')
    if m:
        return m.group(1)
    return 'Qwen 官方' if 'qwen' in (file_name or '').lower() else (file_name or '—')


def load(roots):
    rows = []
    seen = set()  # 同一個匯出資料夾（例如 OneLeaf／與 raw／裡各一份）只算一次
    for root in roots:
        root = os.path.abspath(root)
        for dirpath, dirs, files in os.walk(root):
            dirs.sort()
            if 'result.json' not in files or os.path.basename(dirpath) in seen:
                continue
            seen.add(os.path.basename(dirpath))
            with open(os.path.join(dirpath, 'result.json'), encoding='utf-8') as f:
                r = json.load(f)
            rel = os.path.relpath(dirpath, root).split(os.sep)
            source = rel[0] if len(rel) > 1 else os.path.basename(root)
            version = str(r.get('appVersion', '—')).split('（')[0].split(' (')[0]
            no = photo_no(dirpath, r)
            device = (r.get('device') or {}).get('model', '—')
            for i, turn in enumerate(r.get('conversation') or []):
                if not turn.get('fromModel') or turn.get('failed') or not turn.get('answer'):
                    continue
                shown = turn.get('displayQuestion')
                kind = '自動' if i == 0 and not shown else '卡片' if shown in CARDS else '打字'
                stats = turn.get('stats') or {}
                truncated = stats.get('stopReason') == LIMIT or bool(turn.get('trimmed'))
                flags = se.score(turn['answer'], kind, turn.get('question') or '', truncated)
                rows.append({
                    'source': source, 'export': os.path.basename(dirpath), 'version': version,
                    'model': model_label(turn.get('model')), 'device': device, 'photo': no, 'kind': kind,
                    'question': shown or '（自動提問）', 'answer': turn['answer'], 'flags': flags,
                    'usable': se.usable(flags), 'tokens': stats.get('tokens'),
                })
    return rows


def summarize(rows):
    groups = collections.defaultdict(list)
    for r in rows:
        groups[(r['version'], r['model'])].append(r)
    lines = []
    for (version, model), rs in sorted(groups.items()):
        parts = []
        for k in KINDS + (None,):
            sub = [r for r in rs if k is None or r['kind'] == k]
            if sub:
                ok = sum(r['usable'] for r in sub)
                parts.append(f'{k or "全部"} {ok}/{len(sub)}')
        cnt = collections.Counter(c for r in rs for c in r['flags'] if c in se.SERIOUS)
        sources = sorted({r['source'] for r in rs})
        lines.append(f'{version}｜{model}｜{len(sources)} 份（{"、".join(sources)}）｜可直接用：' + '、'.join(parts)
                     + ('｜' + '、'.join(f'{c} {cnt[c]}' for c in se.SERIOUS if cnt[c]) if cnt else ''))
    return lines


def write_xlsx(rows, lines, path):
    from openpyxl import Workbook
    from openpyxl.styles import Alignment, Font, PatternFill
    bad = PatternFill('solid', fgColor='FFC7CE')
    good = PatternFill('solid', fgColor='C6EFCE')
    wrap = Alignment(vertical='top', wrap_text=True)
    wb = Workbook()
    ws = wb.active
    ws.title = '摘要'
    ws.column_dimensions['A'].width = 140
    ws.append(['手機匯出回答自動評分（規則同 score_eval.py；嚴重問題任一項就不算可直接用）'])
    ws['A1'].font = Font(bold=True, size=14)
    for l in lines:
        ws.append([l])

    detail = wb.create_sheet('逐輪')
    head = ['來源', '匯出', '版本', '模型', '裝置', '照片', '類型', '問題', '回答', '問題標記', 'tokens']
    detail.append(head)
    for i, w in enumerate([10, 24, 7, 8, 16, 5, 6, 18, 60, 32, 7], 1):
        detail.column_dimensions[chr(64 + i)].width = w
    for r in sorted(rows, key=lambda r: (r['photo'], KINDS.index(r['kind']), r['question'], r['version'], r['source'])):
        detail.append([r['source'], r['export'], r['version'], r['model'], r['device'], r['photo'], r['kind'],
                       r['question'], r['answer'], se.fmt(r['flags']), r['tokens']])
        detail.cell(row=detail.max_row, column=10).fill = good if r['usable'] else bad
    for row in detail.iter_rows(min_row=2):
        for c in row:
            c.alignment = wrap
    detail.freeze_panes = 'C2'

    # 同一張照片、同一個問題，各版本（版本＋模型）放同一列；每個版本只取第一位來源的回答
    versions = sorted({(r['version'], r['model']) for r in rows})
    if len(versions) > 1:
        side = wb.create_sheet('並排')
        side.append(['照片', '類型', '問題'] + [x for v, m in versions for x in (f'{v} {m} 回答', f'{v} {m} 問題')])
        side.column_dimensions['A'].width = 5
        side.column_dimensions['B'].width = 6
        side.column_dimensions['C'].width = 18
        for i in range(len(versions) * 2):
            side.column_dimensions[chr(68 + i)].width = 50 if i % 2 == 0 else 24
        cells = collections.defaultdict(dict)
        for r in rows:
            cells[(r['photo'], r['kind'], r['question'])].setdefault((r['version'], r['model']), r)
        for key in sorted(cells, key=lambda k: (k[0], KINDS.index(k[1]), k[2])):
            row = list(key)
            for v in versions:
                r = cells[key].get(v)
                row += [r['answer'], se.fmt(r['flags'])] if r else ['', '']
            side.append(row)
            for j, v in enumerate(versions):
                r = cells[key].get(v)
                if r:
                    side.cell(row=side.max_row, column=5 + 2 * j).fill = good if r['usable'] else bad
        for row in side.iter_rows(min_row=2):
            for c in row:
                c.alignment = wrap
        side.freeze_panes = 'D2'
    wb.save(path)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('roots', nargs='+')
    ap.add_argument('-o', '--out', default='手機回答評分.xlsx')
    args = ap.parse_args()
    rows = load(args.roots)
    if not rows:
        raise SystemExit('找不到 result.json 或沒有模型回答')
    lines = summarize(rows)
    print('\n'.join(lines))
    write_xlsx(rows, lines, args.out)
    print('寫出', args.out)


if __name__ == '__main__':
    main()
