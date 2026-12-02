# 在 Colab 上：NLI 裁判式忠實度（Faithfulness），prompt 與判定規則原封沿用 citrus-ragas-eval 的
# scripts/ragas_evaluator.py eval_faithfulness（Yuan-Chin Tu，論文 RAGAs 評測所用）；裁判 Qwen2.5-7B-Instruct、溫度 0（greedy）
# 輸入 /content/work/judge_items.jsonl：{key, answer, contexts[]}；輸出 /content/work/judge_out.jsonl：{key, score, claims, analysis, raw}
# 環境變數：JUDGE_MODEL（預設 Qwen/Qwen2.5-7B-Instruct）、JUDGE_BATCH（預設 16）
import json
import os
import re
import time

import torch
from transformers import AutoModelForCausalLM, AutoTokenizer

MODEL = os.environ.get('JUDGE_MODEL', 'Qwen/Qwen2.5-7B-Instruct')
BATCH = int(os.environ.get('JUDGE_BATCH', '16'))
SYSTEM = 'You are an objective agricultural AI evaluation judge. Always output strictly valid JSON.'


def prompt_of(answer, contexts):
    ctx_text = '\n'.join(contexts)
    return f"""你是一位嚴謹的計算語言學與農業自然語言推論（NLI）評審專家。
請評估【學生回答】中的各項事實陳述，是否能由【參考資料】所支持或語意推導（Faithfulness）。

【參考資料】：
{ctx_text}

【學生回答】：
{answer}

【學術 NLI 評判標準】：
1. 請先將【學生回答】拆解為獨立客觀的原子事實陳述（Atomic Claims），忽略無實質事實的客套發語詞或結尾問候。
2. 語意蘊含判定 (supported = true)：
   - 若該陳述之事實直接記載於切片，或為切片內容的「同義詞替換」、「口語化換句話說」、「常理摘要總結」（病蟲名稱、病原類別、藥劑名稱與稀釋倍數完全吻合事實），判定為 true。
3. 矛盾或幻覺判定 (supported = false)：
   - 矛盾 (Contradiction)：陳述與切片事實直接衝突（如將細菌說成真菌、顛倒禁忌安全採收期）。
   - 幻覺 (Hallucination)：引入了切片完全未提及之特定病名、偽造拉丁學名、捏造化學成分或移花接木。
4. 每條陳述必須先輸出 analysis 分析理由（具體引用切片對應文句或指出缺乏依據），再給出 supported 的布林值。

請以嚴格的 JSON 格式輸出：
{{
  "claims": [
    {{"statement": "陳述句內容", "analysis": "分析依據", "supported": true}}
  ],
  "faithfulness_score": 0.0 到 1.0,
  "analysis": "總體簡評"
}}
"""


def clean_json(text):  # 同 ragas_evaluator._clean_json
    text = (text or '').strip()
    m = re.search(r'```(?:json)?\s*([\s\S]*?)\s*```', text, re.IGNORECASE)
    if m:
        return m.group(1).strip()
    m = re.search(r'(\{[\s\S]*\})', text)
    return m.group(1).strip() if m else text


def score_of(raw):  # 同 eval_faithfulness：supported 條數／全部條數；抽不出陳述或 JSON 壞掉給 0
    try:
        data = json.loads(clean_json(raw))
    except json.JSONDecodeError:
        return 0.0, [], 'JSON解析失敗'
    claims = data.get('claims', []) or []
    score = round(sum(1 for c in claims if c.get('supported') is True) / len(claims), 4) if claims else 0.0
    return score, claims, data.get('analysis', '')


items = [json.loads(l) for l in open('/content/work/judge_items.jsonl', encoding='utf-8')]
t0 = time.time()
tok = AutoTokenizer.from_pretrained(MODEL, padding_side='left')
model = AutoModelForCausalLM.from_pretrained(MODEL, dtype=torch.bfloat16).cuda().eval()
texts = [tok.apply_chat_template([{'role': 'system', 'content': SYSTEM},
                                  {'role': 'user', 'content': prompt_of(it['answer'], it['contexts'])}],
                                 tokenize=False, add_generation_prompt=True) for it in items]
order = sorted(range(len(items)), key=lambda i: len(texts[i]))  # 長度相近的放同一批，少補白
out = open('/content/work/judge_out.jsonl', 'w', encoding='utf-8')
for b in range(0, len(order), BATCH):
    idx = order[b:b + BATCH]
    enc = tok([texts[i] for i in idx], return_tensors='pt', padding=True).to('cuda')
    with torch.no_grad():
        gen = model.generate(**enc, max_new_tokens=1024, do_sample=False, pad_token_id=tok.pad_token_id)
    for j, i in enumerate(idx):
        raw = tok.decode(gen[j][enc['input_ids'].shape[1]:], skip_special_tokens=True)
        score, claims, analysis = score_of(raw)
        out.write(json.dumps({'key': items[i]['key'], 'score': score, 'claims': claims, 'analysis': analysis, 'raw': raw},
                             ensure_ascii=False) + '\n')
    out.flush()
    print(f'{min(b + BATCH, len(order))}/{len(order)}（{time.time() - t0:.0f}s）')
out.close()
print('STEP_OK judge')
