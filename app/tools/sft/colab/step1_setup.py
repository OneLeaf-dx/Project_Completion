# 在 Colab 上：檢查 GPU、補裝 peft，背景編譯 llama.cpp（CPU 版 llama-quantize／llama-server，訓練時同時進行）
import os
import subprocess
import sys
import time

import torch

print('GPU', torch.cuda.get_device_name(0), 'torch', torch.__version__, 'python', sys.version.split()[0])
os.makedirs('/content/work', exist_ok=True)
# Colab 內建 torchao 0.10，peft 0.21 看到舊版 torchao 會在建立 LoRA 時報錯；訓練用不到，先移除
subprocess.run([sys.executable, '-m', 'pip', 'uninstall', '-y', '-q', 'torchao'], check=False)
try:
    import peft  # noqa: F401
except ImportError:
    subprocess.run([sys.executable, '-m', 'pip', 'install', '-q', 'peft'], check=True)
import peft
import transformers
print('transformers', transformers.__version__, 'peft', peft.__version__)

if not os.path.exists('/content/llama.cpp'):
    subprocess.run(['git', 'clone', '-q', '--depth', '1', 'https://github.com/ggml-org/llama.cpp', '/content/llama.cpp'],
                   check=True)
subprocess.run([sys.executable, '-m', 'pip', 'install', '-q', '/content/llama.cpp/gguf-py', 'sentencepiece'], check=True)
LLAMA_BUILD_LOG = open('/content/work/llama_build.log', 'w')
LLAMA_BUILD = subprocess.Popen(
    'cmake -S /content/llama.cpp -B /content/llama.cpp/build -DLLAMA_CURL=OFF -DLLAMA_BUILD_TESTS=OFF '
    '-DGGML_NATIVE=ON > /dev/null && '
    f'cmake --build /content/llama.cpp/build -j {os.cpu_count()} --target llama-quantize llama-server',
    shell=True, stdout=LLAMA_BUILD_LOG, stderr=subprocess.STDOUT)
BUILD_START = time.time()
print('llama.cpp 背景編譯中，CPU', os.cpu_count())
print('STEP_OK setup')
