# -*- coding: utf-8 -*-
"""套用審查結果、加上換句話說的題目，產生訓練資料 train.jsonl。

  python build_dataset.py flat   → 寫出 para_questions.json（給 App 的 dump_prompts_test.dart 產生換句話說題目的 prompt）
  python build_dataset.py build [審查表.xlsx] [--rewrites data/rewrites_v61.json] [--fixed-weight 3] [-o data/train_v61.jsonl]
      → 讀審查表（判斷：空白／對＝保留，刪＝不要，要改＝用「修改後回答」；只有備註的要改題要先寫進 review_overrides.json）
      → 換句話說的題目：App 撈到的切片和原題相同才沿用原題回答
      → 全部再跑一次 check_answers 規則，寫出 train.jsonl
      --rewrites：之後版本的改寫（例如 v6.1），套在審查結果之後
      --fixed-weight N：App 固定送出的自動提問與卡片 prompt 各放 N 份（v6 是 1）
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.abspath(os.path.join(HERE, '..', '..'))  # APP repo 根目錄
DATA = os.path.join(HERE, 'data')
UPSTREAM = os.path.join(APP, '..', 'citrus-ragas-eval', 'scripts')  # 上游 validate_kb.py
PARA = os.path.join(HERE, 'paraphrases.json')


def load_jsonl(path):
    return [json.loads(l) for l in open(path, encoding='utf-8')]


def flat():
    p = json.load(open(PARA, encoding='utf-8'))
    q = json.load(open(os.path.join(HERE, 'questions.json'), encoding='utf-8'))
    out = {
        'classes': q['classes'],
        'generic_followups': [v for vs in p['generic_followups'].values() for v in vs],
        'specific_followups': {c: [v for vs in m.values() for v in vs] for c, m in p['specific_followups'].items()},
        'other_target_followups': {c: [v for vs in m.values() for v in vs] for c, m in p['other_target_followups'].items()},
        'identity_followups': {c: [v for vs in m.values() for v in vs] for c, m in p['identity_followups'].items()},
        'healthy_followups': [v for vs in p['healthy_followups'].values() for v in vs],
    }
    path = os.path.join(DATA, 'para_questions.json')
    json.dump(out, open(path, 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=1)
    print(path)


def source_of():
    """(類別, 換句話說) → 原題"""
    p = json.load(open(PARA, encoding='utf-8'))
    classes = list(json.load(open(os.path.join(HERE, 'questions.json'), encoding='utf-8'))['classes'])
    m = {}
    for src, vs in p['generic_followups'].items():
        for c in classes:
            for v in vs:
                m[(c, v)] = src
    for key in ('specific_followups', 'other_target_followups', 'identity_followups'):
        for c, d in p[key].items():
            for src, vs in d.items():
                for v in vs:
                    m[(c, v)] = src
    for src, vs in p['healthy_followups'].items():
        for v in vs:
            m[(None, v)] = src
    return m


def read_review(xlsx):
    from openpyxl import load_workbook
    wb = load_workbook(xlsx)
    verdicts = {}
    for name in ('重點審查', '自動通過'):
        for row in wb[name].iter_rows(min_row=2, values_only=True):
            if not row[0]:
                continue
            verdicts[row[0]] = ((row[7] or '').strip(), str(row[8] or '').strip(), str(row[9] or '').strip())
    return verdicts


def build(xlsx=None, rewrites=None, fixed_weight=1, out=None):
    import check_answers
    prompts = load_jsonl(os.path.join(DATA, 'prompts.jsonl'))
    answers = {}
    for name in ('answers_part1.json', 'answers_part2.json'):
        answers.update(json.load(open(os.path.join(DATA, name), encoding='utf-8')))
    overrides_path = os.path.join(DATA, 'review_overrides.json')
    overrides = json.load(open(overrides_path, encoding='utf-8')) if os.path.exists(overrides_path) else {}
    # review_overrides.json：依審查意見改寫的回答（審查者常把「怎麼改」寫在修改欄，不是回答本身），一律優先
    answers.update(overrides)
    dropped, changed, pending = [], sorted(overrides), []
    if xlsx:
        for pid, (verdict, fixed, note) in read_review(xlsx).items():
            if verdict == '刪':
                dropped.append(pid)
            elif verdict in ('要改', '改') and pid not in overrides:
                if fixed and fixed != 'None':
                    answers[pid] = fixed
                    changed.append(pid)
                else:
                    pending.append(f'{pid}：{note}')
    if rewrites:
        extra = json.load(open(rewrites, encoding='utf-8'))
        answers.update(extra)
        changed += sorted(extra)
    if pending:
        print('這些「要改」只有備註，先把改好的回答寫進 review_overrides.json：')
        print('\n'.join(pending))
        sys.exit(1)

    rows = []
    by_display = {}
    for p in prompts:
        if p['id'] in dropped:
            continue
        rows.append({**p, 'answer': answers[p['id']], 'source': p['id']})
        if p['kind'] in ('自動', '卡片'):
            for k in range(2, fixed_weight + 1):
                rows.append({**p, 'id': f'{p["id"]}#{k}', 'answer': answers[p['id']], 'source': p['id']})
        by_display[(p['class'], p['display'])] = p
    para_path = os.path.join(DATA, 'para_prompts.jsonl')
    para_kept, para_skipped = 0, []
    if os.path.exists(para_path):
        src_of = source_of()
        for p in load_jsonl(para_path):
            if p['kind'] in ('自動', '卡片'):
                continue  # 和原題完全相同
            src = by_display.get((p['class'], src_of.get((p['class'], p['display']))))
            if src is None:
                para_skipped.append(f'{p["class"]}｜{p["display"]}｜原題被刪或不存在')
            elif src['slices'] != p['slices']:
                para_skipped.append(f'{p["class"]}｜{p["display"]}｜切片 {p["slices"]} ≠ 原題 {src["slices"]}')
            else:
                para_kept += 1
                rows.append({**p, 'id': f'v6-p{para_kept:03d}', 'answer': answers[src['id']], 'source': src['id']})

    # 最後再跑一次自動檢查（審查者改過的回答也要符合準則）
    problems = check_answers.check_rows(rows)
    for pid, msg in problems:
        print(f'檢查：{pid}\t{msg}')
    out = out or os.path.join(DATA, 'train.jsonl')
    with open(out, 'w', encoding='utf-8', newline='\n') as f:
        for r in rows:
            f.write(json.dumps({k: r[k] for k in ('id', 'kind', 'class', 'source', 'system', 'user', 'answer')},
                               ensure_ascii=False) + '\n')
    print(f'{os.path.basename(out)} {len(rows)} 題（原題 {len(rows) - para_kept}、換句話說 {para_kept}；固定題各 {fixed_weight} 份）；'
          f'刪 {len(dropped)}、改 {len(changed)}；換句話說略過 {len(para_skipped)}；檢查問題 {len(problems)}')
    for s in para_skipped:
        print('  略過', s)


if __name__ == '__main__':
    if sys.argv[1] == 'flat':
        flat()
    else:
        import argparse
        ap = argparse.ArgumentParser()
        ap.add_argument('cmd')
        ap.add_argument('xlsx', nargs='?')
        ap.add_argument('--rewrites')
        ap.add_argument('--fixed-weight', type=int, default=1)
        ap.add_argument('-o', '--out')
        a = ap.parse_args()
        build(a.xlsx, a.rewrites, a.fixed_weight, a.out)
