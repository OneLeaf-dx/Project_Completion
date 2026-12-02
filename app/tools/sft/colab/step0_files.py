# 在 Colab 上：把上傳到 /content 的檔案搬進 /content/work；對照模型分段上傳，在這裡接回來並印出 sha256
# 環境變數：BASE_SHA256（選用，給了就核對）
import glob
import hashlib
import os
import shutil

os.makedirs('/content/work', exist_ok=True)
for f in ['train.jsonl', 'eval_prompts.jsonl']:
    if os.path.exists('/content/' + f):
        shutil.move('/content/' + f, '/content/work/' + f)
    print(f, os.path.getsize('/content/work/' + f))
parts = sorted(glob.glob('/content/base.part*'))
base = '/content/work/base.gguf'
if parts:
    with open(base, 'wb') as out:
        for p in parts:
            with open(p, 'rb') as f:
                shutil.copyfileobj(f, out)
            os.remove(p)
h = hashlib.sha256()
with open(base, 'rb') as f:
    for chunk in iter(lambda: f.read(1 << 20), b''):
        h.update(chunk)
print('對照模型', len(parts), '段', os.path.getsize(base), h.hexdigest())
expected = os.environ.get('BASE_SHA256')
assert not expected or h.hexdigest() == expected, '對照模型 sha256 不符'
print('STEP_OK files')
