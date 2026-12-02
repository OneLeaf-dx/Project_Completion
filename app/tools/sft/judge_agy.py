# -*- coding: utf-8 -*-
"""第二位 NLI 裁判：透過 Antigravity CLI（agy）呼叫 Gemini，判定規則同 citrus-ragas-eval 的 eval_faithfulness。

  python judge_agy.py runs/<名稱> [--model gemini-3.8-flash-high] [--workers 4] [--only eval]

讀 runs/<名稱>/judge_items.jsonl，同一份參考切片的回答合併成一次請求（每則分別拆陳述、判定），
寫出 runs/<名稱>/judge_agy_out.jsonl：{key, score, claims, analysis}。已判過的 key 會跳過（可中斷後續跑）。
agy 在空的暫存資料夾、--sandbox 下執行，不讀專案檔案。
"""
import argparse
import collections
import concurrent.futures
import json
import os
import re
import subprocess
import tempfile
import threading

RUBRIC = """你是一位嚴謹的計算語言學與農業自然語言推論（NLI）評審專家。
請逐則評估下列每一則【學生回答】中的各項事實陳述，是否能由【參考資料】所支持或語意推導（Faithfulness）。各則回答彼此獨立評分。

【參考資料】：
{ctx}

{answers}

【學術 NLI 評判標準】：
1. 請先將每則【學生回答】拆解為獨立客觀的原子事實陳述（Atomic Claims），忽略無實質事實的客套發語詞或結尾問候。
2. 語意蘊含判定 (supported = true)：
   - 若該陳述之事實直接記載於切片，或為切片內容的「同義詞替換」、「口語化換句話說」、「常理摘要總結」（病蟲名稱、病原類別、藥劑名稱與稀釋倍數完全吻合事實），判定為 true。
3. 矛盾或幻覺判定 (supported = false)：
   - 矛盾 (Contradiction)：陳述與切片事實直接衝突（如將細菌說成真菌、顛倒禁忌安全採收期）。
   - 幻覺 (Hallucination)：引入了切片完全未提及之特定病名、偽造拉丁學名、捏造化學成分或移花接木。
4. 每條陳述必須先輸出 analysis 分析理由（具體引用切片對應文句或指出缺乏依據），再給出 supported 的布林值。

只輸出嚴格的 JSON，不要使用任何工具、不要讀寫檔案：
{{"results": [{{"answer_id": "A1", "claims": [{{"statement": "陳述句內容", "analysis": "分析依據", "supported": true}}], "analysis": "總體簡評"}}]}}
"""


def clean_json(text):
    text = (text or '').strip()
    m = re.search(r'```(?:json)?\s*([\s\S]*?)\s*```', text, re.IGNORECASE)
    if m:
        return m.group(1).strip()
    m = re.search(r'(\{[\s\S]*\})', text)
    return m.group(1).strip() if m else text


def call_agy(prompt, model, workdir):
    r = subprocess.run(['agy', '-p', prompt, '--model', model, '--output-format', 'json', '--print-timeout', '600s',
                        '--sandbox', '--disable-slash-commands'],
                       capture_output=True, text=True, encoding='utf-8', cwd=workdir, timeout=700, stdin=subprocess.DEVNULL)
    outer = json.loads(r.stdout.strip().splitlines()[-1])
    if outer.get('status') != 'SUCCESS':
        raise RuntimeError(f'agy {outer.get("status")}: {r.stdout[-300:]} {r.stderr[-300:]}')
    return json.loads(clean_json(outer['response']))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('run')
    ap.add_argument('--model', default='gemini-3.8-flash-high')
    ap.add_argument('--workers', type=int, default=4)
    ap.add_argument('--only', choices=['eval', 'device'])
    args = ap.parse_args()
    items = [json.loads(l) for l in open(os.path.join(args.run, 'judge_items.jsonl'), encoding='utf-8')]
    out_path = os.path.join(args.run, 'judge_agy_out.jsonl')
    done = set()
    if os.path.exists(out_path):
        done = {json.loads(l)['key'] for l in open(out_path, encoding='utf-8')}
    groups = collections.defaultdict(list)
    for it in items:
        if it['key'] in done or (args.only and it['source'] != args.only):
            continue
        groups['\n'.join(it['contexts'])].append(it)
    print(f'{sum(len(g) for g in groups.values())} 則待判，合併成 {len(groups)} 次請求（模型 {args.model}）')
    lock = threading.Lock()
    workdir = tempfile.mkdtemp(prefix='agy-judge-')

    def judge(ctx, group):
        answers = '\n\n'.join(f'【學生回答 A{i + 1}】：\n{it["answer"]}' for i, it in enumerate(group))
        prompt = RUBRIC.format(ctx=ctx, answers=answers)
        for attempt in range(3):
            try:
                data = call_agy(prompt, args.model, workdir)
                by_id = {r.get('answer_id'): r for r in data.get('results', [])}
                rows = []
                for i, it in enumerate(group):
                    r = by_id.get(f'A{i + 1}', {})
                    claims = r.get('claims') or []
                    score = round(sum(1 for c in claims if c.get('supported') is True) / len(claims), 4) if claims else 0.0
                    rows.append({'key': it['key'], 'score': score, 'claims': claims, 'analysis': r.get('analysis', '')})
                with lock, open(out_path, 'a', encoding='utf-8', newline='\n') as f:
                    for row in rows:
                        f.write(json.dumps(row, ensure_ascii=False) + '\n')
                return len(rows)
            except Exception as e:  # noqa: BLE001  逾時、JSON 壞掉都重試
                err = e
        print('失敗', group[0]['key'], err)
        return 0

    n = 0
    with concurrent.futures.ThreadPoolExecutor(args.workers) as pool:
        for k in pool.map(lambda kv: judge(*kv), groups.items()):
            n += k
            if n and n % 50 < k:
                print(f'  已判 {n} 則')
    print(f'完成 {n} 則 → {out_path}')


if __name__ == '__main__':
    main()
