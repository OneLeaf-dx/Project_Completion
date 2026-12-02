# 在 Colab 上：底模型＋LoRA，只對回答算 loss；prompt 和 App 送出的一字不差
# 環境變數：SFT_BASE（Hugging Face 模型，預設 Qwen/Qwen2.5-0.5B-Instruct）、SFT_MERGED（合併後的輸出資料夾）、
#   SFT_TEMPLATE（chatml＝App 的 Qwen ChatML，預設；hf＝底模型自己的對話格式，例如 Gemma，system／user 內容不變）、
#   SFT_MICRO（每次前向的題數，預設＝BATCH；詞表大的模型 logits 很占記憶體，拆小再累積梯度，loss 仍是整批回答 token 的平均）
import gc
import os
import json
import math
import random
import re
import time

import torch
from peft import LoraConfig, get_peft_model
from transformers import AutoModelForCausalLM, AutoTokenizer, get_cosine_schedule_with_warmup

BASE = os.environ.get('SFT_BASE', 'Qwen/Qwen2.5-0.5B-Instruct')
MERGED = os.environ.get('SFT_MERGED', '/content/work/merged')
TEMPLATE = os.environ.get('SFT_TEMPLATE', 'chatml')
print('底模型', BASE, '→', MERGED, '格式', TEMPLATE)
EPOCHS, BATCH, LR, SEED = 3, 8, 2e-4, 42
MICRO = int(os.environ.get('SFT_MICRO', BATCH))
random.seed(SEED)
torch.manual_seed(SEED)
t0 = time.time()

tok = AutoTokenizer.from_pretrained(BASE)
rows = [json.loads(l) for l in open('/content/work/train.jsonl', encoding='utf-8')]
if TEMPLATE == 'hf':
    # 回答後面接底模型的回合結束 token（Gemma 3 <end_of_turn>、Gemma 4 <turn|>），從對話格式本身找出來
    _msgs = [{'role': 'system', 'content': 's'}, {'role': 'user', 'content': 'u'}]
    _full = tok.apply_chat_template(_msgs + [{'role': 'assistant', 'content': 'ＸＹＺ'}], tokenize=False)
    END_TEXT = _full.split('ＸＹＺ', 1)[1].strip()
else:
    END_TEXT = '<|im_end|>'
IM_END = tok.convert_tokens_to_ids(END_TEXT)
print('回答結束 token', END_TEXT, IM_END)


def encode(r):
    if TEMPLATE == 'hf':
        # 底模型自己的格式（開頭的 <bos> 也在字串裡）；system 與 user 的內容和 App 送出的相同
        prompt = tok.apply_chat_template([{'role': 'system', 'content': r['system']}, {'role': 'user', 'content': r['user']}],
                                         tokenize=False, add_generation_prompt=True)
    else:
        # 和 App 的 ChatPrompt.build（沒有先前問答）相同；回答後面接 <|im_end|>，App 遇到它就停
        prompt = (f"<|im_start|>system\n{r['system']}<|im_end|>\n"
                  f"<|im_start|>user\n{r['user']}<|im_end|>\n<|im_start|>assistant\n")
    p = tok(prompt, add_special_tokens=False)['input_ids']
    a = tok(r['answer'], add_special_tokens=False)['input_ids'] + [IM_END]
    return p + a, [-100] * len(p) + a


data = [encode(r) for r in rows]
lens = sorted(len(x) for x, _ in data)
print(f'{len(data)} 題，token 長度 中位數 {lens[len(lens) // 2]}、最長 {lens[-1]}')
print('第一題 prompt 開頭', repr(tok.decode(data[0][0][:6])), '結尾', repr(tok.decode(data[0][0][-3:])))

model = AutoModelForCausalLM.from_pretrained(BASE, dtype=torch.float32).cuda()
print('模型類別', type(model).__name__)
model.gradient_checkpointing_enable()
model.enable_input_require_grads()
TARGETS = ['q_proj', 'k_proj', 'v_proj', 'o_proj', 'gate_proj', 'up_proj', 'down_proj']
if any(re.search(r'vision|audio', n) for n, _ in model.named_modules()):
    # 多模態模型（Gemma 4）：只套語言模型，視覺與音訊編碼器同名的層不動（App 只用文字）
    TARGETS = r'^(?!.*(vision|audio)).*\.(' + '|'.join(TARGETS) + ')$'
model = get_peft_model(model, LoraConfig(
    r=16, lora_alpha=32, lora_dropout=0.05, task_type='CAUSAL_LM', target_modules=TARGETS))
model.print_trainable_parameters()

steps_per_epoch = math.ceil(len(data) / BATCH)
total = steps_per_epoch * EPOCHS
opt = torch.optim.AdamW([p for p in model.parameters() if p.requires_grad], lr=LR, weight_decay=0.0)
sched = get_cosine_schedule_with_warmup(opt, max(1, total // 20), total)
pad = tok.pad_token_id if tok.pad_token_id is not None else IM_END

step = 0
model.train()
for epoch in range(EPOCHS):
    order = list(range(len(data)))
    random.shuffle(order)
    losses = []
    for b in range(0, len(order), BATCH):
        batch = [data[i] for i in order[b:b + BATCH]]
        if MICRO >= BATCH:
            n = max(len(x) for x, _ in batch)
            ids = torch.tensor([x + [pad] * (n - len(x)) for x, _ in batch]).cuda()
            labels = torch.tensor([y + [-100] * (n - len(y)) for _, y in batch]).cuda()
            mask = torch.tensor([[1] * len(x) + [0] * (n - len(x)) for x, _ in batch]).cuda()
            with torch.autocast('cuda', dtype=torch.bfloat16):
                loss = model(input_ids=ids, attention_mask=mask, labels=labels).loss
            loss.backward()
        else:
            # 和上面同一個 loss（整批回答 token 的平均交叉熵），分成幾次前向；第一個 token 一定是 prompt，位移後不少算
            n_items = sum(sum(1 for t in y if t != -100) for _, y in batch)
            loss = 0.0
            for mb in range(0, len(batch), MICRO):
                part = batch[mb:mb + MICRO]
                n = max(len(x) for x, _ in part)
                ids = torch.tensor([x + [pad] * (n - len(x)) for x, _ in part]).cuda()
                labels = torch.tensor([y + [-100] * (n - len(y)) for _, y in part]).cuda()
                mask = torch.tensor([[1] * len(x) + [0] * (n - len(x)) for x, _ in part]).cuda()
                with torch.autocast('cuda', dtype=torch.bfloat16):
                    logits = model(input_ids=ids, attention_mask=mask).logits
                part_loss = torch.nn.functional.cross_entropy(
                    logits[:, :-1].float().reshape(-1, logits.size(-1)), labels[:, 1:].reshape(-1),
                    ignore_index=-100, reduction='sum') / n_items
                part_loss.backward()
                loss += part_loss.detach()
                del logits, part_loss
        if step == 0:
            print(f'第一步 GPU 記憶體峰值 {torch.cuda.max_memory_allocated() / 2**30:.1f} GB')
        torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
        opt.step()
        sched.step()
        opt.zero_grad()
        losses.append(loss.item())
        step += 1
    print(f'epoch {epoch + 1}/{EPOCHS}  loss {sum(losses) / len(losses):.4f}  ({time.time() - t0:.0f}s)')

model = model.merge_and_unload()
model = model.to(torch.bfloat16)
model.save_pretrained(MERGED, safe_serialization=True)
tok.save_pretrained(MERGED)
if TEMPLATE == 'hf':
    # transformers 5 存 tokenizer 不會留 sentencepiece 的 tokenizer.model；llama.cpp 轉 Gemma 3 沒有它會改走 tokenizer.json，
    # 遇到 id 262144 的 <image_soft_token> 就中止。tokenizer 沒訓練，換回底模型原始檔案。
    # 快照資料夾裡也有已下載的 model.safetensors，只能挑 tokenizer 相關的檔名複製，不然會蓋掉訓練好的權重
    import fnmatch
    import shutil
    from huggingface_hub import snapshot_download
    pats = ['tokenizer*', 'special_tokens_map.json', 'added_tokens.json', 'chat_template.jinja']
    src = snapshot_download(BASE, allow_patterns=pats)
    for f in sorted(os.listdir(src)):
        if any(fnmatch.fnmatch(f, p) for p in pats):
            shutil.copy(os.path.join(src, f), os.path.join(MERGED, f))
    print('換回原始 tokenizer 檔案', sorted(os.listdir(MERGED)))
print(f'訓練＋合併 {time.time() - t0:.0f}s')
del model, opt, sched
gc.collect()
torch.cuda.empty_cache()
print('STEP_OK train')
