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
