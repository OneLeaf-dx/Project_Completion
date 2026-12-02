# 在 Colab 上：對照組與候選模型用 llama-server 回答 eval_prompts.jsonl，取樣參數與 App 相同
# 環境變數：EVAL_MODELS（見下）、EVAL_SET（固定／新問法，預設全部）、EVAL_SEEDS（逗號分隔，預設 42；
# 多個種子時標籤寫成「模型#s種子」，score_eval、plot_runs 會把每個種子當成一個模型）
import concurrent.futures
import json
import os
import subprocess
import time

import requests

PROMPTS = [json.loads(l) for l in open('/content/work/eval_prompts.jsonl', encoding='utf-8')]
if os.environ.get('EVAL_SET'):
    PROMPTS = [p for p in PROMPTS if p['set'] == os.environ['EVAL_SET']]
SEEDS = [int(x) for x in os.environ.get('EVAL_SEEDS', '42').split(',')]
# 環境變數 EVAL_MODELS：「標籤=路徑;標籤=路徑」，第一個是對照組（預設 v5 對 v6）
MODELS = dict(x.split('=', 1) for x in os.environ.get(
    'EVAL_MODELS', 'v5=/content/work/base.gguf;v6=/content/work/citrus-slm-v6-q4_k_m.gguf').split(';'))
print('評測', list(MODELS), len(PROMPTS), '題，種子', SEEDS)
SLOTS = 4
PORT = 8181  # 8080 是 Colab 自己的 Jupyter
URL = f'http://127.0.0.1:{PORT}'
# lib/chat.dart LlmParams 與 lib/llm_engine.dart 的預設值
PARAMS = dict(n_predict=400, temperature=0.3, top_k=40, top_p=0.95, min_p=0.05, repeat_penalty=1.05,
              repeat_last_n=64, stop=['<|im_end|>', '<|im_start|>', '\n\n\n'], seed=42, cache_prompt=False)
# 環境變數 EVAL_TEMPLATES：「標籤=tokenizer 資料夾;…」，這些模型用底模型自己的對話格式（和 step2 SFT_TEMPLATE=hf 相同），
# 其餘用 App 的 Qwen ChatML。開頭的 <bos> 拿掉，由 llama-server 依 GGUF 設定自己加（訓練時也只有一個）
TEMPLATES = {}
for x in filter(None, os.environ.get('EVAL_TEMPLATES', '').split(';')):
    label, path = x.split('=', 1)
    from transformers import AutoTokenizer
    TEMPLATES[label] = AutoTokenizer.from_pretrained(path)


def build_prompt(p, name):
    tok = TEMPLATES.get(name)
    if tok is None:
        return (f"<|im_start|>system\n{p['system']}<|im_end|>\n"
                f"<|im_start|>user\n{p['user']}<|im_end|>\n<|im_start|>assistant\n")
    prompt = tok.apply_chat_template([{'role': 'system', 'content': p['system']}, {'role': 'user', 'content': p['user']}],
                                     tokenize=False, add_generation_prompt=True)
    return prompt[len(tok.bos_token):] if tok.bos_token and prompt.startswith(tok.bos_token) else prompt


def ask(p, seed, name):
    prompt = build_prompt(p, name)
    resp = requests.post(f'{URL}/completion', json={'prompt': prompt, **PARAMS, 'seed': seed}, timeout=600)
    if resp.status_code != 200:
        raise RuntimeError(f'{p["id"]} HTTP {resp.status_code}: {resp.text[:300]}')
    r = resp.json()
    return {'id': p['id'], 'answer': r['content'].strip(), 'tokens': r.get('tokens_predicted'),
            'truncated': r.get('stop_type') == 'limit' or r.get('truncated', False)}


out = open('/content/work/eval_out.jsonl', 'w', encoding='utf-8')
for name, path in MODELS.items():
    t0 = time.time()
    server_log = open(f'/content/work/server_{name}.log', 'w')
    server = subprocess.Popen(['/content/llama.cpp/build/bin/llama-server', '-m', path, '-c', str(2048 * SLOTS),
                               '-np', str(SLOTS), '-t', str(os.cpu_count()), '--port', str(PORT)],
                              stdout=server_log, stderr=subprocess.STDOUT)
    try:
        for _ in range(120):
            try:
                if requests.get(f'{URL}/health', timeout=2).status_code == 200:
                    break
            except requests.ConnectionError:
                pass
            if server.poll() is not None:
                break
            time.sleep(1)
        else:
            server.poll()
        if server.returncode is not None or requests.get(f'{URL}/health', timeout=2).status_code != 200:
            print(open(f'/content/work/server_{name}.log').read()[-3000:])
            raise SystemExit(f'{name} llama-server 沒有啟動')
        try:  # 只是記錄：確認 prompt 開頭只有一個 BOS、格式 token 有被當成特殊 token
            toks = requests.post(f'{URL}/tokenize', json={'content': build_prompt(PROMPTS[0], name), 'add_special': True,
                                                          'with_pieces': True}, timeout=60).json()['tokens']
            print(name, '格式', '底模型' if name in TEMPLATES else 'ChatML', '｜prompt 前 4 個 token',
                  [t.get('piece') if isinstance(t, dict) else t for t in toks[:4]], '｜共', len(toks))
        except Exception as e:  # noqa: BLE001
            print(name, 'tokenize 檢查失敗', repr(e)[:200])
        with concurrent.futures.ThreadPoolExecutor(SLOTS) as pool:
            for seed in SEEDS:
                label = name if len(SEEDS) == 1 else f'{name}#s{seed}'
                for res in pool.map(lambda p: ask(p, seed, name), PROMPTS):
                    out.write(json.dumps({'model': label, 'seed': seed, **res}, ensure_ascii=False) + '\n')
                out.flush()
    finally:
        server.terminate()
        server.wait()
    print(f'{name}：{len(PROMPTS) * len(SEEDS)} 題 {time.time() - t0:.0f}s')
out.close()
print('STEP_OK eval')
