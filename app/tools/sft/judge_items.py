# -*- coding: utf-8 -*-
"""把評測回答與手機實測回答整理成 NLI 裁判的輸入（colab/judge.sh 用）。

  python judge_items.py runs/v61 [--extra runs/v6:v5] [--exports 標籤=資料夾 ...] [--alias 組員=手機 ...]

輸出 runs/<名稱>/judge_items.jsonl，每筆 {key, source, model, id, answer, contexts}；
key＝「eval|模型|題號」或「device|標籤|測試者/匯出資料夾|輪」；測試者用 --alias 換成手機代號，姓名不進版控。contexts 是送給模型的參考切片（每筆一段）。
"""
import argparse
import json
import os
import re

import score_eval as se


def contexts_of(user):
    body = user.split('【參考切片】：', 1)[-1].split('【提問】', 1)[0]
    return [c.strip() for c in body.split('\n') if c.strip()]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('run')
    ap.add_argument('--extra', action='append', default=[], help='runs/<名稱>:<模型>')
    ap.add_argument('--exports', action='append', default=[], help='<標籤>=<手機匯出資料夾>')
    ap.add_argument('--alias', action='append', default=[], help='<匯出資料夾第一層名稱>=<代號>')
    args = ap.parse_args()
    alias = dict(a.split('=', 1) for a in args.alias)
    prompts, models, scored = se.load_run(args.run)
    for ex in args.extra:
        run_dir, m = ex.rsplit(':', 1)
        _, _, other = se.load_run(run_dir)
        scored[m] = other[m]
        models.insert(0, m)
    items = []
    for m in models:
        for pid, (answer, _, _) in scored[m].items():
            items.append({'key': f'eval|{m}|{pid}', 'source': 'eval', 'model': m, 'id': pid,
                          'answer': answer, 'contexts': contexts_of(prompts[pid]['user'])})
    for ex in args.exports:
        label, root = ex.split('=', 1)
        for dirpath, _, files in os.walk(root):
            if 'result.json' not in files:
                continue
            r = json.load(open(os.path.join(dirpath, 'result.json'), encoding='utf-8'))
            for i, turn in enumerate(r.get('conversation') or []):
                if turn.get('fromModel') and turn.get('answer') and turn.get('question'):
                    who = os.path.relpath(dirpath, root).split(os.sep)[0]
                    who = alias.get(who, who)
                    items.append({'key': f'device|{label}|{who}/{os.path.basename(dirpath)}|{i}', 'source': 'device',
                                  'model': label, 'id': f'{who}/{os.path.basename(dirpath)}|{i}',
                                  'answer': turn['answer'], 'contexts': contexts_of(turn['question'])})
    out = os.path.join(args.run, 'judge_items.jsonl')
    with open(out, 'w', encoding='utf-8', newline='\n') as f:
        for it in items:
            f.write(json.dumps(it, ensure_ascii=False) + '\n')
    print(f'寫出 {out}：{len(items)} 筆')


if __name__ == '__main__':
    main()
