# -*- coding: utf-8 -*-
"""逐 token 機率探測的輸入與判讀（Colab 端是 colab/probe.sh、colab/probe.py）。

  python probe_cases.py build runs/<名稱> e-010 e-048
      → runs/<名稱>/probe_cases.json：每題三種生成（App 參數、greedy＋重複懲罰 1.05、greedy＋不懲罰）
  python probe_cases.py show runs/<名稱> "e-010=\\n3." "e-048=\\n2."
      → 每個模型、每種生成，在回答出現該記號之後的 4 個 token 與前幾名的機率

不要用「把前文接在 prompt 後面、看下一個字」的做法：前文結尾的空白（例如「3. 」）斷字和模型自己生成時不同，
2026-10-06 試過，Q8_0 自己生成時第 2 點寫「登記藥劑」，接前文時卻變成「秋梢期」。所以只看生成過程中實際走過的 token。
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
APP_PARAMS = dict(n_predict=400, temperature=0.3, repeat_penalty=1.05)
VARIANTS = [('App 參數', APP_PARAMS),
            ('greedy、懲罰 1.05', {**APP_PARAMS, 'temperature': 0}),
            ('greedy、懲罰 1.00', {**APP_PARAMS, 'temperature': 0, 'repeat_penalty': 1.0})]


def build(run_dir, ids):
    prompts = {json.loads(l)['id']: json.loads(l) for l in open(os.path.join(HERE, 'data', 'eval_prompts.jsonl'), encoding='utf-8')}
    cases = []
    for pid in ids:
        p = prompts[pid]
        chat = (f"<|im_start|>system\n{p['system']}<|im_end|>\n"
                f"<|im_start|>user\n{p['user']}<|im_end|>\n<|im_start|>assistant\n")
        for label, params in VARIANTS:
            cases.append({'name': f'{pid}|{label}', 'prompt': chat, 'params': params, 'n_probs': 8})
    out = os.path.join(run_dir, 'probe_cases.json')
    json.dump(cases, open(out, 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=1)
    print(f'寫出 {out}：{len(cases)} 筆')


def show(run_dir, marks):
    marks = dict(m.split('=', 1) for m in marks)
    marks = {k: v.replace('\\n', '\n') for k, v in marks.items()}  # 命令列打的 \n 換成換行
    for r in json.load(open(os.path.join(run_dir, 'probe_out.json'), encoding='utf-8')):
        pid = r['case'].split('|')[0]
        if pid not in marks:
            continue
        text = ''
        for i, s in enumerate(r['steps']):
            text += s['token']
            if text.rstrip(' ').endswith(marks[pid]):
                print(f"\n[{r['model']}] {r['case']}：{marks[pid].strip()} 之後")
                for s2 in r['steps'][i + 1:i + 5]:
                    print(f"   選了 {s2['token']!r:8}｜", '、'.join(f'{t!r} {p:.3f}' for t, p in s2['top'][:6]))
                break
        print(f"   全文：{r['content'][:160]!r}")


if __name__ == '__main__':
    cmd, run_dir, *rest = sys.argv[1:]
    {'build': build, 'show': show}[cmd](run_dir, rest)
