"""知識庫檢查：出處、登記用藥與 commit 訊息（只用標準函式庫）。

用法：
    python scripts/validate_kb.py                      # 檢查知識庫、sources.json、登記快照
    python scripts/validate_kb.py --kb 其他檔案.json    # 檢查指定的知識庫檔案
    python scripts/validate_kb.py --commits A..B        # 另外檢查這段 commit 的訊息

規則見 CONTRIBUTING.md。有錯誤時結束碼為 1。
"""
import argparse
import datetime
import glob
import json
import os
import re
import subprocess
import sys
import unicodedata
from urllib.parse import urlparse

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KNOWLEDGE = os.path.join(ROOT, 'data', 'knowledge')

# 來源白名單：A 級只認農藥登記；B 級為政府研究推廣機關；C 級為學術出版
DOMAINS = {
    'A': {'pesticide.aphia.gov.tw', 'data.moa.gov.tw', 'data.gov.tw'},
    'B': {'kmweb.moa.gov.tw', 'www.moa.gov.tw', 'www.aphia.gov.tw', 'www.acri.gov.tw', 'otserv2.acri.gov.tw',
          'diag.acri.gov.tw', 'www.tari.gov.tw', 'azai.tari.gov.tw', 'www.tcdares.gov.tw', 'www.tdais.gov.tw',
          'www.tndais.gov.tw', 'book.tndais.gov.tw', 'www.ttdares.gov.tw', 'www.mdares.gov.tw'},
    'C': {'doi.org', 'www.cabidigitallibrary.org', 'gd.eppo.int', 'ask.ifas.ufl.edu', 'edis.ifas.ufl.edu'},
}
# 同一網域下不採用的頁面：農業知識家是使用者問答
REJECTED_PATHS = ('/knowledge_view.php',)
MAX_QUOTE = 50
STALE_DAYS_A = 365  # 登記資料會變動，超過一年要重查
REQUIRED = ('id', 'crop', 'disease_name', 'category', 'symptoms', 'prevention_and_treatment', 'sources')
FORMULATIONS = ('可濕性粉劑', '水分散性粒劑', '水溶性粒劑', '可溶性粉劑', '水懸劑', '懸浮劑', '水基乳劑', '微乳劑',
                '膠囊懸著液', '乳劑', '溶液', '油懸劑', '粒劑')
# 非病蟲害防治用途的資材：寫倍數時要有原文摘錄佐證（例如茂谷柑防日燒的碳酸鈣，臺南場主題館 6257）
NON_PESTICIDE_USE = {'碳酸鈣'}
# 不是登記農藥名稱的資材：不能寫成「幾倍」的用藥建議
UNREGISTERED_MATERIALS = ('苦楝油', '窄域油', '夏油', '無患子', '葵無露')


def norm(text):
    return unicodedata.normalize('NFKC', text)


def load_json(path):
    with open(path, encoding='utf-8') as f:
        return json.load(f)


def load_names():
    path = os.path.join(KNOWLEDGE, 'registrations', 'pesticide_names.txt')
    with open(path, encoding='utf-8') as f:
        return {line.strip() for line in f if line.strip() and not line.startswith('#')}


def check_sources(sources, today, errors):
    for sid, src in sources.items():
        where = f'sources.json:{sid}'
        for key in ('tier', 'publisher', 'title', 'url', 'accessed'):
            if not src.get(key) and not (key == 'url' and src.get('doi')):
                errors.append(f'{where} 缺少 {key}')
        tier = src.get('tier')
        if tier not in DOMAINS:
            errors.append(f'{where} tier 必須是 A、B 或 C')
            continue
        url = urlparse(src.get('url', ''))
        if url.scheme != 'https' or url.hostname not in DOMAINS[tier]:
            errors.append(f'{where} 網址不在 {tier} 級白名單：{src.get("url")}')
        if url.path in REJECTED_PATHS:
            errors.append(f'{where} 不採用農業知識家問答：{src.get("url")}')
        try:
            accessed = datetime.date.fromisoformat(src.get('accessed', ''))
            if tier == 'A' and (today - accessed).days > STALE_DAYS_A:
                errors.append(f'{where} 登記資料查詢日期 {accessed} 超過 {STALE_DAYS_A} 天，請重查')
        except ValueError:
            errors.append(f'{where} accessed 必須是 YYYY-MM-DD')
        if tier == 'A' and src.get('registration'):
            if not os.path.exists(os.path.join(KNOWLEDGE, src['registration'])):
                errors.append(f'{where} 找不到登記快照 {src["registration"]}')


def registration_rows(sources, sid):
    src = sources[sid]
    path = os.path.join(KNOWLEDGE, src.get('registration', ''))
    if not src.get('registration') or not os.path.exists(path):
        return []
    rows = load_json(path).get('rows', [])
    codes = set(src.get('bug_codes') or [])
    return [r for r in rows if not codes or codes & set(r.get('bug_codes', []))]


def match_row(rows, spec):
    """spec = 普通名稱|含量開頭|劑型代碼|稀釋倍數|安全採收期（空白表示不比對）"""
    parts = spec.split('|')
    if len(parts) != 5:
        return None
    name, content, form, dilution, phi = parts
    for row in rows:
        if (row.get('普通名稱') == name and row.get('含量', '').startswith(content)
                and row.get('劑型代碼') == form and row.get('稀釋倍數', '').replace(',', '') == dilution
                and (not phi or row.get('安全採收期') == phi)):
            return row
    return None


def pesticide_mentions(text, names):
    """以「數字＋倍」為中心往前找藥名，例如「77%氫氧化銅可濕性粉劑700倍」「80%鋅錳乃浦400~500倍」。"""
    found = []
    candidates = set(names) | set(UNREGISTERED_MATERIALS)
    for m in re.finditer(r'(\d[\d,]*)(?:\s*[~～-]\s*(\d[\d,]*))?\s*倍', text):
        window = text[max(0, m.start() - 30):m.start()]
        hits = [(window.rfind(n), n) for n in candidates if n in window]
        if not hits:
            continue
        # 取最靠近倍數的藥名；同一位置取較長的名稱
        pos, name = max(hits, key=lambda h: (h[0] + len(h[1]), len(h[1])))
        content = re.search(r'(\d+(?:\.\d+)?)\s*(?:%|g/L)\s*$', window[:pos])
        phi = re.match(r'[（(](?:[^）)]*?安全採收期)?\s*(\d+)\s*天', text[m.end():m.end() + 40])
        found.append({'text': window[pos:] + m.group(0), 'name': name, 'content': content.group(1) if content else '',
                      'dilution': m.group(1).replace(',', ''), 'range': m.group(2) is not None,
                      'phi': phi.group(1) if phi else None})
    # 有劑型但藥名不在全國農藥名稱清單（例如打錯字或不存在的藥名）
    form = '|'.join(FORMULATIONS)
    unknown = []
    for m in re.finditer(rf'([一-鿿]{{2,8}}?)({form})', text):
        if not any(m.group(1).endswith(n) for n in names):
            unknown.append(m.group(0))
    return found, unknown


def check_kb(kb, sources, names, errors):
    if not isinstance(kb, list):
        errors.append('知識庫必須是切片的 list')
        return
    seen = set()
    for i, s in enumerate(kb):
        sid = s.get('id', f'#{i}')
        where = f'切片 {sid}'
        for key in REQUIRED:
            if key not in s or s[key] in ('', None, []):
                errors.append(f'{where} 缺少 {key}')
        if not re.fullmatch(r'[a-z0-9_]+', str(sid)):
            errors.append(f'{where} id 只能用小寫英文、數字與底線')
        if sid in seen:
            errors.append(f'{where} id 重複')
        seen.add(sid)
        cited_rows, cited_quotes = [], []
        for ref in s.get('sources') or []:
            ref_id = ref.get('id')
            if ref_id not in sources:
                errors.append(f'{where} 引用了不存在的來源 {ref_id}')
                continue
            if 'rows' in ref:
                if sources[ref_id].get('tier') != 'A':
                    errors.append(f'{where} rows 只能引用 A 級登記來源（{ref_id}）')
                rows = registration_rows(sources, ref_id)
                for spec in ref['rows']:
                    row = match_row(rows, spec)
                    if row is None:
                        errors.append(f'{where} 登記快照找不到 {ref_id} {spec}')
                    else:
                        cited_rows.append(row)
            else:
                quote = norm(ref.get('quote', '')).strip()
                if not quote:
                    errors.append(f'{where} 引用 {ref_id} 缺少原文摘錄 quote')
                elif len(quote) > MAX_QUOTE:
                    errors.append(f'{where} 原文摘錄超過 {MAX_QUOTE} 字：{quote[:20]}…')
                cited_quotes.append(re.sub(r'\s+', '', quote))
        text = norm(f"{s.get('symptoms', '')} {s.get('prevention_and_treatment', '')}")
        check_mentions(where, text, cited_rows, cited_quotes, names, errors)


def check_mentions(where, text, rows, quotes, names, errors, doc=False):
    """用藥句要對得上登記列。doc=True 是原典 md：比對整份登記快照，非農藥用途的資材不需要摘錄佐證。"""
    mentions, unknown = pesticide_mentions(text, names)
    for u in unknown:
        errors.append(f'{where} 藥名不在農藥名稱清單（打錯字或不存在）：{u}')
    for m in mentions:
        if m['name'] in UNREGISTERED_MATERIALS:
            errors.append(f'{where} {m["name"]}不是登記農藥，不能寫成用藥倍數：{m["text"]}')
            continue
        if m['name'] in NON_PESTICIDE_USE:
            pattern = re.compile(re.escape(m['name']) + r'\D{0,4}' + m['dilution'])
            if not doc and not any(pattern.search(q) for q in quotes):
                errors.append(f'{where} {m["name"]}的倍數需要原文摘錄佐證：{m["text"]}')
            continue
        if m['range']:
            errors.append(f'{where} 稀釋倍數請照登記寫單一數值：{m["text"]}')
        candidates = [r for r in rows if r.get('普通名稱') == m['name']
                      and r.get('含量', '').startswith(m['content'])
                      and r.get('稀釋倍數', '').replace(',', '') == m['dilution']]
        if not candidates:
            hint = '（請在 frontmatter 的 registrations 列出快照）' if doc else '（請在 sources 的 rows 引用）'
            errors.append(f'{where} 用藥句沒有對應的登記列{hint}：{m["text"]}')
        elif m['phi'] and all(r.get('安全採收期') != m['phi'] for r in candidates):
            errors.append(f'{where} 安全採收期與登記不符：{m["text"]}')


def check_docs(sources, names, errors):
    """原典 md：frontmatter 的 sources／registrations 要存在，內文〔來源 id〕要列在 frontmatter，用藥要對得上登記。"""
    for path in sorted(glob.glob(os.path.join(KNOWLEDGE, '**', '*.md'), recursive=True)):
        where = os.path.relpath(path, ROOT).replace('\\', '/')
        with open(path, encoding='utf-8') as f:
            content = norm(f.read())
        m = re.match(r'---\n(.*?)\n---\n(.*)', content, re.S)
        if not m:
            errors.append(f'{where} 缺少 frontmatter')
            continue
        head, body = m.groups()
        fields = {}
        for key in ('sources', 'registrations'):
            line = re.search(rf'^{key}:\s*(\[.*\])\s*$', head, re.M)
            try:
                fields[key] = json.loads(line.group(1)) if line else None
            except json.JSONDecodeError:
                fields[key] = None
            if fields[key] is None:
                errors.append(f'{where} frontmatter 的 {key} 必須是 JSON 陣列')
                fields[key] = []
        for sid in fields['sources']:
            if sid not in sources:
                errors.append(f'{where} frontmatter 列了不存在的來源 {sid}')
        for sid in sorted(set(re.findall(r'〔([a-z0-9-]+)〕', body))):
            if sid not in sources:
                errors.append(f'{where} 內文引用了不存在的來源 {sid}')
            elif sid not in fields['sources']:
                errors.append(f'{where} 內文引用的 {sid} 沒有列在 frontmatter 的 sources')
        rows = []
        for name in fields['registrations']:
            reg = os.path.join(KNOWLEDGE, 'registrations', f'{name}.json')
            if not os.path.exists(reg):
                errors.append(f'{where} 找不到登記快照 registrations/{name}.json')
                continue
            rows += load_json(reg).get('rows', [])
        check_mentions(where, body, rows, [], names, errors, doc=True)


def check_commits(rng, errors):
    whitelist = set().union(*DOMAINS.values())
    log = subprocess.run(['git', 'log', '--no-merges', '--format=%H', rng], cwd=ROOT, capture_output=True,
                         text=True, encoding='utf-8')
    if log.returncode != 0:
        errors.append(f'無法讀取 commit 範圍 {rng}：{log.stderr.strip()}')
        return
    for sha in log.stdout.split():
        files = subprocess.run(['git', 'diff-tree', '--no-commit-id', '--name-only', '-r', sha], cwd=ROOT,
                               capture_output=True, text=True, encoding='utf-8').stdout.split('\n')
        touched = [f for f in files if f.startswith('data/knowledge/')]
        if not touched:
            continue
        message = subprocess.run(['git', 'log', '-1', '--format=%B', sha], cwd=ROOT, capture_output=True,
                                 text=True, encoding='utf-8').stdout
        ok = False
        for line in message.splitlines():
            m = re.match(r'^來源[:：]\s*(https://\S+?)[（(\s].*查詢\s*(\d{4}-\d{2}-\d{2})', line.strip())
            if m and urlparse(m.group(1)).hostname in whitelist:
                ok = True
        if not ok:
            errors.append(f'commit {sha[:7]} 修改了 {touched[0]} 等 {len(touched)} 個檔案，但訊息沒有'
                          '「來源：<白名單網址>（發布單位，查詢 YYYY-MM-DD）」')


def main():
    parser = argparse.ArgumentParser(description='知識庫檢查')
    parser.add_argument('--kb', default=os.path.join(KNOWLEDGE, 'citrus_hierarchical_kb.json'))
    parser.add_argument('--commits', help='另外檢查這段 commit 的訊息，例如 origin/main..HEAD')
    parser.add_argument('--today', help='以這天判斷登記資料是否過期（YYYY-MM-DD，預設今天）')
    args = parser.parse_args()
    today = datetime.date.fromisoformat(args.today) if args.today else datetime.date.today()
    errors = []
    sources = load_json(os.path.join(KNOWLEDGE, 'sources.json'))
    names = load_names()
    check_sources(sources, today, errors)
    check_kb(load_json(args.kb), sources, names, errors)
    check_docs(sources, names, errors)
    if args.commits:
        check_commits(args.commits, errors)
    for e in errors:
        print(f'✗ {e}')
    print(f'{"未通過" if errors else "通過"}：{len(errors)} 個問題')
    return 1 if errors else 0


if __name__ == '__main__':
    sys.exit(main())
