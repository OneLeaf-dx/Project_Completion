# -*- coding: utf-8 -*-
"""dataset_draft.jsonl → 重點審查表 xlsx。

只有自動判斷有疑慮的題目放在「重點審查」（找不到切片根據的句子標紅、是非判斷題、身分題），
其餘放在「自動通過」，不看也可以。判斷欄空白＝對。

用法：python build_review.py <輸出.xlsx>
"""
import json
import os
import re
import sys

from openpyxl import Workbook
from openpyxl.cell.rich_text import CellRichText, TextBlock
from openpyxl.cell.text import InlineFont
from openpyxl.formatting.rule import CellIsRule
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.worksheet.datavalidation import DataValidation

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.abspath(os.path.join(HERE, '..', '..'))  # APP repo 根目錄
DATA = os.path.join(HERE, 'data')
UPSTREAM = os.path.join(APP, '..', 'citrus-ragas-eval', 'scripts')  # 上游 validate_kb.py
sys.path.insert(0, UPSTREAM)
import validate_kb as vk  # noqa: E402
from grounding import negation_flips, ungrounded, verdict  # noqa: E402

HEAD = ['編號', '類型', '偵測結果', '問題', '參考切片（模型看到的資料）', '草擬回答（紅字＝切片找不到根據）',
        '為什麼要看', '判斷', '修改後回答', '備註']
WIDTHS = [9, 7, 9, 26, 58, 52, 22, 8, 40, 22]
RED = InlineFont(color='C00000', b=True)


def slice_text(user):
    body = user.split('【參考切片】：', 1)[-1].split('【提問】', 1)[0].strip()
    return re.sub(r'\n+', '\n\n', body)


def triage(row, names):
    reasons, red = [], []
    for sent, cov, miss in ungrounded(row['answer'], row['user']):
        red.append(sent)
    if red:
        reasons.append(f'{len(red)} 句在切片找不到根據（紅字）')
    for f in negation_flips(row['answer'], row['user'], names):
        reasons.append(f'切片說不能用的藥，回答沒有否定：{f}')
    v = verdict(row['answer'])
    if v:
        reasons.append(f'開頭判斷「{v}」，請確認沒有寫反')
    if row['kind'] == '身分':
        reasons.append('自我介紹不在切片裡，請確認說法')
    return reasons, red


def rich(answer, red):
    if not red:
        return answer
    spans = []
    for sent in red:
        i = answer.find(sent)
        if i >= 0:
            spans.append((i, i + len(sent)))
    spans.sort()
    parts, pos = [], 0
    for a, b in spans:
        if a < pos:
            continue
        if a > pos:
            parts.append(answer[pos:a])
        parts.append(TextBlock(RED, answer[a:b]))
        pos = b
    if pos < len(answer):
        parts.append(answer[pos:])
    return CellRichText(parts)


def sheet(wb, title, items, prompts, color):
    ws = wb.create_sheet(title)
    ws.append(HEAD)
    thin = Side(style='thin', color='BFBFBF')
    for i, w in enumerate(WIDTHS, 1):
        ws.column_dimensions[chr(64 + i)].width = w
    for c in ws[1]:
        c.font = Font(bold=True, color='FFFFFF')
        c.fill = PatternFill('solid', fgColor=color)
        c.alignment = Alignment(horizontal='center', vertical='center', wrap_text=True)
    for row, reasons, red in items:
        p = prompts[row['id']]
        ws.append([row['id'], row['kind'], p['disease'] or '健康', row['question'], slice_text(row['user']),
                   rich(row['answer'], red), '\n'.join(reasons), '', '', ''])
    for r in ws.iter_rows(min_row=2):
        for c in r:
            c.alignment = Alignment(vertical='top', wrap_text=True)
            c.border = Border(top=thin, bottom=thin, left=thin, right=thin)
        r[4].font = Font(color='595959', size=10)
        r[7].fill = PatternFill('solid', fgColor='FFF2CC')
        r[7].alignment = Alignment(horizontal='center', vertical='top')
    last = max(ws.max_row, 2)
    dv = DataValidation(type='list', formula1='"對,要改,刪"', allow_blank=True)
    ws.add_data_validation(dv)
    dv.add(f'H2:H{last}')
    for word, fill in (('對', 'C6EFCE'), ('要改', 'FFEB9C'), ('刪', 'FFC7CE')):
        ws.conditional_formatting.add(f'H2:H{last}', CellIsRule(operator='equal', formula=[f'"{word}"'],
                                                                 fill=PatternFill('solid', fgColor=fill)))
    ws.freeze_panes = 'B2'
    return ws


def main(out):
    rows = [json.loads(l) for l in open(os.path.join(DATA, 'dataset_draft.jsonl'), encoding='utf-8')]
    prompts = {json.loads(l)['id']: json.loads(l) for l in open(os.path.join(DATA, 'prompts.jsonl'), encoding='utf-8')}
    names = vk.load_names()
    hot, cold = [], []
    for r in rows:
        reasons, red = triage(r, names)
        (hot if reasons else cold).append((r, reasons, red))

    wb = Workbook()
    guide = wb.active
    guide.title = '怎麼審'
    lines = [
        ('citrus-slm v6 訓練資料：重點審查（約 30 分鐘）', 16),
        ('', 0),
        (f'共 {len(rows)} 題標準回答，已經用程式逐句比對參考切片、藥名倍數、天數寫法、簡體字與字數。', 0),
        (f'程式抓不準的 {len(hot)} 題放在「重點審查」分頁，只要審這些；其餘 {len(cold)} 題在「自動通過」，不看也可以。', 0),
        ('', 0),
        ('每一題只要做一件事', 12),
        ('  看「草擬回答」裡的紅字，對照同一列的「參考切片」：意思對、沒有多講切片沒寫的事，就選「對」。', 0),
        ('  「為什麼要看」那欄寫了程式在擔心什麼，例如開頭的「會」「不可以」有沒有寫反。', 0),
        ('', 0),
        ('判斷欄怎麼選', 12),
        ('  對：可以直接拿去訓練（判斷欄空白也算對）。', 0),
        ('  要改：在「修改後回答」寫正確版本；不想自己寫，就在「備註」寫一句要怎麼改，我來改。', 0),
        ('  刪：整題不要。', 0),
        ('', 0),
        ('審完把這個檔案存回 Downloads（檔名不要改），告訴我即可。', 12),
    ]
    guide.column_dimensions['A'].width = 120
    for text, size in lines:
        guide.append([text])
        c = guide.cell(row=guide.max_row, column=1)
        c.alignment = Alignment(wrap_text=True, vertical='top')
        if size:
            c.font = Font(bold=True, size=size, color='2F5D3A')
    sheet(wb, '重點審查', hot, prompts, 'C00000')
    sheet(wb, '自動通過', cold, prompts, '2F5D3A')
    wb.save(out)
    print(f'寫出 {out}：重點審查 {len(hot)} 題、自動通過 {len(cold)} 題')


if __name__ == '__main__':
    main(sys.argv[1])
