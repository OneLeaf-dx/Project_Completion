<a id="english"></a>

**English** | [中文](#zh-tw)

# Language model (index)

The language model's training data, fine-tuning and evaluation scripts live inside the app at [`app/tools/sft/`](../app/tools/sft/), because the training data is taken directly from the prompts the app actually sends (`dump_prompts_test.dart`), so the two must be maintained together. This folder is only an index.

| Item | Content |
| --- | --- |
| Base model | Qwen2.5-0.5B-Instruct |
| Fine-tuning | LoRA r 16, alpha 32, dropout 0.05 on 7 projection layers; learning rate 2e-4, batch 8, 3 epochs, seed 42; 386 training examples |
| Training environment | Google Colab ([`app/tools/sft/colab/`](../app/tools/sft/colab/)) |
| Quantization and runtime | Converted to GGUF Q8_0 (531 MB); the app generates with llama.cpp on 4 CPU threads of the phone |
| Generation settings | context 2048, up to 400 tokens, temperature 0.3, repeat penalty 1.05 (last 64 tokens), top-k 40, top-p 0.95, min-p 0.05 |
| Model files | See [`MODELS.md`](../MODELS.md) |
| Evaluation | 88 questions, three LLM judges; methods and results in section 9 of the final report and [`rag/knowledge-base-eval/`](../rag/knowledge-base-eval/) |

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# 語言模型（索引）

語言模型的訓練資料、微調、評測腳本放在 App 內的 [`app/tools/sft/`](../app/tools/sft/)，因為訓練資料直接取自 App 實際送出的 prompt（`dump_prompts_test.dart`），兩者需同步維護。本資料夾只作索引。

| 項目 | 內容 |
| --- | --- |
| 底模型 | Qwen2.5-0.5B-Instruct |
| 微調 | LoRA r 16、alpha 32、dropout 0.05，套用 7 個投影層；學習率 2e-4、batch 8、3 epochs、seed 42；386 筆訓練資料 |
| 訓練環境 | Google Colab（[`app/tools/sft/colab/`](../app/tools/sft/colab/)） |
| 量化與執行 | 轉 GGUF Q8_0（531 MB），App 以 llama.cpp 在手機 CPU 4 執行緒生成 |
| 生成設定 | context 2048、最多 400 token、temperature 0.3、repeat penalty 1.05（最近 64 token）、top-k 40、top-p 0.95、min-p 0.05 |
| 模型檔 | 見 [`MODELS.md`](../MODELS.md) |
| 評測 | 88 題問答、三位 LLM 裁判；方法與結果見成果報告書第 9 節與 [`rag/knowledge-base-eval/`](../rag/knowledge-base-eval/) |
