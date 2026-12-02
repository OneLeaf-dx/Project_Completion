# 在 Colab（CPU 就夠）上：逐 token 看模型在哪一步、以多少機率選了錯的字
# 輸入：/content/work/probe_cases.json（probe_cases.py build 產生）、/content/<名稱>.part*（probe.sh 分段上傳）
# 環境變數 PROBE_MODELS：「名稱=sha256;名稱=sha256」；輸出 /content/work/probe_out.json：[{model, case, content, steps:[{token, top:[[token, 機率]]}]}]
# 機率是取樣前的 softmax（post_sampling_probs=false），不含重複懲罰與溫度
import glob
import hashlib
import json
import math
import os
import subprocess
import time

import requests

os.makedirs('/content/work', exist_ok=True)
t0 = time.time()
SERVER = '/content/llama.cpp/build/bin/llama-server'
if not os.path.exists(SERVER):
    if not os.path.exists('/content/llama.cpp'):
        subprocess.run(['git', 'clone', '-q', '--depth', '1', 'https://github.com/ggml-org/llama.cpp', '/content/llama.cpp'],
                       check=True)
    subprocess.run('cmake -S /content/llama.cpp -B /content/llama.cpp/build -DLLAMA_CURL=OFF -DLLAMA_BUILD_TESTS=OFF '
                   '-DGGML_NATIVE=ON > /dev/null && '
                   f'cmake --build /content/llama.cpp/build -j {os.cpu_count()} --target llama-server > /content/work/build.log 2>&1',
                   shell=True, check=True)
print(f'llama-server 就緒（{time.time() - t0:.0f}s，CPU {os.cpu_count()}）')

MODELS = dict(x.split('=', 1) for x in os.environ['PROBE_MODELS'].split(';'))
for name, sha in MODELS.items():
    path = f'/content/work/{name}.gguf'
    if not os.path.exists(path):
        with open(path, 'wb') as out:
            for part in sorted(glob.glob(f'/content/{name}.part*')):
                out.write(open(part, 'rb').read())
                os.remove(part)
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    assert h.hexdigest() == sha, f'{name} sha256 不符 {h.hexdigest()}'
print('模型檔 sha256 核對完成：', list(MODELS))

CASES = json.load(open('/content/work/probe_cases.json', encoding='utf-8'))
# lib/chat.dart、lib/llm_engine.dart 的取樣設定；各 case 的 params 會蓋過去
BASE = dict(n_predict=400, temperature=0.3, top_k=40, top_p=0.95, min_p=0.05, repeat_penalty=1.05, repeat_last_n=64,
            seed=42, cache_prompt=False, stop=['<|im_end|>', '<|im_start|>', '\n\n\n'], post_sampling_probs=False)
PORT = 8181  # 8080 是 Colab 自己的 Jupyter
URL = f'http://127.0.0.1:{PORT}'


def top_of(entry):
    """相容新舊兩種 completion_probabilities 格式 → [[token, 機率]]"""
    if 'top_logprobs' in entry:
        return [[t['token'], round(math.exp(t['logprob']), 4)] for t in entry['top_logprobs']]
    return [[t.get('tok_str', t.get('token')), round(t['prob'], 4)] for t in entry.get('probs', [])]


results = []
for name in MODELS:
    log = open(f'/content/work/server_{name}.log', 'w')
    server = subprocess.Popen([SERVER, '-m', f'/content/work/{name}.gguf', '-c', '2048', '-np', '1',
                               '-t', str(os.cpu_count()), '--port', str(PORT)], stdout=log, stderr=subprocess.STDOUT)
    try:
        for _ in range(300):
            try:
                if requests.get(f'{URL}/health', timeout=2).status_code == 200:
                    break
            except requests.RequestException:
                pass
            time.sleep(1)
        for c in CASES:
            body = {**BASE, **c.get('params', {}), 'prompt': c['prompt'], 'n_probs': c.get('n_probs', 5)}
            r = requests.post(f'{URL}/completion', json=body, timeout=900).json()
            steps = [{'token': e.get('token', ''), 'top': top_of(e)} for e in r.get('completion_probabilities', [])]
            results.append({'model': name, 'case': c['name'], 'content': r.get('content', ''), 'steps': steps})
            print(f'[{name}] {c["name"]}：{r.get("content", "")[:50]!r}')
    finally:
        server.terminate()
        server.wait()
json.dump(results, open('/content/work/probe_out.json', 'w', encoding='utf-8'), ensure_ascii=False)
print(f'共 {len(results)} 筆（{time.time() - t0:.0f}s）')
print('STEP_OK probe')
