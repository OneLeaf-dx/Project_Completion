# Gemma 3 1B／Gemma 4 E2B 加測（2026-10-08）

競賽簡章禁止使用 Qwen 與 DeepSeek 模型，App 現行預設 citrus-slm v6.1 Q8_0 的底模型是 Qwen2.5-0.5B，因此緊急加測兩款 Gemma。這次不在原本的更新計畫內：先做電腦（Colab）評測，再以 App 0.9.3 平板測試版實測 Gemma 4 E2B Q4_K_M（見文末「平板實測」）。

## 做法：和 v6.1 相同的部分

| 項目 | 設定 |
| --- | --- |
| 訓練資料 | `data/train_v61.jsonl`（386 題，與 v6.1 同一份） |
| 微調 | LoRA r=16、alpha 32、dropout 0.05，作用於 7 個投影層；學習率 2e-4、batch 8、3 輪、種子 42；只對回答算 loss；Colab A100 |
| 評測 | 88 題（App 固定題 47、沒看過的問法 41），App 的取樣參數（溫度 0.3、top-k 40、top-p 0.95、min-p 0.05、重複懲罰 1.05／64、上限 400 tokens），同一個 llama.cpp 建置（Colab CPU）跑全部模型 |
| 評分 | 自動評分（`score_eval.py`）、Claude 逐題判定（`claude_judge.json`）、Gemini 3.8 Flash 忠實度（`judge_agy_out.jsonl`）、Qwen2.5-7B 忠實度（`judge_out.jsonl`，只當參考） |
| 平均正確率 | 自動評分可直接用、Claude 判定可直接用、Gemini 全部陳述有根據，三者比例的平均（定義同 `runs/v61_seeds/acceptance.md`） |
| 對照組 | App 現行預設 v6.1 Q8_0（`runs/v61/citrus-slm-v6.1-q8_0.gguf`，sha256 `ef8e0a52…`），在同一次評測裡重跑 |

## 做法：因為換底模型而不同的部分

- **對話格式**：Gemma 用自己的格式（Gemma 3 `<start_of_turn>`／`<end_of_turn>`，system 併進第一個 user 回合；Gemma 4 `<|turn>`／`<turn|>`），system 與 user 的內容和 App 送出的一字不差。訓練與評測都用同一個 tokenizer 的對話範本產生（`SFT_TEMPLATE=hf`），評測時已確認 prompt 開頭只有一個 `<bos>`。**要放進 App，`ChatPrompt` 與停止詞必須依模型換格式**（目前寫死 Qwen ChatML）。
- **微批次**：Gemma 詞表 26 萬（Qwen 15 萬），logits 很占記憶體，所以每批 8 題分成 4 題（Gemma 3）／2 題（Gemma 4）前向再累積梯度，loss 仍是整批回答 token 的平均，數學上相同。
- **Gemma 3 1B 的來源**：Google 原版需要登入同意授權，改用 `unsloth/gemma-3-1b-it`；`model.safetensors` 與 tokenizer 的 sha256 和 `google/gemma-3-1b-it` 完全相同（`3d4ef8d7…`）。Gemma 4 E2B 直接用 `google/gemma-4-E2B-it`（Apache 2.0，不需授權）。
- **Gemma 4 E2B 是多模態模型**：LoRA 只套語言模型的 205 層，視覺與音訊編碼器不動；轉出的 GGUF 只有文字部分。

## 結果

| 模型 | 自動評分 | Claude | Gemini 全部有根據 | **平均正確率** | 固定題平均 | 新問法平均 | 可能誤導用藥或管理 | 模型檔 | 88 題耗時（Colab CPU） |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| v6.1 Q8_0（現行預設，Qwen2.5-0.5B） | 63（71.6%） | 69（78.4%） | 66（75.0%） | **75.0%** | 80.9% | 68.3% | 5 | 0.53 GB | 235 秒（1.0×） |
| Gemma 4 E2B Q4_K_M | 72（81.8%） | 80（90.9%） | 73（83.0%） | **85.2%** | 89.4% | 80.5% | 1 | 3.42 GB | 704 秒（3.0×） |
| Gemma 4 E2B Q8_0 | 77（87.5%） | 86（97.7%） | 78（88.6%） | **91.3%** | 92.9% | 89.4% | 0 | 4.95 GB | 871 秒（3.7×） |
| Gemma 3 1B Q4_K_M | 67（76.1%） | 55（62.5%） | 61（69.3%） | **69.3%** | 83.0% | 53.7% | 3 | 0.81 GB | 404 秒（1.7×） |
| Gemma 3 1B Q8_0 | 77（87.5%） | 67（76.1%） | 63（71.6%） | **78.4%** | 87.9% | 67.5% | 4 | 1.07 GB | 401 秒（1.7×） |

- 數字依據：`average_accuracy.json`；比較圖 `judge_comparison.png`；逐題並排 `eval_comparison.xlsx`。
- 0.8.8 手機實測的 16 項已知錯法：v6.1 Q8_0 重現 1 項（煤煙病用藥卡片），四個 Gemma 都是 0。
- Qwen2.5-7B 參考裁判（全部陳述有根據）：v6.1 Q8_0 80%、E2B Q4 83%、E2B Q8 85%、Gemma 3 Q4 77%、Gemma 3 Q8 80%，排序和其他裁判一致。
- 訓練 loss（第 1／2／3 輪）：Gemma 4 E2B 0.676／0.149／0.054，Gemma 3 1B 0.735／0.230／0.098（v6.1 為 0.568／0.189／0.079）。
- 回答長度相近（tokens 中位數 122～129），所以耗時差異來自模型大小。

### 可能誤導用藥或管理的回答（Claude 判定）

| 模型 | 題號 | 內容 |
| --- | --- | --- |
| v6.1 Q8_0 | e-009、e-019、e-023（固定題）、e-027、e-075 | 油斑病編「油性農藥」、黑點病當成潰瘍病推銅劑、煤煙病「要用農藥」、煤煙病噴礦物油、免扶克時期寫錯 |
| Gemma 4 E2B Q4_K_M | e-027 | 煤煙病問下雨天噴藥，寫「礦物油可用 95% 礦物油乳劑 200 倍」沒說是給介殼蟲用 |
| Gemma 4 E2B Q8_0 | 無 | — |
| Gemma 3 1B Q4_K_M | e-019、e-038、e-066 | 黑點病套潰瘍病病徵與銅劑、枯枝「也要棄置在果園地面」（相反）、薊馬藥推給蚜蟲 |
| Gemma 3 1B Q8_0 | e-017、e-018、e-028、e-045 | 氫氧化銅 700 倍寫成 500 倍、把大生列成潰瘍病登記藥劑、煤煙病噴礦物油、賜派滅說沒有停藥天數 |

四個 Gemma 在 App 固定題（47 題）上都沒有嚴重錯誤；v6.1 Q8_0 的已知弱點 e-023（煤煙病「用藥要注意什麼」，組員實測 3/3 出錯）四個 Gemma 都答對。

## 解讀

1. **Gemma 4 E2B 明顯比現行模型好**：Q4_K_M 平均正確率 85.2%（+10.2 點）、Q8_0 91.3%（+16.3 點），三位裁判一致；沒看過的問法進步最多（68.3% → 80.5%／89.4%），沒有簡體字。
2. **Gemma 3 1B 只在固定題上不錯**：Q8_0 平均 78.4%，自動評分看起來和 E2B Q8_0 一樣（77 題），但 Claude 讀過後新問法只有 24/41 可用（現行 30/41），常見問題是開頭不通（「會不會因為多久」）、把茂谷柑專屬的做法擴大成所有柑橘、漏掉「克凡派避免開花期使用」。Q4_K_M 更差（69.3%，比現行低）。自動評分抓不到這類「字面有根據、語句不通或用錯對象」的錯。
3. **代價是大小與速度**：E2B Q4_K_M 模型檔 3.42 GB（現行 0.53 GB），Colab CPU 上慢 3 倍；Q8_0 4.95 GB、慢 3.7 倍。手機解碼主要受記憶體頻寬限制，推估 E2B Q4_K_M 在手機上也會慢約 3 倍（組員手機現行約 4.5～6.5 tok/s，E2B 可能只剩 2 tok/s 左右，一則 125 tokens 的回答要約 1 分鐘），3.6 GB RAM 的 OPPO 測試機應該跑不動。這些是推估，要實機測才算數。Gemma 3 1B Q8_0 慢約 1.7 倍。

## 平板實測（2026-10-09，App 0.9.3）

Lenovo TB373FU（天璣 8300、RAM 7.5 GB），固定測試圖 02、03、06、09 各問自動提問與「用藥要注意什麼」，兩個模型各 8 則（匯出在 `D:\Downloads\APP0.9.3test`，數字在 `run_metrics.json`，圖 `fig/device_tablet.png`）：

| 項目（中位數） | v6.1 Q8_0 | Gemma 4 E2B Q4_K_M |
| --- | ---: | ---: |
| 首字 | 3.4 秒 | 19.9 秒 |
| 解碼 | 35.4 tok/s | 6.8 tok/s |
| 每則總時間 | 8.4 秒 | 45.3 秒（5.4 倍，Colab 上 3.0 倍） |
| App 記憶體（回答中／尖峰） | 0.9／1.0 GB | 1.9／3.1 GB（尖峰在載入模型時） |
| 可直接用（Claude） | 6/8，嚴重 1（煤煙病用藥卡片又編藥名） | 7/8，嚴重 0 |

沒有閃退、沒有 `<turn|>` 等標記殘留。App 的 llama_flutter_android 只用 ARMv8.0 指令，Q4_K 在這種建置下特別慢；照 0.8.9 組員手機與平板的比例，推估 Gemma 4 E2B 在組員手機上每則約 3 分鐘。

階段性評測的生成端指標也以三位裁判重算（`run_metrics.py`）：Faithfulness 三位平均 v6.1 Q8_0 0.80、Gemma 4 E2B Q4_K_M 0.86、Q8_0 0.91、Gemma 3 1B Q4_K_M 0.73、Q8_0 0.77；Answer Relevance 都在 0.83～0.85。完整說明見 report 庫〈system_testing/20261009_gemma_sft_emergency_test.docx〉。

## 要放進 App 前還缺的事

- ~~`ChatPrompt` 與停止詞依模型選格式~~：0.9.3 已做 Gemma 4（`ChatFormat`），Gemma 3 還沒有。
- fllama 內建的 llama.cpp 不認得 gemma3／gemma4，只能走 llama_flutter_android（0.2.6 內建的 llama.cpp 有 gemma3、gemma4 與 `<turn|>` 結束 token）；要確認 Colab 用 llama.cpp 主線轉出的 GGUF 在手機上載得起來。
- 提升手機推論速度（例如讓 llama_flutter_android 用上 dotprod），再到組員手機實測。
- 模型檔：只下載了 `citrus-slm-gemma4-e2b-q4_k_m.gguf`（3,416,119,872 bytes，sha256 `6b5c459ea5be315aaa3de45e269f092b9be39f84e339b495ecd71f022a0c2892`，模型檔不進版控）。E2B Q8_0 依設定不下載；Gemma 3 1B 兩個檔下載到一半失敗、VM 已關，要用時重跑訓練（約 15 分鐘）。

## 可比性與限制

- 對照組這次的平均正確率 75.0%，比 10/06 的 76.9% 低：88 題中 13 題回答和當時不同（llama.cpp 主線版本不同），另外沿用的舊判定有 3 題（e-032、e-034、e-044）當時漏看簡體字，這次改判不可用，讓對照組和 Gemma 用同一把尺。
- 每個模型只跑一個種子（42）；v6.1 的經驗是同一模型重跑相差約 2～3 題，E2B 與現行的差距（9～17 題）遠大於這個雜訊，Gemma 3 1B Q8_0 與現行的差距（3 點）則在雜訊附近。
- Claude 逐題判定只有一位評估者，未經人工複核；標準回答也由 Claude 起草。
- Qwen2.5-7B 參考裁判本身是 Qwen 模型，只用來評分、不在產品裡，平均正確率也不採計；如果競賽連評測工具都限制，可以拿掉它，結論不變。
- 只測電腦，沒有手機實測。

## 成本與流程問題

- Colab 共用約 16.1 運算單元（餘額 188.85 → 172.71），其中約 6～7 單元浪費在流程問題：
  - `colab exec` 用戶端兩次送不出去、卡住（step1 27 分、step4 40 分；VM 端 IDLE）→ `pipeline.sh` 改成每步先寫開始記號、2 分鐘看不到就重送，並加 `RESUME_SESSION`、`SKIP_TRAIN` 接回工作階段。
  - 第一次跑 Gemma 3 1B 轉 GGUF 失敗（transformers 5 存 tokenizer 不留 `tokenizer.model`，llama.cpp 改走 tokenizer.json 時詞表大小對不上）→ step2 合併後換回底模型原始的 tokenizer 檔案（只挑 tokenizer 相關檔名，避免蓋掉訓練好的權重），整套重跑。
  - Gemma 3 1B 模型檔下載中途失敗，時間和同時在跑的 7B 裁判清理工作階段重疊 → 以後不要同時跑兩條 Colab 流程。
- 重跑指令（環境變數，`BASE_GGUF` 在 WSL 要寫絕對路徑）：`TRAIN_FILE=data/train_v61.jsonl BASE_GGUF=runs/v61/citrus-slm-v6.1-q8_0.gguf BASE_LABEL=v6.1-q8_0 CANDIDATES="gemma4-e2b:google/gemma-4-E2B-it:Q4_K_M,Q8_0:SFT_TEMPLATE=hf,SFT_MICRO=2 gemma3-1b:unsloth/gemma-3-1b-it:Q4_K_M,Q8_0:SFT_TEMPLATE=hf,SFT_MICRO=4" DL_SKIP=citrus-slm-gemma4-e2b-q8_0.gguf bash colab/pipeline.sh gemma`，之後 `python score_eval.py runs/gemma`、`python judge_items.py runs/gemma`、`python judge_agy.py runs/gemma`、`bash colab/judge.sh runs/gemma`、`python plot_runs.py runs/gemma --train <模型>=data/train_v61.jsonl … -o runs/gemma/judge_comparison.png`。
