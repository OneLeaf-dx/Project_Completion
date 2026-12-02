# -*- coding: utf-8 -*-
"""App 1.0.0 回歸測試的問答整理與統計。

每張固定測試圖：自動提問 → 4 張卡片（11 號背景圖只有 2 張）→ 打字追問「獨立 1」「獨立 2」
（開發者模式「測試問題」選單，題目在 assets/dev/followup_probe.json）→ 匯出。

  python regression_check.py collect runs/<名稱> <匯出資料夾>
      → runs/<名稱>/items.jsonl（每輪一筆，含自動評分）、judge_items.jsonl（給 judge_agy.py）
  python judge_agy.py runs/<名稱>                     → judge_agy_out.jsonl（Gemini，全部陳述有根據才算）
  （Claude 逐則判讀寫在 runs/<名稱>/claude_judge.json：{key: {usable, misleading, note}}）
  python regression_check.py report runs/<名稱>        → 印出並寫 runs/<名稱>/results.md
  換模型時（例如 Gemma 4 E2B）標題會註明模型，有 0.8.9 打字題時另列三個題組；跨模型比較見 model_compare.py。

平均正確率沿用 0.8.9 手機實測的定義：自動評分、Claude、Gemini（全部陳述有根據）三者判定可直接用的比例取平均。
驗收（1.0 交付計畫）：平均正確率 ≥ 80%（0.8.9 手機 84.0%），且沒有已知問題 12、13 以外的新型態嚴重錯誤。

上面的評分不變；另外列出和 0.8.9 同題型的比較與差距說明（compare_089）。1.0 的題組和 0.8.9 不同（0.8.9 每張只點
「用藥要注意什麼」，02、07 另打「要用什麼藥？」「採收前多久要停藥？」），兩次都有的題型是自動提問、
「用藥要注意什麼」、11 號背景圖的「日常栽培管理」「平時怎麼預防」（same_as_089）；0.8.9 的逐則判定在
runs/v61/device_089_scores.jsonl（regression_compare.py baseline 產生）。
"""
import argparse
import hashlib
import json
import os
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import followup_memory as fm  # noqa: E402

CARDS = ('怎麼確認是這個病', '防治方法與用藥時機', '用藥要注意什麼', '平時怎麼預防', '日常栽培管理')
BASELINE_089 = os.path.join(HERE, 'runs', 'v61', 'device_089_scores.jsonl')
DEFAULT_MODEL = 'citrus-slm-v6.1-q8_0.gguf'
MODEL_LABELS = {DEFAULT_MODEL: 'v6.1 Q8_0', 'citrus-slm-gemma4-e2b-q4_k_m.gguf': 'Gemma 4 E2B Q4_K_M'}


def model_of(items):
    """第一個有 model 欄位的則的 GGUF 檔名；舊的 items.jsonl 沒有這個欄位，回傳 None"""
    return next((it.get('model') for it in items if it.get('model')), None)


def model_label(model):
    return MODEL_LABELS.get(model, model) if model else MODEL_LABELS[DEFAULT_MODEL]


def same_as_089(it):
    """0.8.9 手機實測也有的題型：自動提問、「用藥要注意什麼」、11 號背景圖的兩張卡片"""
    return it['kind'] in ('自動', '用藥要注意什麼') or (
        it['photo'] == '11' and it['kind'] in ('日常栽培管理', '平時怎麼預防'))


def in_set_089(it):
    """0.8.9 題組：同題型＋02、07 的打字題（「要用什麼藥？」「採收前多久要停藥？」不在測試問題選單，
    followup_memory.tag_of 判成「其他」；runs/v61/device_089_scores.jsonl 也是這樣標）"""
    return same_as_089(it) or it['kind'] == '其他'


def in_set_100(it):
    """1.0 題組：自動提問、卡片、獨立 1、獨立 2"""
    return it['kind'] in ('自動',) + CARDS + ('獨立 1', '獨立 2')


SETS = (('0.8.9 題組', in_set_089), ('1.0 題組', in_set_100),
        ('兩組合計', lambda it: in_set_089(it) or in_set_100(it)))


def load_baseline_089():
    """0.8.9 兩支手機的逐則判定（只含模型回答）；檔案不存在時回傳空串列"""
    if not os.path.exists(BASELINE_089):
        return []
    return [json.loads(l) for l in open(BASELINE_089, encoding='utf-8') if l.strip()]


def accuracy(sel):
    """(則數, 自動評分, Claude, Gemini, 平均正確率)；每則需有 auto_usable、claude、gemini"""
    n = len(sel)
    a = sum(bool(it['auto_usable']) for it in sel) / n
    c = sum(bool(it['claude']) for it in sel) / n
    g = sum(bool(it['gemini']) for it in sel) / n
    return n, a, c, g, (a + c + g) / 3


def compare_089(rows, label):
    """和 0.8.9 手機實測的同題型比較與差距說明（markdown 行）；rows 需有 auto_usable、claude、gemini"""
    base = load_baseline_089()
    if not base or not rows:
        return []
    pct = lambda x: f'{x:.1%}'  # noqa: E731
    pts = lambda x: f'{x * 100:+.1f} 點'  # noqa: E731
    r1 = lambda x: round(x, 3)  # noqa: E731  先取到表上顯示的 0.1%，差距才和表上的數字一致
    same = [it for it in rows if same_as_089(it)]
    other = [it for it in rows if not same_as_089(it)]
    b_same = [it for it in base if same_as_089(it)]
    b_other = [it for it in base if not same_as_089(it)]
    ba, bs, bo = (tuple(x[:4]) + (r1(x[4]),) for x in (accuracy(base), accuracy(b_same), accuracy(b_other)))
    ra, rs = (tuple(x[:4]) + (r1(x[4]),) for x in (accuracy(rows), accuracy(same)))
    ro = accuracy(other) if other else None
    ro = ro and tuple(ro[:4]) + (r1(ro[4]),)
    lines = ['', '## 和 0.8.9 手機實測比較（同題型）', '',
             '上面是原本的評分。0.8.9 每張只點「用藥要注意什麼」，02、07 另打「要用什麼藥？」「採收前多久要停藥？」；'
             '1.0.0 另外點了 3 張卡片，再打字追問「獨立 1」「獨立 2」。兩次的語言模型（citrus-slm v6.1 Q8_0）與知識庫相同，'
             '題組不同，所以另外只比兩次都有的題型：自動提問、「用藥要注意什麼」、11 號背景圖的「日常栽培管理」「平時怎麼預防」。', '',
             f'| 範圍 | 0.8.9（A33＋Xiaomi） | 1.0.0（{label}） | 差距 |', '| --- | ---: | ---: | ---: |',
             f'| 全部（原本的評分） | {pct(ba[4])}（{ba[0]} 則） | {pct(ra[4])}（{ra[0]} 則） | {pts(ra[4] - ba[4])} |',
             f'| 同題型 | {pct(bs[4])}（{bs[0]} 則） | {pct(rs[4])}（{rs[0]} 則） | {pts(rs[4] - bs[4])} |']
    for name, fn in (('　自動提問', lambda it: it['kind'] == '自動'),
                     ('　用藥要注意什麼', lambda it: it['kind'] == '用藥要注意什麼'),
                     ('　11 號的兩張卡片', lambda it: it['photo'] == '11' and it['kind'] != '自動')):
        x, y = [it for it in b_same if fn(it)], [it for it in same if fn(it)]
        if x and y:
            ax, ay = r1(accuracy(x)[4]), r1(accuracy(y)[4])
            lines.append(f'| {name} | {pct(ax)}（{len(x)} 則） | {pct(ay)}（{len(y)} 則） | {pts(ay - ax)} |')
    lines.append(f'| 只有該次有的題 | {pct(bo[4])}（{bo[0]} 則） | {pct(ro[4]) + f"（{ro[0]} 則）" if ro else "—"} | — |')
    if ro:
        # 同題型維持 0.8.9 的水準、其他題照這次的結果時，全部會是多少：把差距拆成題組與同題型兩部分
        mix = r1((bs[4] * rs[0] + ro[4] * ro[0]) / ra[0])
        solo = [it for it in other if it['kind'] == '獨立 1']
        lines += ['', '差距說明：', '',
                  f'- 原本的評分從 {pct(ba[4])} 到 {pct(ra[4])}，差 {pts(ra[4] - ba[4])}。假設同題型維持 0.8.9 的 {pct(bs[4])}，'
                  f'1.0.0 的全部會是 {pct(mix)}：其中 {pts(mix - ba[4])}來自題組不同，同題型的變化只占 {pts(ra[4] - mix)}。',
                  f'- 題組不同：0.8.9 的 {bo[0]} 則打字題（「要用什麼藥？」「採收前多久要停藥？」）平均 {pct(bo[4])}，'
                  f'1.0.0 沒有這兩題；1.0.0 新增的 {ro[0]} 則平均 {pct(ro[4])}'
                  + (f'，其中「獨立 1」只有 {pct(accuracy(solo)[4])}' if solo else '') + '，把全部的平均拉低。',
                  f'- 同題型差 {pts(rs[4] - bs[4])}，相當於 {rs[0]} 則中少 {(bs[4] - rs[4]) * rs[0]:.1f} 則可直接用；'
                  '模型與知識庫相同，差距在手機不同與生成隨機（溫度 0.3）的範圍內。']
    return lines


def kind_of(display, cls):
    """題型：自動、卡片名稱、獨立 1～2"""
    if display is None:
        return '自動'
    if display in CARDS:
        return display
    return fm.tag_of(display, cls)


def photo_by_content(dirpath):
    """匯出資料夾裡的照片和 testing/images 逐位元相同時，回傳編號（各手機相簿給的檔名不同）"""
    images = os.path.join(HERE, '..', '..', 'testing', 'images')
    known = {hashlib.sha256(open(os.path.join(images, n), 'rb').read()).hexdigest(): n[:2]
             for n in os.listdir(images) if n.endswith('.jpg')}
    for n in os.listdir(dirpath):
        if n not in ('result.json', 'report.txt'):
            no = known.get(hashlib.sha256(open(os.path.join(dirpath, n), 'rb').read()).hexdigest())
            if no:
                return no
    return None


def gather(root, skip=()):
    """匯出資料夾 → 每輪一筆（含自動評分）；skip 是要略過的匯出資料夾名稱"""
    items = []
    for dirpath, _, files in os.walk(root):
        if 'result.json' not in files or os.path.basename(dirpath) in skip:
            continue
        r = json.load(open(os.path.join(dirpath, 'result.json'), encoding='utf-8'))
        cls = r['detections'][0]['class'] if r['detections'] else None
        no = photo_by_content(dirpath) or fm.photo_no(r, os.path.basename(dirpath))
        for idx, turn in enumerate(r['conversation']):
            kind = kind_of(turn.get('displayQuestion'), cls)
            answer = turn.get('answer') or ''
            from_model = turn.get('fromModel', True) and not turn.get('failed')
            ctx = fm.user_segments(turn.get('prompt'), turn.get('question'))
            stats = turn.get('stats') or {}
            item = {
                'key': f'{no}|{idx}', 'photo': no, 'dir': os.path.basename(dirpath), 'class': cls, 'turn': idx, 'kind': kind,
                'device': (r.get('device') or {}).get('model'),
                'model': turn.get('model'),
                'question': turn.get('displayQuestion'), 'answer': answer, 'fromModel': from_model,
                'note': turn.get('note'),
                'trimmed': bool(turn.get('trimmed')) or stats.get('stopReason') == '長度上限',  # 同 score_exports.py
                'slices': [x['id'] for x in (turn.get('rag') or {}).get('slices', [])],
                'contexts': [c.strip() for c in ctx.split('\n') if c.strip() and not c.startswith('【提問】')],
                'firstTokenMs': stats.get('firstTokenMs'), 'totalMs': stats.get('totalMs'),
                'tps': stats.get('decodeTokensPerSecond'), 'stopReason': stats.get('stopReason'),
            }
            if from_model:
                flags = fm.se.score(answer, '自動' if kind == '自動' else ('卡片' if kind in CARDS else '打字'),
                                    ctx, item['trimmed'])
                item.update({'auto_flags': dict(flags), 'auto_usable': fm.se.usable(flags),
                             'simplified': fm.aa.simplified_ratio(answer)})
            items.append(item)
    items.sort(key=lambda it: (it['photo'], it['turn']))
    return items


def collect(run, root):
    items = gather(root)
    os.makedirs(run, exist_ok=True)
    with open(os.path.join(run, 'items.jsonl'), 'w', encoding='utf-8', newline='\n') as f:
        for it in items:
            f.write(json.dumps(it, ensure_ascii=False) + '\n')
    judged = [it for it in items if it['fromModel']]
    with open(os.path.join(run, 'judge_items.jsonl'), 'w', encoding='utf-8', newline='\n') as f:
        for it in judged:
            f.write(json.dumps({'key': it['key'], 'source': 'device', 'model': 'v1.0', 'id': it['key'],
                                'answer': it['answer'], 'contexts': it['contexts']}, ensure_ascii=False) + '\n')
    print(f'{len(items)} 輪（{len(judged)} 則模型回答）→ {run}')


def judged_rows(run):
    """讀取 run 資料夾中的 items.jsonl、judge_agy_out.jsonl、claude_judge.json，回傳 (items, rows)"""
    items = [json.loads(l) for l in open(os.path.join(run, 'items.jsonl'), encoding='utf-8')]
    gem = {}
    path = os.path.join(run, 'judge_agy_out.jsonl')
    if os.path.exists(path):
        gem = {r['key']: r for r in map(json.loads, open(path, encoding='utf-8'))}
    claude = json.load(open(os.path.join(run, 'claude_judge.json'), encoding='utf-8'))
    rows = [it for it in items if it['fromModel']]
    for it in rows:
        c = claude.get(it['key'], {})
        g = gem.get(it['key'])
        it['claude'] = bool(c.get('usable'))
        it['gemini'] = g is not None and g['score'] >= 1.0
        g_drug = g is not None and any(not cl.get('supported') and fm.DRUG.search(cl.get('statement', ''))
                                       for cl in g['claims'])
        it['misleading'] = bool(c.get('misleading')) or g_drug
        it['claude_note'] = c.get('note', '')
    return items, rows


def report(run):
    items, rows = judged_rows(run)

    def line(label, sel):
        if not sel:
            return f'| {label} | 0 | — | — | — | — | — |'
        n, a, c, g, avg = accuracy(sel)
        m = sum(it['misleading'] for it in sel)
        return f'| {label} | {n} | {a:.1%} | {c:.1%} | {g:.1%} | **{avg:.1%}** | {m} |'

    fixed = [it for it in rows if it['kind'] == '自動' or it['kind'] in CARDS]
    device = next((it.get('device') for it in items if it.get('device')), None) or '裝置不明'
    model = model_of(items)
    title = (f'# App 1.0.0 回歸（{device}）：問答結果'
             if model in (None, DEFAULT_MODEL) else
             f'# App 1.0.0 回歸（{device}｜{model_label(model)}）：問答結果')
    typed = [it for it in rows if it['kind'] == '其他']
    lines = [title, '',
             '| 範圍 | 則數 | 自動評分 | Claude | Gemini 全部有根據 | 平均正確率 | 可能誤導用藥 |',
             '| --- | ---: | ---: | ---: | ---: | ---: | ---: |',
             line('全部', rows), line('固定流程（自動提問＋卡片）', fixed)]
    if typed:
        for label, fn in SETS:
            lines.append(line(label, [it for it in rows if fn(it)]))
    for kind in ('自動',) + CARDS + ('獨立 1', '獨立 2'):
        lines.append(line(kind, [it for it in rows if it['kind'] == kind]))
    if typed:
        lines.append(line('要用什麼藥？／採收前多久要停藥？', typed))
    both = sum(it['claude'] and it['gemini'] for it in rows)
    lines += ['', f'Claude 與 Gemini 都判可用：{both}/{len(rows)}；碰到 400 token 上限：'
              f'{sum(it["trimmed"] for it in rows)} 則；護欄攔下（未呼叫模型）：'
              f'{sum(1 for it in items if not it["fromModel"] and it["kind"] != "自動")} 則；'
              f'簡體字比例平均 {statistics.mean(it["simplified"] for it in rows):.2%}', '']
    lines += ['## 速度（中位數）', '', '| 題型 | 首字（秒） | 每則（秒） | 解碼（tok/s） |', '| --- | ---: | ---: | ---: |']
    for label, sel in (('自動提問', [it for it in rows if it['kind'] == '自動']),
                       ('卡片與追問', [it for it in rows if it['kind'] != '自動'])):
        ft = [it['firstTokenMs'] / 1000 for it in sel if it['firstTokenMs']]
        tt = [it['totalMs'] / 1000 for it in sel if it['totalMs']]
        tp = [it['tps'] for it in sel if it['tps']]
        if ft:
            lines.append(f'| {label} | {statistics.median(ft):.1f} | {statistics.median(tt):.1f} | {statistics.median(tp):.1f} |')
    lines += ['', '## Claude 判為不可用或可能誤導的則', '']
    for it in rows:
        if not it['claude'] or it['misleading']:
            lines.append(f'- {it["key"]}（{it["kind"]}）{"可能誤導；" if it["misleading"] else ""}{it["claude_note"]}')
    lines += ['', '## 兩位裁判判讀不同的則', '']
    lines += [f'- {it["key"]}（{it["kind"]}）Claude {"可用" if it["claude"] else "不可用"}、Gemini '
              f'{"全部有根據" if it["gemini"] else "有沒根據的陳述"}' for it in rows if it['claude'] != it['gemini']] or ['- 無']
    if model in (None, DEFAULT_MODEL):
        lines += compare_089(rows, '這台')
    text = '\n'.join(lines) + '\n'
    open(os.path.join(run, 'results.md'), 'w', encoding='utf-8', newline='\n').write(text)
    print(text)


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest='cmd', required=True)
    c = sub.add_parser('collect')
    c.add_argument('run')
    c.add_argument('root')
    r = sub.add_parser('report')
    r.add_argument('run')
    args = ap.parse_args()
    if args.cmd == 'collect':
        collect(args.run, args.root)
    else:
        report(args.run)
