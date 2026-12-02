# -*- coding: utf-8 -*-
"""階段性評測（App 0.8.10）：整理三位裁判與端到端指標的輸入。

  METRICS_OUT=runs/stage_0810 flutter test tools/sft/dump_rankings_test.dart   # 先產生 rankings.jsonl、kb_slices.jsonl
  python metrics_items.py runs/stage_0810 --exports 0.8.8=<資料夾> --exports 0.8.9=<資料夾> --alias <組員>=A33 --alias <組員>=Xiaomi

輸出（都在 runs/stage_0810/）：
- questions.json：88 題評測的提問、類別、題型、App 送出的 2 筆切片
- rel_items.jsonl：88 題 × 34 筆切片的相關度判定（key＝rel|題號|切片 id）
- ans_items.jsonl：回答相關性（eval 的 v6、v6.1 Q8_0 各 88 則；手機 0.8.8、0.8.9）
- rec_items.jsonl：47 題固定題的 Context Recall（標準答案對 App 送出的切片）
- faith_items.jsonl：手機 0.8.9 的忠實度（7B 補判；key 與 runs/v61/judge_items.jsonl 相同）
- e2e_pairs.jsonl：有標準答案的回答與標準答案（電腦單次、多種子、手機）
"""
import argparse
import collections
import json
import os
import re

import metric_rubrics as mr

HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = ['v6', 'v6.1-q8_0']


def jl(path):
    return [json.loads(l) for l in open(path, encoding='utf-8') if l.strip()]


def write(path, rows):
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        for r in rows:
            f.write(json.dumps(r, ensure_ascii=False) + '\n')


def question_of(user):
    return user.split('【提問】：', 1)[-1].strip()


def contexts_of(user):
    body = user.split('【參考切片】：', 1)[-1].split('【提問】', 1)[0]
    return [c.strip() for c in body.split('\n') if c.strip()]


def norm_user(user):
    """手機上打字的問號可能是半形或沒打；正規化後才對得上訓練資料的標準答案"""
    head, _, q = user.rpartition('【提問】：')
    q = re.sub(r'[?？]\s*$', '', q.strip()) + '？'
    return f'{head}【提問】：{q}'


def device_turns(label, root, alias):
    """與 judge_items.py 相同的走訪與 key：device|標籤|代號/匯出資料夾|輪"""
    for dirpath, dirs, files in os.walk(root):
        dirs.sort()
        if 'result.json' not in files:
            continue
        r = json.load(open(os.path.join(dirpath, 'result.json'), encoding='utf-8'))
        who = alias.get(os.path.relpath(dirpath, root).split(os.sep)[0])
        if who is None:
            continue
        for i, t in enumerate(r.get('conversation') or []):
            if t.get('fromModel') and t.get('answer') and t.get('question'):
                yield f'device|{label}|{who}/{os.path.basename(dirpath)}|{i}', t


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('run')
    ap.add_argument('--exports', action='append', default=[], help='<標籤>=<手機匯出資料夾>')
    ap.add_argument('--alias', action='append', default=[], help='<匯出資料夾第一層名稱>=<代號>')
    args = ap.parse_args()
    alias = dict(a.split('=', 1) for a in args.alias)
    run = args.run

    prompts = jl(os.path.join(HERE, 'data', 'eval_prompts.jsonl'))
    slices = jl(os.path.join(run, 'kb_slices.jsonl'))
    rankings = {r['id']: r['ranked'] for r in jl(os.path.join(run, 'rankings.jsonl'))}
    train = collections.defaultdict(list)
    for t in jl(os.path.join(HERE, 'data', 'train_v61.jsonl')):
        train[(t['system'], t['user'])].append(t['answer'])
    old = {(t['system'], t['user']): t['answer'] for t in jl(os.path.join(HERE, 'data', 'train.jsonl'))}

    questions = {}
    for p in prompts:
        key = (p['system'], p['user'])
        refs = sorted(set(train.get(key, [])))
        assert len(refs) <= 1, p['id']
        questions[p['id']] = {
            'set': p['set'], 'kind': p['kind'], 'class': p['class'], 'display': p['display'],
            'question': question_of(p['user']), 'slices': p['slices'], 'ranked': rankings[p['id']],
            'reference': refs[0] if refs else None,
            # v6.1 改寫過標準答案的題目（v6 是照舊答案訓練的，端到端比對另外列出排除這些題的結果）
            'rewritten_v61': bool(refs) and key in old and old[key] != refs[0],
        }
    json.dump(questions, open(os.path.join(run, 'questions.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

    rel = [{'key': f'rel|{pid}|{s["id"]}', 'id': pid, 'slice': s['id'], 'question': q['question'], 'chunk': s['text'],
            'prompt': mr.relevance_single(q['question'], s['text'])}
           for pid, q in questions.items() for s in slices]

    evals = {(o['model'], o['id']): o['answer'] for o in jl(os.path.join(HERE, 'runs', 'v61', 'eval_out.jsonl'))}
    ans, e2e = [], []
    for m in MODELS:
        for pid, q in questions.items():
            a = evals[(m, pid)]
            ans.append({'key': f'ar|eval|{m}|{pid}', 'question': q['question'], 'answer': a,
                        'prompt': mr.answer_single(q['question'], a)})
            if q['reference']:
                e2e.append({'key': f'e2e|eval|{m}|{pid}', 'group': 'eval', 'model': m, 'id': pid,
                            'candidate': a, 'reference': q['reference'], 'rewritten_v61': q['rewritten_v61']})
    by_id = {p['id']: p for p in prompts}
    for o in jl(os.path.join(HERE, 'runs', 'v61_seeds', 'eval_out.jsonl')):
        m, seed = o['model'].split('#')
        q = questions[o['id']]
        e2e.append({'key': f'e2e|seeds|{m}|{o["id"]}|{seed}', 'group': 'seeds', 'model': m, 'id': o['id'],
                    'candidate': o['answer'], 'reference': q['reference'], 'rewritten_v61': q['rewritten_v61']})

    faith = []
    for ex in args.exports:
        label, root = ex.split('=', 1)
        model = {'0.8.8': 'v6', '0.8.9': 'v6.1-q8_0'}[label]
        for key, t in device_turns(label, root, alias):
            q = question_of(t['question'])
            ans.append({'key': f'ar|{key}', 'question': q, 'answer': t['answer'], 'prompt': mr.answer_single(q, t['answer'])})
            sys_ = by_id['e-001']['system']
            refs = train.get((sys_, t['question'])) or train.get((sys_, norm_user(t['question'])))
            if refs:
                e2e.append({'key': f'e2e|{key}', 'group': f'device {label}', 'model': model, 'id': key,
                            'candidate': t['answer'], 'reference': refs[0], 'rewritten_v61': False})
            if label == '0.8.9':
                faith.append({'key': key, 'source': 'device', 'model': label, 'id': key.split('|', 2)[2],
                              'answer': t['answer'], 'contexts': contexts_of(t['question'])})

    rec = [{'key': f'cr|{pid}', 'id': pid, 'reference': q['reference'],
            'contexts': [s['text'] for sid in q['slices'] for s in slices if s['id'] == sid],
            'prompt': None} for pid, q in questions.items() if q['reference']]
    for r in rec:
        r['prompt'] = mr.recall_single(r['reference'], r['contexts'])

    for name, rows in (('rel_items', rel), ('ans_items', ans), ('rec_items', rec), ('faith_items', faith), ('e2e_pairs', e2e)):
        write(os.path.join(run, f'{name}.jsonl'), rows)
    print(f'題目 {len(questions)}（有標準答案 {sum(1 for q in questions.values() if q["reference"])}，'
          f'v6.1 改寫 {sum(q["rewritten_v61"] for q in questions.values())}）｜相關度 {len(rel)}｜回答相關性 {len(ans)}｜'
          f'Context Recall {len(rec)}｜忠實度補判 {len(faith)}｜端到端 {len(e2e)} '
          f'{dict(collections.Counter(e["group"] for e in e2e))}')


if __name__ == '__main__':
    main()
