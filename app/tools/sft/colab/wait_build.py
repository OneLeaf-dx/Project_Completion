# 在 Colab 上：等 step1_setup.py 在同一個 kernel 背景開始的 llama.cpp 編譯結束（只評測、不轉檔時用；step3 自己會等）
import time

code = LLAMA_BUILD.wait()  # noqa: F821
print(f'llama.cpp 編譯結束，代碼 {code}，{time.time() - BUILD_START:.0f}s')  # noqa: F821
assert code == 0, open('/content/work/llama_build.log').read()[-3000:]
print('STEP_OK build')
