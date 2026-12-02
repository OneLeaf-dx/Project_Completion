# -*- coding: utf-8 -*-
"""一次 pipeline 評測（runs/<名稱>）加上平板實測，整理階段性評測用過的生成端指標的輸入。

  python run_metrics_items.py runs/gemma --device 0.9.3=D:/Downloads/APP0.9.3test

檢索類指標（Hit Rate、MRR、NDCG、Context Relevance）與 Context Recall 只看檢索與標準答案，換語言模型不會變，
沿用 runs/stage_0810 的結果，這裡不產生。輸出（runs/<名稱>/）：
- ans_items.jsonl：回答相關性（eval 每個模型 88 則＋平板每則）
- e2e_pairs.jsonl：有標準答案的回答（固定題 47 題＋平板的自動提問與卡片）
- faith_items.jsonl：平板回答的忠實度（7B 用）；同時把同樣的項目補進 judge_items.jsonl（Gemini 用）
平板回答以匯出裡的模型檔名分組，標籤是「<App 版本>-<評測標籤>」，key 與 judge_items.py 相同：
device|標籤|Tablet/匯出資料夾|輪
"""
import argparse
import collections
import json
import os

import metric_rubrics as mr
from metrics_items import contexts_of, jl, norm_user, question_of, write

HERE = os.path.dirname(os.path.abspath(__file__))


def label_of(gguf):
    """citrus-slm-gemma4-e2b-q4_k_m.gguf → gemma4-e2b；pipeline.sh 的評測標籤 Q4_K_M 不加格式"""
    name = gguf.removeprefix('citrus-slm-').removesuffix('.gguf')
    return name.removesuffix('-q4_k_m')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('run')
    ap.add_argument('--device', action='append', default=[], help='<App 版本>=<adb pull 下來的匯出資料夾>')
    args = ap.parse_args()
    run = args.run

    prompts = jl(os.path.join(HERE, 'data', 'eval_prompts.jsonl'))
    system = prompts[0]['system']
    train = collections.defaultdict(set)
    for t in jl(os.path.join(HERE, 'data', 'train_v61.jsonl')):
        train[(t['system'], t['user'])].add(t['answer'])
    ref_of = {}
    for key, answers in train.items():
        assert len(answers) == 1, key
        ref_of[key] = next(iter(answers))

    ans, e2e, faith = [], [], []
    for o in jl(os.path.join(run, 'eval_out.jsonl')):
        p = next(x for x in prompts if x['id'] == o['id'])
        q = question_of(p['user'])
        ans.append({'key': f'ar|eval|{o["model"]}|{o["id"]}', 'question': q, 'answer': o['answer'],
                    'prompt': mr.answer_single(q, o['answer'])})
        ref = ref_of.get((p['system'], p['user']))
        if ref:
            e2e.append({'key': f'e2e|eval|{o["model"]}|{o["id"]}', 'group': 'eval', 'model': o['model'], 'id': o['id'],
                        'candidate': o['answer'], 'reference': ref, 'rewritten_v61': False})
    for ex in args.device:
        version, root = ex.split('=', 1)
        for folder in sorted(os.listdir(root)):
            path = os.path.join(root, folder, 'result.json')
            if not os.path.exists(path):
                continue
            r = json.load(open(path, encoding='utf-8'))
            for i, t in enumerate(r.get('conversation') or []):
                if not (t.get('fromModel') and t.get('answer') and t.get('question')):
                    continue
                label = f'{version}-{label_of(t["model"])}'
                key = f'device|{label}|Tablet/{folder}|{i}'
                q = question_of(t['question'])
                ans.append({'key': f'ar|{key}', 'question': q, 'answer': t['answer'], 'prompt': mr.answer_single(q, t['answer'])})
                ref = ref_of.get((system, t['question'])) or ref_of.get((system, norm_user(t['question'])))
                if ref:
                    e2e.append({'key': f'e2e|{key}', 'group': f'device {label}', 'model': label_of(t['model']), 'id': key,
                                'candidate': t['answer'], 'reference': ref, 'rewritten_v61': False})
                faith.append({'key': key, 'source': 'device', 'model': label, 'id': key.split('|', 2)[2],
                              'answer': t['answer'], 'contexts': contexts_of(t['question'])})

    write(os.path.join(run, 'ans_items.jsonl'), ans)
    write(os.path.join(run, 'e2e_pairs.jsonl'), e2e)
    write(os.path.join(run, 'faith_items.jsonl'), faith)
    judge_path = os.path.join(run, 'judge_items.jsonl')
    judge = [it for it in jl(judge_path) if it['source'] != 'device'] + faith
    write(judge_path, judge)
    print(f'回答相關性 {len(ans)}｜端到端 {len(e2e)} {dict(collections.Counter(e["group"] for e in e2e))}｜'
          f'平板忠實度 {len(faith)}（judge_items.jsonl 共 {len(judge)}）')


if __name__ == '__main__':
    main()
