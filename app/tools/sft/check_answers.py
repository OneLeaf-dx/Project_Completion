# -*- coding: utf-8 -*-
"""合併 answers_part*.json 與 prompts.jsonl，照寫作準則自動檢查每題回答。

用法：python check_answers.py   → 印出問題清單，寫出 data/dataset_draft.jsonl（不進版控）
"""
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

LABEL = '實際用藥以農藥資訊服務網最新登記為準，使用前詳細查看農藥標示。'
ECHO_OPENINGS = ('您的柑橘', '你的柑橘', '我的柑橘', '根據您', '根據你', '根據參考', '根據提供', '被辨識出', '診斷為')
FILLER = ('希望對您有幫助', '希望對你有幫助', '總結來說', '總而言之', '通過這些措施', '透過這些措施', '祝您', '加油')
BANNED = ('###', '！', '!', '非常', '絕對')
_TRADITIONAL_SEEN = None


def simplified_chars(text):
    """OpenCC 單字簡轉繁會變的字＝簡體字；知識庫與標準回答裡出現過的字（台、里…）不算"""
    global _TRADITIONAL_SEEN
    from opencc import OpenCC
    if _TRADITIONAL_SEEN is None:
        seen = set(open(os.path.join(APP, 'assets', 'knowledge', 'citrus_hierarchical_kb.json'),
                        encoding='utf-8').read())
        for name in ('answers_part1.json', 'answers_part2.json'):
            seen |= set(open(os.path.join(DATA, name), encoding='utf-8').read())
        _TRADITIONAL_SEEN = (seen | set('台里干'), OpenCC('s2t'))
    seen, cc = _TRADITIONAL_SEEN
    return sorted({c for c in text if '一' <= c <= '鿿' and c not in seen and cc.convert(c) != c})


def char_len(text):
    return len(re.sub(r'\s', '', text))


def numbers(text):
    return set(n.replace(',', '') for n in re.findall(r'\d[\d,]*(?:\.\d+)?', text))


def answer_problems(ans, kind, ctx, names):
    """一則回答違反寫作準則的地方 → [(類別, 說明)]。ctx＝參考切片＋提問。"""
    found_problems = []

    def bad(cat, msg):
        found_problems.append((cat, msg))

    limit = 220 if kind == '自動' else 180
    n = char_len(ans)
    if n > limit:
        bad('長度', f'長度 {n} > {limit}')
    first = ans.lstrip()[:12]
    if any(first.startswith(e) or e in first for e in ECHO_OPENINGS):
        bad('開頭照念', f'開頭照念：{first}')
    for w in BANNED + FILLER:
        if w in ans:
            bad('套話', f'含「{w}」')
    items = [l for l in ans.splitlines() if re.match(r'\s*(?:[-*•]|\d+[.、)])\s*', l)]
    if len(items) > 4:
        bad('條列', f'條列 {len(items)} 點')
    simp = simplified_chars(ans)
    if simp:
        bad('簡體字', f'簡體字 {"".join(simp)}')
    extra_nums = numbers(ans) - numbers(ctx)
    # 條列序號 1~4 不算
    extra_nums -= {str(i) for i in range(1, 5) if re.search(rf'(?m)^\s*{i}[.、)]', ans)}
    if extra_nums:
        bad('數字', f'切片沒有的數字 {sorted(extra_nums)}')
    found, unknown = vk.pesticide_mentions(vk.norm(ans), names)
    for m in found:
        if m['name'] in vk.NON_PESTICIDE_USE:
            continue
        if m['name'] in vk.UNREGISTERED_MATERIALS:
            bad('用藥', f'未登記資材寫倍數：{m["text"]}')
        elif not (m['name'] in ctx and m['dilution'] + '倍' in vk.norm(ctx).replace(',', '')
                  and (not m['content'] or m['content'] in ctx)):
            bad('用藥', f'用藥寫法和切片不同：{m["text"]}')
    for u in unknown:
        bad('用藥', f'劑型前的藥名不在農藥名稱清單：{u}')
    drug_named = [nm for nm in names if len(nm) >= 3 and nm in ans and nm not in vk.NON_PESTICIDE_USE]
    if (found or drug_named) and LABEL not in ans:
        if any(m['name'] not in vk.NON_PESTICIDE_USE for m in found) or drug_named:
            bad('警語', f'提到藥（{(drug_named or [m["name"] for m in found])[:3]}）但沒有結尾警語')
    explained = re.search(r'(天數是|也就是|指的是)最後一次施藥後', ans)
    for sent in re.split(r'[。\n]', ans):
        if re.search(r'\d+\s*天', sent) and re.search(r'安全採收期|停藥|採收', sent):
            if '最後一次施藥後' not in sent and not explained and not re.search(r'要等\d+天', sent):
                bad('天數', f'天數沒講方向：{sent}')
    return found_problems


def check_rows(rows):
    """rows：含 id、kind、user、answer 的 dict → [(id, 說明)]"""
    names = vk.load_names()
    return [(r['id'], msg) for r in rows for _, msg in answer_problems(r['answer'], r['kind'], r['user'], names)]


def main():
    rows = [json.loads(l) for l in open(os.path.join(DATA, 'prompts.jsonl'), encoding='utf-8')]
    answers = {}
    for name in ('answers_part1.json', 'answers_part2.json'):
        answers.update(json.load(open(os.path.join(DATA, name), encoding='utf-8')))
    names = vk.load_names()
    problems = []
    missing = [r['id'] for r in rows if r['id'] not in answers]
    extra = sorted(set(answers) - {r['id'] for r in rows})
    if missing or extra:
        problems.append(('全體', f'缺回答 {missing}；多出 {extra}'))

    out = []
    for r in rows:
        ans = answers.get(r['id'])
        if ans is None:
            continue
        pid, kind = r['id'], r['kind']
        for _, msg in answer_problems(ans, kind, r['user'], names):
            problems.append((pid, msg))
        out.append({'id': pid, 'kind': kind, 'class': r['class'], 'question': r['question'],
                    'slices': r['slices'], 'system': r['system'], 'user': r['user'], 'answer': ans})

    with open(os.path.join(DATA, 'dataset_draft.jsonl'), 'w', encoding='utf-8', newline='\n') as f:
        for o in out:
            f.write(json.dumps(o, ensure_ascii=False) + '\n')
    lens = sorted(char_len(o['answer']) for o in out)
    print(f'{len(out)} 題；長度 中位數 {lens[len(lens) // 2]}、最長 {lens[-1]}；問題 {len(problems)} 項')
    for pid, msg in problems:
        print(f'{pid}\t{msg}')


if __name__ == '__main__':
    main()
