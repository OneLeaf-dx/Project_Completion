# -*- coding: utf-8 -*-
"""階段性評測（App 0.8.10）：Gemini（經 Antigravity CLI）判三個新指標，判定標準與 7B 相同（metric_rubrics.py）。

  python judge_agy_metrics.py runs/stage_0810 [--model gemini-3.8-flash-high] [--workers 4] [--only rel|ans|rec]

- 切片相關度：同一題的切片合併成一次請求 → rel_agy_out.jsonl {key, grade, reason}。
  有 --pool 時只判 7B 或 Claude 至少一位給了分的切片（候選池）：最終標註取三位中位數，
  兩位都給 0 的切片不論 Gemini 怎麼判都是 0；池外的切片在 Gemini 自己的統計中記為 0
- 回答相關性：每 8 則合併成一次請求 → ans_agy_out.jsonl {key, score, reason}
- Context Recall：一題一次請求 → rec_agy_out.jsonl {key, score, claims}
已判過的 key 會跳過（可中斷後續跑）；Gemini 漏判的項目先寫出判到的部分，下一輪只補問漏掉的（最多 3 輪）。agy 在空的暫存資料夾、--sandbox 下執行，不讀專案檔案。
"""
import argparse
import collections
import concurrent.futures
import json
import os
import tempfile
import threading

import metric_rubrics as mr
from judge_agy import call_agy

ANS_BATCH = 8


def jl(path):
    return [json.loads(l) for l in open(path, encoding='utf-8') if l.strip()] if os.path.exists(path) else []


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('run')
    ap.add_argument('--model', default='gemini-3.8-flash-high')
    ap.add_argument('--workers', type=int, default=4)
    ap.add_argument('--only', choices=['rel', 'ans', 'rec'])
    ap.add_argument('--pool', action='store_true', help='切片相關度只判 7B 或 Claude 給了分的切片')
    args = ap.parse_args()
    lock = threading.Lock()
    workdir = tempfile.mkdtemp(prefix='agy-metrics-')
    for rnd in range(1, 4):
        jobs = build_jobs(args.run, args.only, args.pool)
        if not jobs:
            break
        print(f'第 {rnd} 輪：{len(jobs)} 次請求（模型 {args.model}）', flush=True)
        run_jobs(jobs, args, lock, workdir)
    print('剩下沒判到的請求：', len(build_jobs(args.run, args.only, args.pool)))


def slice_id(raw):
    return str(raw or '').replace('【', '').replace('】', '').replace('切片', '').strip()


def build_jobs(run, only, pool=False):
    jobs = []  # (輸出檔, prompt, 解析函式)
    keep = None
    if pool:
        keep = {r['key'] for name in ('rel_7b_out', 'rel_claude_out') for r in jl(os.path.join(run, f'{name}.jsonl'))
                if r.get('grade') in (1, 2)}

    if only in (None, 'rel'):
        out = os.path.join(run, 'rel_agy_out.jsonl')
        done = {r['key'] for r in jl(out)}
        groups = collections.defaultdict(list)
        for it in jl(os.path.join(run, 'rel_items.jsonl')):
            if it['key'] not in done and (keep is None or it['key'] in keep):
                groups[(it['id'], it['question'])].append(it)
        for (pid, q), items in groups.items():
            by_slice = {it['slice']: it for it in items}

            def parse(data, by_slice=by_slice):
                rows = []
                for r in data.get('results', []):
                    it = by_slice.get(slice_id(r.get('id')))
                    g = r.get('grade')
                    if it and str(g) in ('0', '1', '2'):
                        rows.append({'key': it['key'], 'grade': int(g), 'reason': r.get('reason', '')})
                if not rows:
                    raise ValueError('沒有判到任何切片')
                return rows
            jobs.append((out, mr.relevance_batch(q, [(it['slice'], it['chunk']) for it in items]), parse))

    if only in (None, 'ans'):
        out = os.path.join(run, 'ans_agy_out.jsonl')
        done = {r['key'] for r in jl(out)}
        todo = [it for it in jl(os.path.join(run, 'ans_items.jsonl')) if it['key'] not in done]
        for b in range(0, len(todo), ANS_BATCH):
            batch = todo[b:b + ANS_BATCH]

            def parse(data, batch=batch):
                by_id = {r.get('answer_id'): r for r in data.get('results', [])}
                rows = []
                for i, it in enumerate(batch):
                    r = by_id.get(f'A{i + 1}')
                    s = None if r is None else r.get('score')
                    if s is not None and float(s) in (0.0, 0.5, 1.0):
                        rows.append({'key': it['key'], 'score': float(s), 'reason': r.get('reason', '')})
                if not rows:
                    raise ValueError('沒有分數')
                return rows
            jobs.append((out, mr.answer_batch([(i + 1, it['question'], it['answer']) for i, it in enumerate(batch)]), parse))

    if only in (None, 'rec'):
        out = os.path.join(run, 'rec_agy_out.jsonl')
        done = {r['key'] for r in jl(out)}
        for it in jl(os.path.join(run, 'rec_items.jsonl')):
            if it['key'] in done:
                continue

            def parse(data, it=it):
                claims = [c for c in data.get('claims') or [] if isinstance(c, dict)]
                if not claims:
                    raise ValueError('沒有陳述')
                return [{'key': it['key'], 'score': round(sum(1 for c in claims if c.get('attributed') is True) / len(claims), 4),
                         'claims': claims}]
            jobs.append((out, it['prompt'] + '\n不要使用任何工具、不要讀寫檔案。', parse))

    return jobs


def run_jobs(jobs, args, lock, workdir):
    def work(job):
        out, prompt, parse = job
        err = None
        for _ in range(3):
            try:
                rows = parse(call_agy(prompt, args.model, workdir))
                with lock, open(out, 'a', encoding='utf-8', newline='\n') as f:
                    for row in rows:
                        f.write(json.dumps(row, ensure_ascii=False) + '\n')
                return len(rows)
            except Exception as e:  # noqa: BLE001  逾時、JSON 壞掉、缺項都重試
                err = e
        print('失敗', os.path.basename(out), str(err)[:200])
        return 0

    n = 0
    with concurrent.futures.ThreadPoolExecutor(args.workers) as pool:
        for i, k in enumerate(pool.map(work, jobs), 1):
            n += k
            if i % 20 == 0:
                print(f'  {i}/{len(jobs)} 次請求，{n} 筆', flush=True)
    print(f'完成 {n} 筆', flush=True)


if __name__ == '__main__':
    main()
