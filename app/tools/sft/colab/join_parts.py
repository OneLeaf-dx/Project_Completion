# 在 Colab 上：把分段上傳的模型檔 /content/<名稱>.part* 接回 /content/work/<名稱>.gguf，核對 sha256；eval_prompts.jsonl 搬進 /content/work
# 環境變數 JOIN_MODELS：「名稱=sha256;名稱=sha256」
import glob
import hashlib
import os
import shutil

os.makedirs('/content/work', exist_ok=True)
if os.path.exists('/content/eval_prompts.jsonl'):
    shutil.move('/content/eval_prompts.jsonl', '/content/work/eval_prompts.jsonl')
for item in os.environ['JOIN_MODELS'].split(';'):
    name, sha = item.split('=', 1)
    path = f'/content/work/{name}.gguf'
    parts = sorted(glob.glob(f'/content/{name}.part*'))
    with open(path, 'wb') as out:
        for p in parts:
            with open(p, 'rb') as f:
                shutil.copyfileobj(f, out)
            os.remove(p)
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    print(name, len(parts), '段', os.path.getsize(path), h.hexdigest())
    assert h.hexdigest() == sha, f'{name} sha256 不符'
print('STEP_OK join')
