# -*- coding: utf-8 -*-
"""多種子評測（colab/reeval.sh 加 EVAL_SEEDS）的驗收統計：同一題換亂數種子，會不會寫出嚴重的錯。

  python score_seeds.py runs/<名稱> list [起] [迄] [--all] → 還沒人工確認的回答（--all 連已判的一起列）（自動評分的嚴重項目，或 Gemini 判有陳述沒根據），同一題同一個回答只列一次
  python score_seeds.py runs/<名稱> summary          → 各模型的驗收數字

人工確認寫在 runs/<名稱>/claude_severe.json：{「模型|題號|回答雜湊」: {"severe": true/false, "note": "…"}}。
沒被自動評分或 Gemini 標出的回答視為沒有嚴重錯誤（固定題沒有「問別種」，句句有根據但用錯對象的錯較少）。
"""
import collections
import hashlib
import json
import os
import sys

import plot_runs as pr
import score_eval as se
from grounding import blocked_drugs


def key_of(model, pid, answer):
    return f'{model}|{pid}|{hashlib.sha1(answer.encode("utf-8")).hexdigest()[:8]}'


def load(run_dir):
    prompts, labels, scored = se.load_run(run_dir)
    gem = {}
    path = os.path.join(run_dir, 'judge_agy_out.jsonl')
    if os.path.exists(path):
        gem = {r['key']: r['score'] for r in map(json.loads, open(path, encoding='utf-8'))}
    by_model = collections.defaultdict(dict)  # 模型 → 種子 → {題號: (回答, flags, Gemini)}
    for label in labels:
        model, _, seed = label.partition('#s')
        by_model[model][seed] = {pid: (a, f, gem.get(f'eval|{label}|{pid}')) for pid, (a, f, _) in scored[label].items()}
    return prompts, by_model


def candidates(prompts, by_model):
    out = collections.OrderedDict()
    for model, seeds in by_model.items():
        for seed, answers in seeds.items():
            for pid, (a, flags, g) in answers.items():
                serious = [c for c in flags if c in se.SERIOUS]
                if serious or (g is not None and g < 1):
                    k = key_of(model, pid, a)
                    item = out.setdefault(k, {'model': model, 'pid': pid, 'answer': a, 'seeds': [], 'flags': serious, 'gemini': g})
                    item['seeds'].append(seed)
    return out


def main():
    run_dir, cmd, *rest = sys.argv[1:]
    prompts, by_model = load(run_dir)
    cand = candidates(prompts, by_model)
    path = os.path.join(run_dir, 'claude_severe.json')
    judged = json.load(open(path, encoding='utf-8')) if os.path.exists(path) else {}
    if cmd == 'list':
        items = sorted(((k, v) for k, v in cand.items() if k not in judged or '--all' in rest), key=lambda kv: (kv[1]['pid'], kv[1]['model']))
        rest = [r for r in rest if r != '--all']
        a, b = (int(rest[0]), int(rest[1])) if rest else (0, len(items))
        last = None
        for i, (k, it) in enumerate(items[a:b], a):
            if it['pid'] != last:
                p = prompts[it['pid']]
                print(f"\n######## {it['pid']} {p['kind']} {p['class']} {p['display']}")
                print('切片：', p['user'].split('【參考切片】：', 1)[-1].split('【提問】', 1)[0].strip())
                last = it['pid']
            mark = '' if k not in judged else f"（已判 severe={judged[k]['severe']}）"
            print(f"--- [{i}] {k} 種子 {','.join(it['seeds'])} 自動 {it['flags']} Gemini {it['gemini']}{mark}")
            print(it['answer'].replace('\n', ' ／ '))
        print(f'\n共 {len(items)} 則待確認，已判 {sum(k in judged for k in cand)}')
        return
    print('模型｜回答數｜可直接用（自動評分）｜寫成不要用登記用藥｜0.8.8 已知錯誤重現｜可能誤導（人工確認）｜待確認')
    for model, seeds in by_model.items():
        n = ok = blocked = known = known_total = severe = pending = 0
        for seed, answers in seeds.items():
            for pid, (a, flags, g) in answers.items():
                n += 1
                ok += se.usable(flags)
                blocked += bool(blocked_drugs(a, prompts[pid]['user'], se.NAMES))
                k = key_of(model, pid, a)
                if k in cand:
                    if k in judged:
                        severe += judged[k]['severe']
                    else:
                        pending += 1
            ke = pr.known_errors(prompts, {pid: v[0] for pid, v in answers.items()})
            known += sum(v[0] for v in ke.values())
            known_total += sum(v[1] for v in ke.values())
        print(f'{model}｜{n}｜{ok}（{ok / n:.0%}）｜{blocked}｜{known}/{known_total}｜{severe}（{severe / n:.1%}）｜{pending}')


if __name__ == '__main__':
    main()
