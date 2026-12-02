# 在 Colab 上：合併後的模型 → f16 GGUF → 指定的量化格式，印出 sha256 與大小
# 環境變數：SFT_MERGED（合併後的資料夾）、SFT_NAME（例如 v6.1）、SFT_QUANTS（例如 Q4_K_M,Q8_0）
# 輸出 /content/work/citrus-slm-<名稱>-<格式小寫>.gguf
import hashlib
import os
import subprocess
import sys
import time

t0 = time.time()
code = LLAMA_BUILD.wait()  # noqa: F821  step1 在同一個 kernel 開始的背景編譯
print(f'llama.cpp 編譯 exit {code}，共 {time.time() - BUILD_START:.0f}s')  # noqa: F821
if code != 0:
    print(open('/content/work/llama_build.log').read()[-3000:])
    raise SystemExit('llama.cpp 編譯失敗')
MERGED = os.environ.get('SFT_MERGED', '/content/work/merged')
NAME = os.environ.get('SFT_NAME', 'v6')
QUANTS = os.environ.get('SFT_QUANTS', 'Q4_K_M').split(',')
F16 = f'/content/work/citrus-slm-{NAME}-f16.gguf'
r = subprocess.run([sys.executable, '/content/llama.cpp/convert_hf_to_gguf.py', MERGED, '--outtype', 'f16', '--outfile', F16],
                   capture_output=True, text=True)
if r.returncode != 0:
    print(r.stdout[-2000:], r.stderr[-3000:])
    raise SystemExit('轉 GGUF 失敗')
for q in QUANTS:
    out = f'/content/work/citrus-slm-{NAME}-{q.lower()}.gguf'
    r = subprocess.run(['/content/llama.cpp/build/bin/llama-quantize', F16, out, q], capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stdout[-2000:], r.stderr[-2000:])
        raise SystemExit(f'量化 {q} 失敗')
    h = hashlib.sha256()
    with open(out, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    print(f'{os.path.basename(out)} {os.path.getsize(out)} bytes sha256 {h.hexdigest()}')
os.remove(F16)
print(f'轉檔 {time.time() - t0:.0f}s')
print('STEP_OK gguf')
