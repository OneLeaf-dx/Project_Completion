# 在 Colab 上：要下載的 GGUF 切成 40 MB 分段給 colab download（整個檔案太大會失敗），每個檔案印一行分段清單
# 環境變數 DL_FILES：「檔名;檔名」（/content/work 底下）
import os
import shutil

os.makedirs('/content/work/dl', exist_ok=True)
for name in os.environ.get('DL_FILES', 'citrus-slm-v6-q4_k_m.gguf').split(';'):
    d = f'/content/work/dl/{name}'
    shutil.rmtree(d, ignore_errors=True)
    os.makedirs(d)
    with open(f'/content/work/{name}', 'rb') as f:
        i = 0
        while chunk := f.read(40 * 1024 * 1024):
            with open(f'{d}/part{i:02d}', 'wb') as out:
                out.write(chunk)
            i += 1
    print('PARTS', name, ' '.join(sorted(os.listdir(d))))
print('STEP_OK split')
