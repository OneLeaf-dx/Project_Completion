# 在 Colab 上：階段性評測（App 0.8.10）的 7B 裁判與端到端向量指標。接在 judge_faithfulness.py 之後執行，沿用同一個 kernel 已載入的模型。
# 輸入 /content/work/：rel_items.jsonl、ans_items.jsonl、rec_items.jsonl（prompt 已由 metric_rubrics.py 產生）、e2e_pairs.jsonl
# 輸出 /content/work/：rel_7b_out.jsonl、ans_7b_out.jsonl、rec_7b_out.jsonl、e2e_model_out.jsonl
# 裁判 Qwen2.5-7B-Instruct、溫度 0（greedy）；BERTScore 用 bert-base-chinese（bert_score 對中文的預設，含基準線重新縮放），
# 語意相似度用 BAAI/bge-large-zh-v1.5 的正規化向量取餘弦
import json
import os
import re
import subprocess
import sys
import time

import torch

W = '/content/work'
MODEL = os.environ.get('JUDGE_MODEL', 'Qwen/Qwen2.5-7B-Instruct')
SYSTEM = 'You are an objective agricultural AI evaluation judge. Always output strictly valid JSON.'
t0 = time.time()


def jl(name):  # 沒有上傳的指標（metrics.sh 略過沒有題目的）視為空
    path = f'{W}/{name}'
    return [json.loads(l) for l in open(path, encoding='utf-8') if l.strip()] if os.path.exists(path) else []


def parse(raw):
    text = (raw or '').strip()
    m = re.search(r'```(?:json)?\s*([\s\S]*?)\s*```', text, re.IGNORECASE)
    text = m.group(1) if m else text
    m = re.search(r'(\{[\s\S]*\})', text)
    try:
        return json.loads(m.group(1) if m else text)
    except json.JSONDecodeError:
        return None


if 'model' not in globals():  # judge_faithfulness.py 已載入就沿用
    from transformers import AutoModelForCausalLM, AutoTokenizer
    tok = AutoTokenizer.from_pretrained(MODEL, padding_side='left')
    model = AutoModelForCausalLM.from_pretrained(MODEL, dtype=torch.bfloat16).cuda().eval()


def run(items, out_name, batch, max_new, convert):
    texts = [tok.apply_chat_template([{'role': 'system', 'content': SYSTEM}, {'role': 'user', 'content': it['prompt']}],
                                     tokenize=False, add_generation_prompt=True) for it in items]
    order = sorted(range(len(items)), key=lambda i: len(texts[i]))
    with open(f'{W}/{out_name}', 'w', encoding='utf-8') as out:
        for b in range(0, len(order), batch):
            idx = order[b:b + batch]
            enc = tok([texts[i] for i in idx], return_tensors='pt', padding=True).to('cuda')
            with torch.no_grad():
                gen = model.generate(**enc, max_new_tokens=max_new, do_sample=False, pad_token_id=tok.pad_token_id)
            for j, i in enumerate(idx):
                raw = tok.decode(gen[j][enc['input_ids'].shape[1]:], skip_special_tokens=True)
                row = {'key': items[i]['key'], 'raw': raw}
                row.update(convert(parse(raw), raw))
                out.write(json.dumps(row, ensure_ascii=False) + '\n')
            if (b // batch) % 10 == 0:
                print(f'{out_name} {min(b + batch, len(order))}/{len(order)}（{time.time() - t0:.0f}s）', flush=True)


def grade_of(data, raw):
    g = data.get('grade') if isinstance(data, dict) else None
    if g is None:
        m = re.search(r'"grade"\s*:\s*([012])', raw)
        g = int(m.group(1)) if m else None
    return {'grade': g if g in (0, 1, 2) else None, 'reason': (data or {}).get('reason', '') if isinstance(data, dict) else ''}


def score_of(data, raw):
    s = data.get('score') if isinstance(data, dict) else None
    if s is None:
        m = re.search(r'"score"\s*:\s*(0\.5|1|0)', raw)
        s = float(m.group(1)) if m else None
    s = float(s) if s is not None else None
    return {'score': s if s in (0.0, 0.5, 1.0) else None, 'reason': (data or {}).get('reason', '') if isinstance(data, dict) else ''}


def recall_of(data, raw):
    claims = (data or {}).get('claims') or [] if isinstance(data, dict) else []
    ok = [c for c in claims if isinstance(c, dict)]
    return {'score': round(sum(1 for c in ok if c.get('attributed') is True) / len(ok), 4) if ok else None, 'claims': ok}


run(jl('rel_items.jsonl'), 'rel_7b_out.jsonl', 48, 96, grade_of)
run(jl('ans_items.jsonl'), 'ans_7b_out.jsonl', 24, 128, score_of)
run(jl('rec_items.jsonl'), 'rec_7b_out.jsonl', 8, 1024, recall_of)
print('STEP_OK judge7b', flush=True)

# ---- 端到端向量指標 ----
del model
torch.cuda.empty_cache()
subprocess.run([sys.executable, '-m', 'pip', 'install', '-q', 'bert_score', 'sentence-transformers'], check=True)
from bert_score import BERTScorer  # noqa: E402
from sentence_transformers import SentenceTransformer  # noqa: E402

pairs = jl('e2e_pairs.jsonl')
if not pairs:
    print('STEP_OK e2e（沒有題目）', flush=True)
    raise SystemExit
cands = [p['candidate'] for p in pairs]
refs = [p['reference'] for p in pairs]
scorer = BERTScorer(lang='zh', rescale_with_baseline=True)  # bert-base-chinese 第 8 層
P, R, F = scorer.score(cands, refs, batch_size=64)
scorer_raw = BERTScorer(lang='zh', rescale_with_baseline=False)
_, _, F_raw = scorer_raw.score(cands, refs, batch_size=64)
emb = SentenceTransformer('BAAI/bge-large-zh-v1.5', device='cuda')
ec = emb.encode(cands, normalize_embeddings=True, batch_size=64, convert_to_tensor=True)
er = emb.encode(refs, normalize_embeddings=True, batch_size=64, convert_to_tensor=True)
cos = (ec * er).sum(dim=1)
with open(f'{W}/e2e_model_out.jsonl', 'w', encoding='utf-8') as out:
    for i, p in enumerate(pairs):
        out.write(json.dumps({'key': p['key'], 'bertscore_p': round(P[i].item(), 4), 'bertscore_r': round(R[i].item(), 4),
                              'bertscore_f1': round(F[i].item(), 4), 'bertscore_f1_raw': round(F_raw[i].item(), 4),
                              'semantic_sim': round(cos[i].item(), 4)}) + '\n')
print(f'STEP_OK e2e（{time.time() - t0:.0f}s）', flush=True)
