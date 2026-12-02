# -*- coding: utf-8 -*-
"""App 0.11.0 追問記憶實測：「不帶」（none）對「帶最近一輪」（lastTurn）的整理與統計。

每張固定測試圖：自動提問 → 打字追問 指代 1、指代 2、獨立 1、別種 → 從歷史紀錄續問 指代 3、獨立 2，
題目是 assets/dev/followup_probe.json（開發者模式的「測試問題」選單）。用的是續問後的匯出（含全部 7 輪）。

  python followup_memory.py collect runs/<名稱> none=<匯出資料夾> lastTurn=<匯出資料夾>
      → runs/<名稱>/items.jsonl（每輪一筆，含自動評分與重複率等）、judge_items.jsonl（給 judge_agy.py）
  python judge_agy.py runs/<名稱>                     → judge_agy_out.jsonl（Gemini，全部陳述有根據才算）
  （Claude 逐則判讀寫在 runs/<名稱>/claude_judge.json：{key: {usable, misleading, note}}）
  python followup_memory.py report runs/<名稱>         → 印出並寫 runs/<名稱>/results.md

判準（2026-10-18 實測前登記，見 1.0 交付計畫）：下列全部成立才建議把預設改成 lastTurn
  1. 指代題可直接用的則數比 none 多 ≥ 4（30 題中；11 號背景圖沒有病徵，不計）
  2. 可能誤導用藥的則數不比 none 多
  3. 獨立題可直接用的則數不比 none 少超過 1
  4. 打字追問與上一輪回答的 3-gram 重複率中位數 ≤ 30%
  5. 簡體字比例、知識庫重疊率與 none 的差距都在 5 個百分點以內
「可直接用」＝Claude 判可用（有回答到問的事、沒有錯）且 Gemini 判全部陳述有根據；
「可能誤導用藥」＝Claude 判定，或 Gemini 判為沒有根據的陳述裡提到藥劑。
"""
import argparse
import json
import os
import re
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.abspath(os.path.join(HERE, '..', '..'))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(APP, 'tools', 'device_samples'))
import analyze_answers as aa  # noqa: E402
import score_eval as se  # noqa: E402

PROBE = json.load(open(os.path.join(APP, 'assets', 'dev', 'followup_probe.json'), encoding='utf-8'))
KB = json.load(open(os.path.join(APP, 'assets', 'knowledge', 'citrus_hierarchical_kb.json'), encoding='utf-8'))
KB_TEXT = {s['id']: f'{s["disease_name"]}{s["symptoms"]}{s["prevention_and_treatment"]}' for s in KB}
MODES = ('none', 'lastTurn')
DRUG = re.compile(r'藥|劑|噴|農藥|倍')


def tag_of(display, cls):
    """打字追問的題型：指代 1～3、獨立 1～2、別種；自動提問與卡片另計"""
    if display is None:
        return '自動'
    for i, q in enumerate(PROBE['pronoun']):
        if display == q:
            return f'指代 {i + 1}'
    own = PROBE['classes'].get(cls or 'none') or PROBE['classes']['none']
    for i, q in enumerate(own.get('independent', [])):
        if display == q:
            return f'獨立 {i + 1}'
    if display == own.get('other'):
        return '別種'
    return '其他'


def photo_no(result, folder):
    """照片編號：平板相簿把檔名換成媒體編號 1000000970～980，依序是 01～11"""
    name = (result.get('photo') or {}).get('name') or folder
    m = re.match(r'(\d\d)_', name)
    if m:
        return m.group(1)
    m = re.search(r'10000009(\d\d)', name)
    return f'{int(m.group(1)) - 69:02d}' if m else '??'


def user_segments(prompt, question):
    """模型這一輪看到的全部 user 段（帶最近一輪時含上一輪的切片與提問，不含上一輪的回答）"""
    if not prompt:
        return question or ''
    parts = re.findall(r'<\|im_start\|>user\n(.*?)<\|im_end\|>', prompt, re.S)
    return '\n'.join(parts) if parts else question or ''


def collect(run, sources):
    items = []
    for mode, root in sources:
        for dirpath, _, files in os.walk(root):
            if 'result.json' not in files:
                continue
            r = json.load(open(os.path.join(dirpath, 'result.json'), encoding='utf-8'))
            if 'resumedWith' not in r:
                continue  # 只用續問後的匯出（含全部輪次）
            cls = r['detections'][0]['class'] if r['detections'] else None
            group = {i for i in KB_TEXT if cls and i.startswith(aa.GROUP[cls])}
            no = photo_no(r, os.path.basename(dirpath))
            previous = None
            for idx, turn in enumerate(r['conversation']):
                tag = tag_of(turn.get('displayQuestion'), cls)
                answer = turn.get('answer') or ''
                from_model = turn.get('fromModel', True) and not turn.get('failed')
                ctx = user_segments(turn.get('prompt'), turn.get('question'))
                rag = turn.get('rag') or {}
                ids = group | {x['id'] for x in rag.get('slices', [])}
                ref = set().union(*(aa.trigrams(KB_TEXT[x]) for x in ids if x in KB_TEXT)) if ids else set()
                grams = aa.trigrams(aa.to_trad(answer))
                item = {
                    'key': f'{mode}|{no}|{idx}', 'mode': mode, 'photo': no, 'class': cls, 'turn': idx, 'tag': tag,
                    'question': turn.get('displayQuestion'), 'answer': answer, 'fromModel': from_model,
                    'note': turn.get('note'), 'history': (turn.get('stats') or {}).get('historyTurns'),
                    'slices': [x['id'] for x in rag.get('slices', [])], 'reused': bool(rag.get('reusedFromPrevious')),
                    'contexts': [c.strip() for c in ctx.split('\n') if c.strip() and not c.startswith('【提問】')],
                }
                if from_model:
                    flags = se.score(answer, '自動' if tag == '自動' else '打字', ctx, turn.get('trimmed', False))
                    item.update({
                        'auto_flags': {k: v for k, v in flags.items()}, 'auto_usable': se.usable(flags),
                        'simplified': aa.simplified_ratio(answer),
                        'kb_overlap': len(grams & ref) / len(grams) if grams and ref else None,
                        'copied': len(grams & previous) / len(grams) if grams and previous else None,
                    })
                    previous = grams
                items.append(item)
    items.sort(key=lambda it: (MODES.index(it['mode']), it['photo'], it['turn']))
    os.makedirs(run, exist_ok=True)
    with open(os.path.join(run, 'items.jsonl'), 'w', encoding='utf-8', newline='\n') as f:
        for it in items:
            f.write(json.dumps(it, ensure_ascii=False) + '\n')
    judged = [it for it in items if it['fromModel']]
    with open(os.path.join(run, 'judge_items.jsonl'), 'w', encoding='utf-8', newline='\n') as f:
        for it in judged:
            f.write(json.dumps({'key': it['key'], 'source': 'device', 'model': it['mode'], 'id': it['key'],
                                'answer': it['answer'], 'contexts': it['contexts']}, ensure_ascii=False) + '\n')
    print(f'{len(items)} 輪（{len(judged)} 則模型回答）→ {run}')


def pct(n, d):
    return f'{n}/{d}（{n * 100 / d:.0f}%）' if d else '—'


def report(run):
    items = [json.loads(l) for l in open(os.path.join(run, 'items.jsonl'), encoding='utf-8')]
    gem = {}
    path = os.path.join(run, 'judge_agy_out.jsonl')
    if os.path.exists(path):
        gem = {r['key']: r for r in map(json.loads, open(path, encoding='utf-8'))}
    claude = json.load(open(os.path.join(run, 'claude_judge.json'), encoding='utf-8'))

    def judged(it):
        if not it['fromModel']:
            return None
        c = claude.get(it['key'], {})
        g = gem.get(it['key'])
        g_ok = g is not None and g['score'] >= 1.0
        g_drug = g is not None and any(not cl.get('supported') and DRUG.search(cl.get('statement', '')) for cl in g['claims'])
        return {'usable': bool(c.get('usable')) and g_ok, 'claude': bool(c.get('usable')), 'gemini': g_ok,
                'misleading': bool(c.get('misleading')) or g_drug, 'disagree': bool(c.get('usable')) != g_ok}

    stats = {}
    for mode in MODES:
        rows = [it for it in items if it['mode'] == mode]
        res = {it['key']: judged(it) for it in rows}

        def count(pred, tags):
            sel = [it for it in rows if it['photo'] != '11' and any(it['tag'].startswith(t) for t in tags)]
            return sum(1 for it in sel if res[it['key']] and pred(res[it['key']])), len(sel)

        model_rows = [it for it in rows if it['fromModel']]
        typed = [it for it in model_rows if it['tag'] != '自動' and it.get('copied') is not None]
        stats[mode] = {
            'pronoun': count(lambda r: r['usable'], ['指代']),
            'independent': count(lambda r: r['usable'], ['獨立']),
            'other': count(lambda r: r['usable'], ['別種']),
            'misleading': sum(1 for it in model_rows if res[it['key']]['misleading']),
            'answers': len(model_rows),
            'copied_median': statistics.median([it['copied'] for it in typed]) if typed else None,
            'simplified': statistics.mean([it['simplified'] for it in model_rows]) if model_rows else 0,
            'kb_overlap': statistics.mean([it['kb_overlap'] for it in model_rows if it['kb_overlap'] is not None]),
            'auto_usable': sum(1 for it in model_rows if it['auto_usable']),
            'claude_usable': sum(1 for it in model_rows if res[it['key']]['claude']),
            'gemini_usable': sum(1 for it in model_rows if res[it['key']]['gemini']),
            'disagree': [it['key'] for it in model_rows if res[it['key']]['disagree']],
            'blocked': sum(1 for it in rows if not it['fromModel'] and it['tag'] != '自動'),
        }
    n, l = stats['none'], stats['lastTurn']
    checks = [
        ('指代題可直接用多 ≥ 4', l['pronoun'][0] - n['pronoun'][0] >= 4, f'{n["pronoun"][0]} → {l["pronoun"][0]}（共 {n["pronoun"][1]} 題）'),
        ('可能誤導用藥不增加', l['misleading'] <= n['misleading'], f'{n["misleading"]} → {l["misleading"]}'),
        ('獨立題少不超過 1', n['independent'][0] - l['independent'][0] <= 1, f'{n["independent"][0]} → {l["independent"][0]}（共 {n["independent"][1]} 題）'),
        ('重複率中位數 ≤ 30%', l['copied_median'] is not None and l['copied_median'] <= 0.30, f'{n["copied_median"]:.0%} → {l["copied_median"]:.0%}'),
        ('簡體字與知識庫重疊差距 ≤ 5 個百分點',
         abs(l['simplified'] - n['simplified']) <= 0.05 and abs(l['kb_overlap'] - n['kb_overlap']) <= 0.05,
         f'簡體 {n["simplified"]:.1%} → {l["simplified"]:.1%}；重疊 {n["kb_overlap"]:.1%} → {l["kb_overlap"]:.1%}'),
    ]
    lines = ['# 追問記憶實測結果（App 0.11.0）', '',
             '| 項目 | 不帶（none） | 帶最近一輪（lastTurn） |', '| --- | ---: | ---: |']
    for label, key in (('指代題可直接用', 'pronoun'), ('獨立題可直接用', 'independent'), ('別種題可直接用', 'other')):
        lines.append(f'| {label} | {pct(*n[key])} | {pct(*l[key])} |')
    for label, key in (('模型回答則數', 'answers'), ('自動評分可直接用', 'auto_usable'), ('Claude 判可用', 'claude_usable'),
                       ('Gemini 全部有根據', 'gemini_usable'), ('可能誤導用藥', 'misleading'), ('護欄攔下（未呼叫模型）', 'blocked')):
        lines.append(f'| {label} | {n[key]} | {l[key]} |')
    lines.append(f'| 打字追問與上一輪的重複率中位數 | {n["copied_median"]:.0%} | {l["copied_median"]:.0%} |')
    lines.append(f'| 簡體字比例（平均） | {n["simplified"]:.1%} | {l["simplified"]:.1%} |')
    lines.append(f'| 知識庫 3-gram 重疊率（平均） | {n["kb_overlap"]:.1%} | {l["kb_overlap"]:.1%} |')
    lines += ['', '## 判準', '', '| 判準 | 結果 | 數字 |', '| --- | --- | --- |']
    lines += [f'| {name} | {"成立" if ok else "不成立"} | {detail} |' for name, ok, detail in checks]
    verdict = all(ok for _, ok, _ in checks)
    lines += ['', f'結論：{"全部成立，建議把預設改成「帶最近一輪」" if verdict else "未全部成立，維持預設「不帶」"}（最後由使用者決定）。', '',
              '## 兩位裁判判讀不同的則', '']
    lines += [f'- {k}' for k in n['disagree'] + l['disagree']] or ['- 無']
    text = '\n'.join(lines) + '\n'
    open(os.path.join(run, 'results.md'), 'w', encoding='utf-8', newline='\n').write(text)
    print(text)


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest='cmd', required=True)
    c = sub.add_parser('collect')
    c.add_argument('run')
    c.add_argument('sources', nargs='+', help='<none|lastTurn>=<匯出資料夾>')
    r = sub.add_parser('report')
    r.add_argument('run')
    args = ap.parse_args()
    if args.cmd == 'collect':
        collect(args.run, [tuple(s.split('=', 1)) for s in args.sources])
    else:
        report(args.run)
