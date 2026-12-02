"""重查農藥資訊服務網的柑桔類登記，更新 data/knowledge/registrations/ 與 sources.json 的查詢日期。

用法：
    python scripts/update_registrations.py            # 重查每個快照記錄的病蟲害代碼
    python scripts/update_registrations.py --names    # 另外更新全國農藥名稱清單（下載約 6 MB 開放資料）

會列出每個病蟲害新增與消失的登記列；知識庫裡引用到消失的登記列時，validate_kb.py 會報錯。
"""
import argparse
import csv
import datetime
import html
import io
import json
import os
import re
import time
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KNOWLEDGE = os.path.join(ROOT, 'data', 'knowledge')
REG_DIR = os.path.join(KNOWLEDGE, 'registrations')
URL = 'https://pesticide.aphia.gov.tw/information/Query/BugFarmUserange/?farm=D17&bug={}'
BUG_LIST = 'https://pesticide.aphia.gov.tw/information/Query/Bug'
NAMES_CSV = 'https://data.moa.gov.tw/Service/OpenData/FromM/PesticideData.aspx?FOTT=CSV&IsTransData=1&UnitId=034'
KEEP = ['作物名稱', '病蟲名稱', '普通名稱', '含量', '劑型代碼', '稀釋倍數', '使用時期', '施藥間隔', '施用次數', '安全採收期',
        '施藥方法', '注意事項', '核准日期']


def get(url):
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0 (citrus-ragas-eval registration check)'})
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read().decode('utf-8', errors='replace')


def cell(c):
    return re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', c))).strip()


def fetch_rows(code):
    page = get(URL.format(code))
    table = re.search(r'<table.*?</table>', page, re.S)
    if not table:
        return []
    rows = [[cell(c) for c in re.findall(r'<t[hd][^>]*>(.*?)</t[hd]>', r, re.S)]
            for r in re.findall(r'<tr.*?</tr>', table.group(0), re.S)]
    head = rows[0]
    return [dict(zip(head, r)) for r in rows[1:] if len(r) == len(head)]


def key_of(row):
    return json.dumps({k: row.get(k, '') for k in KEEP}, ensure_ascii=False, sort_keys=True)


def update_snapshot(path, today):
    snap = json.load(open(path, encoding='utf-8'))
    codes = [q['bug_code'] for q in snap.get('queries', []) if q.get('bug_code')]
    if not codes:
        return snap, None  # 例如油斑病：登記系統沒有這個病害代碼
    merged, queries = {}, []
    for code in codes:
        rows = fetch_rows(code)
        queries.append({'bug_code': code, 'url': URL.format(code), 'queried': today, 'count': len(rows)})
        for row in rows:
            rec = {k: row.get(k, '') for k in KEEP}
            merged.setdefault(key_of(rec), (rec, []))[1].append(code)
        time.sleep(1)
    old = {key_of(r) for r in snap.get('rows', [])}
    new_rows = [dict(rec, bug_codes=c) for rec, c in merged.values()]
    new = {key_of(r) for r in new_rows}
    snap['queries'], snap['rows'] = queries, new_rows
    return snap, (len(new - old), len(old - new))


def check_missing_disease(name):
    """確認登記系統的病蟲害清單裡仍然沒有這個病害（例如油斑病）。"""
    page = get(BUG_LIST)
    return re.findall(r'"Instid":"([A-Z0-9]+)","DisplayName":"([^"]*' + re.escape(name) + r'[^"]*)"', page)


def main():
    parser = argparse.ArgumentParser(description='重查柑桔類登記')
    parser.add_argument('--names', action='store_true', help='另外更新全國農藥名稱清單')
    args = parser.parse_args()
    today = datetime.date.today().isoformat()
    sources_path = os.path.join(KNOWLEDGE, 'sources.json')
    sources = json.load(open(sources_path, encoding='utf-8'))
    for fname in sorted(os.listdir(REG_DIR)):
        if not fname.endswith('.json'):
            continue
        path = os.path.join(REG_DIR, fname)
        snap, diff = update_snapshot(path, today)
        if diff is None:
            found = check_missing_disease(snap.get('target', ''))
            if found:
                print(f'⚠ {fname}：登記系統出現了「{snap.get("target")}」{found}，請改用這個代碼重查並更新知識庫')
            else:
                for q in snap.get('queries', []):
                    q['queried'] = today
                print(f'{fname}：{snap.get("target")} 仍無病害代碼（無登記藥劑）')
        else:
            print(f'{fname}：新增 {diff[0]} 列、消失 {diff[1]} 列')
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            json.dump(snap, f, ensure_ascii=False, indent=1)
            f.write('\n')
        for src in sources.values():
            if src.get('registration') == f'registrations/{fname}':
                src['accessed'] = today
    with open(sources_path, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(sources, f, ensure_ascii=False, indent=2)
        f.write('\n')
    if args.names:
        text = get(NAMES_CSV).lstrip('﻿')
        names = {row['中文名稱'].strip() for row in csv.DictReader(io.StringIO(text)) if row['中文名稱'].strip()}
        with open(os.path.join(REG_DIR, 'pesticide_names.txt'), 'w', encoding='utf-8', newline='\n') as f:
            f.write(f'# 農藥中文名稱清單（{len(names)} 個）｜來源：農業資料開放平臺「農藥資料」COA_OpenData.csv｜下載 {today}\n')
            f.write(f'# {NAMES_CSV}\n')
            f.write('\n'.join(sorted(names)) + '\n')
        print(f'pesticide_names.txt：{len(names)} 個名稱')
    print('完成。請執行 python scripts/validate_kb.py 確認知識庫引用的登記列都還在。')


if __name__ == '__main__':
    main()
