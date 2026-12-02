# citrus-slm 微調資料、訓練與評測（tools/sft）

`citrus-slm` v6（App 0.8.8 起的預設語言模型）與 v6.1 候選都是用這裡的流程做出來的。重點是**訓練時送給模型的內容和 App 實際送出的一字不差**：題目由 App 自己的檢索與 prompt 程式產生，評測也用 App 的取樣參數跑同一個 Q4_K_M 檔。

整套流程約 1.5 小時（人工審查 30 分＋看評測 15 分，其餘自動），另留 1 小時給重跑。

## 檔案

| 路徑 | 內容 |
| --- | --- |
| [`questions.json`](questions.json) | 162 題的來源：9 類病蟲害的自動提問、5 張卡片、9 個常見追問與各類專屬問題、問別種病蟲害、健康葉片 |
| [`paraphrases.json`](paraphrases.json) | 自己打的問題的換句話說；App 撈到的切片和原題相同才沿用原題的回答 |
| [`eval_questions.json`](eval_questions.json) | 評測用、訓練沒看過的問法 |
| [`dump_prompts_test.dart`](dump_prompts_test.dart) | 用 App 的 `RagTopic`、`RagQuestion`、`retrieveForTopic`／`retrieveFollowUp`、`RagPrompt` 與護欄產生 prompt（以 `flutter test` 執行） |
| [`writing_guidelines.md`](writing_guidelines.md) | 標準回答的寫法（只用切片、保留否定、藥名倍數照抄、天數方向、誠實說找不到…），審查也照這份 |
| `data/prompts.jsonl` | 162 題 prompt |
| `data/answers_part1.json`、`answers_part2.json` | 162 題的標準回答（草擬） |
| `data/review_v6.xlsx`、`review_overrides.json` | 2026-10-05 組員審查結果（27 題重點審查，改 2 題）與依審查意見改寫的回答 |
| `data/para_prompts.jsonl`、`eval_prompts.jsonl` | 換句話說與評測題的 prompt |
| `data/train.jsonl` | 訓練資料（292 題＝原題 162＋換句話說 130） |
| [`make_rewrites_v61.py`](make_rewrites_v61.py)、`data/rewrites_v61.json`、`data/review_v61.xlsx` | v6.1 針對 0.8.8 手機實測的系統性錯誤改寫 13 題標準回答，與改寫審查表 |
| `data/train_v61.jsonl` | v6.1 訓練資料（386 題＝v6 的 292 題，其中 47 個 App 固定 prompt 重複 3 次） |
| [`check_answers.py`](check_answers.py) | 依寫作準則逐題檢查：字數、開頭照念、套話、條列、簡體字（OpenCC）、切片沒有的數字、藥名含量倍數（借用上游 `validate_kb.py`）、結尾警語、天數方向 |
| [`grounding.py`](grounding.py) | 每句回答在切片找不找得到根據（連續 4 字以上相同）、否定有沒有寫反（兩個方向：切片否定的藥回答沒否定；切片要用的藥或「登記銅劑」回答寫成「不要用」）、開頭的是非判斷 |
| [`build_review.py`](build_review.py) | 產生重點審查表：只把程式抓不準的題目給人看，紅字標出找不到根據的句子 |
| [`build_dataset.py`](build_dataset.py) | 套用審查結果、加上換句話說，產生 `data/train.jsonl` |
| [`colab/`](colab/) | Colab 一鍵流程：開 A100 → 上傳 → LoRA 訓練一或多個候選（同時背景編譯 llama.cpp）→ GGUF → 和對照模型一起評測 → 下載 → 關機 |
| [`score_eval.py`](score_eval.py) | 評測自動評分與比較表（第一個模型當對照，其餘並排） |
| [`plot_runs.py`](plot_runs.py) | 把評測畫成比較圖：可直接用、0.8.8 手機錯誤重現、問題類型、相似度、長度、耗時；有裁判結果時多一列裁判 |
| [`judge_items.py`](judge_items.py) | 把評測回答與手機匯出整理成 NLI 裁判的輸入 `runs/<名稱>/judge_items.jsonl` |
| [`colab/judge.sh`](colab/judge.sh)、[`colab/judge_faithfulness.py`](colab/judge_faithfulness.py) | Qwen2.5-7B 裁判（Colab A100），prompt 原樣沿用 citrus-ragas-eval 的 `eval_faithfulness` |
| [`judge_agy.py`](judge_agy.py) | Gemini 裁判：同一套判定標準，經 Antigravity CLI（`agy`）呼叫，同一組切片的回答合併成一次請求 |
| [`colab/reeval.sh`](colab/reeval.sh)（`join_parts.py`、`wait_build.py`） | 只評測、不訓練：把既有的模型檔分段上傳，可指定只跑固定題（`EVAL_SET=固定`）與多個亂數種子（`EVAL_SEEDS=1,2,3`），看同一題換種子會不會出錯 |
| [`probe_cases.py`](probe_cases.py)、[`colab/probe.sh`](colab/probe.sh)、[`colab/probe.py`](colab/probe.py) | 逐 token 機率探測（Colab CPU）：看模型在出錯的那一步選了哪個字、機率多少，比較不同模型與重複懲罰 |
| [`score_exports.py`](score_exports.py) | 手機匯出結果的自動評分（規則相同），可以跨版本並排比較 |
| [`dump_rankings_test.dart`](dump_rankings_test.dart) | 階段性評測：用 App 的檢索程式替 88 題排出前 5 筆切片（前 2 筆必須和評測時送出的相同），並輸出 34 筆切片送進模型的文字 |
| [`metric_rubrics.py`](metric_rubrics.py) | 階段性評測三個新指標（切片相關度、回答相關性、Context Recall）的裁判準則，三位裁判共用 |
| [`metrics_items.py`](metrics_items.py) | 整理三位裁判與端到端指標的輸入（相關度 88×34、回答相關性、Context Recall、與標準答案的配對） |
| [`colab/metrics.sh`](colab/metrics.sh)、[`colab/judge_metrics.py`](colab/judge_metrics.py) | Qwen2.5-7B 判新指標、補判手機忠實度，並算 BERTScore 與語意相似度（Colab A100，約 10 分鐘） |
| [`judge_agy_metrics.py`](judge_agy_metrics.py) | Gemini 判新指標；`--pool` 時切片相關度只判 7B 或 Claude 給了分的切片 |
| [`stage_metrics.py`](stage_metrics.py) | 彙整三位裁判與端到端指標（Hit Rate、MRR、NDCG、Precision、Recall、Context Relevance、Faithfulness、Answer Relevance、Context Recall、BERTScore、語意相似度、ROUGE-L、BLEU），輸出 `stage_metrics.json` 與報告用圖 |
| `runs/v6/` | v6 的評測回答、Claude 判讀與比較表（模型檔不進版控） |
| `runs/v61/` | v6.1 候選的評測回答、比較表與比較圖、Claude 逐題判定（`claude_judge.json`）、兩個 NLI 裁判的輸入與輸出 |
| [`run_metrics_items.py`](run_metrics_items.py)、[`run_metrics.py`](run_metrics.py) | 對一次 `pipeline.sh` 評測（加上平板匯出）重算階段性評測的生成端指標：整理三位裁判與端到端的輸入（`colab/metrics.sh` 會略過沒有題目的指標），再彙整成 `run_metrics.json` 與圖；檢索類與 Context Recall 不隨語言模型改變，從 `runs/stage_0810` 帶入 |
| `runs/gemma/` | Gemma 3 1B／Gemma 4 E2B 加測：評測回答、三位裁判（忠實度、回答相關性）、Claude 逐題判定（`claude_judge.json` 可直接用、`claude_answers.tsv` 忠實度與回答相關性）、端到端指標、App 0.9.3 平板實測的指標（`run_metrics.json`、`fig/`），說明在 `results.md` |
| `runs/stage_0810/` | App 0.8.10 階段性評測：檢索排序、三位裁判的輸入與輸出（Claude 的判定在 `claude_answers.tsv`、`claude_relevance_rules.py`、`rec_claude_out.jsonl`）、`stage_metrics.json` 與圖 |
| [`followup_memory.py`](followup_memory.py)、`runs/followup_memory_0110/` | App 0.11.0 追問記憶實測（不帶 vs 帶最近一輪）：整理平板匯出、Claude 與 Gemini 判讀、先登記的 5 項判準，結果在 `results.md` |
| [`regression_check.py`](regression_check.py)、`runs/regression_100/`（天璣 8300 平板）、`runs/regression_100_oppo/`（OPPO CPH2641） | App 1.0.0 回歸：整理 11 張固定測試圖的問答（照片依內容對回 `testing/images`）（自動提問、卡片、打字追問），算平均正確率（自動評分、Claude、Gemini 三者平均），結果在 `results.md`（原本的評分之後，另附和 0.8.9 手機實測同題型的比較與差距說明） |
| [`regression_compare.py`](regression_compare.py)、`runs/v61/device_089_scores.jsonl`、`runs/regression_compare/` | 0.8.9 和 1.0 的題組不同，把兩邊切成同題型（自動提問、「用藥要注意什麼」、11 號背景圖的兩張卡片）重算平均正確率，並把差距拆成題組不同與同題型變化兩部分（原本的評分不變）；`baseline` 從 0.8.9 匯出產生逐則判定（不含姓名與回答），`report` 寫出比較表 |
| [`model_compare.py`](model_compare.py)、`runs/gemma_e2b_tablet/`、`runs/v61_typed089_tablet/`、`runs/model_compare/` | App 1.0.0 天璣 8300 平板加測 Gemma 4 E2B Q4_K_M：同一流程跑 1.0 題組＋0.8.9 題組才有的 4 則打字題（02、07 的「要用什麼藥？」「採收前多久要停藥？」，由人在平板上輸入）共 77 則；v6.1 Q8_0 補打同樣 4 則。0.8.9 題組（26 則）、1.0 題組（73 則）、兩組合計（77 則）分開算平均正確率，結果在 `runs/model_compare/results.md` |

上游 `validate_kb.py` 從同一層的 `citrus-ragas-eval` 讀取（`../../../citrus-ragas-eval/scripts`）。Python 套件：`openpyxl`、`opencc-python-reimplemented`。

## 流程

| 步驟 | 誰 | 時間 | 指令 |
| --- | --- | --- | --- |
| 1. 產生題目 | 開發者 | 1 分 | 在 APP 根目錄：`SFT_QUESTIONS=tools/sft/questions.json SFT_OUT=tools/sft/data/prompts.jsonl flutter test --no-pub tools/sft/dump_prompts_test.dart` |
| 2. 草擬回答並自動檢查 | 開發者 | — | 寫進 `data/answers_part*.json`，`python check_answers.py` 到 0 項問題 |
| 3. 重點審查 | 組員 | 30 分 | `python build_review.py <審查表.xlsx>`，只審「重點審查」分頁；判斷欄空白＝對 |
| 4. 產生訓練資料 | 開發者 | 5 分 | 換句話說：`python build_dataset.py flat` 後，以 `SFT_QUESTIONS=tools/sft/data/para_questions.json SFT_OUT=tools/sft/data/para_prompts.jsonl` 再跑步驟 1 的 dart；然後 `python build_dataset.py build <審查表.xlsx>`。審查欄只寫了「怎麼改」的題目，改好的回答放 `data/review_overrides.json` |
| 5. 訓練與評測 | 開發者 | 約 20～35 分 | `wsl -d Ubuntu -- bash "/mnt/d/Claude Code/OneLeaf/APP/tools/sft/colab/pipeline.sh" <名稱>`；訓練資料、對照模型與候選用環境變數 `TRAIN_FILE`、`BASE_GGUF`／`BASE_LABEL`／`BASE_SHA256`、`CANDIDATES` 指定（說明在 `pipeline.sh` 開頭） |
| 6. 自動評分 | 開發者 | 2 分 | `python score_eval.py runs/<名稱>`；讀過每題紅字，把判讀寫進 `runs/<名稱>/claude_notes.json` 再跑一次 |
| 7. 看比較表 | 組員 | 15 分 | `runs/<名稱>/eval_comparison.xlsx` 只看 v6 欄紅色的題目 |
| 8. 接進 App | 開發者 | 15 分 | `lib/llm_models.dart` 加模型（檔名、sha256、大小），發版 |

手機實測回來後：`python score_exports.py <解壓後的資料夾>... -o 手機回答評分.xlsx`，例如把 0.8.4（v5）和 0.8.8（v6）的資料夾一起丟進去，「並排」分頁就是同一張照片、同一個問題的兩版回答。

## 自動評分的可信度

`python score_eval.py --calibrate <逐則標記.csv>` 拿 2026-10-04 人工標記的 65 則 v5 實機回答（各版當時的切片）檢查：人工判定有問題的 54 則抓到 52 則；人工判定沒問題的 11 則有 7 則也被標出（沒根據的客套句，或 0.8.4 追問帶了上一輪內容）。也就是**比人工嚴格**，適合用來找「變差」的題目。

字面比對分不出「換句話說但意思對」和「用切片的字拼錯意思」：放寬規則可以讓誤報減半，但 v6 的 7 個真錯只抓得到 2～3 個，所以維持靈敏規則，紅字由開發者先讀過寫判讀，組員只確認。

## v6 結果（2026-10-05）

- 訓練：A100、LoRA r=16／alpha 32、3 輪（loss 0.68 → 0.27 → 0.14），只對回答算 loss；整個 Colab 流程 18 分、約 1.6 運算單元。
- 評測 88 題（自動提問與卡片 47 題、訓練沒看過的問法 41 題）可直接用：v5 4 題 → v6 63 題；新問法 v5 0/41 → v6 27/41；逐題比較變好 61、變差 2。
- 人工讀過 v6 被標出的 25 題：誤報 5、只有簡體字 2、輕微 4、真的錯 14（5 題可能誤導用藥）。細節在 `runs/v6/eval_comparison.xlsx`。

## v6.1 結果（2026-10-06）

- 訓練資料：改寫 13 題（潰瘍病、煤煙病用藥卡片第一句寫明主角與否定；薊馬「克凡派要避免開花期使用」獨立成句；蚜蟲萌芽期寫成完整句），47 個 App 固定 prompt 重複 3 次，共 386 題。
- 指令：`TRAIN_FILE=data/train_v61.jsonl BASE_GGUF=<v6 模型> BASE_LABEL=v6 CANDIDATES="v6.1:Qwen/Qwen2.5-0.5B-Instruct:Q4_K_M,Q8_0 v6.1-qwen3:Qwen/Qwen3-0.6B:Q4_K_M" bash colab/pipeline.sh v61`，34 分、2.7 運算單元。
- 88 題可直接用（自動評分／Claude 逐題判定）：v6 65／66、v6.1 Q4_K_M 58／59、v6.1 Q8_0 63／74、v6.1 Qwen3-0.6B 74／73；可能誤導用藥或管理各 3／4／4／4 題（App 固定題上 2／1／1／3）。0.8.8 手機重現的錯在固定題上 v6 5/16 → 0～1。Qwen3 在自動提問 9 題只有 4 題可用。
- 比較圖：`python plot_runs.py runs/v61 --extra runs/v6:v5 --train v6=data/train.jsonl --train v6.1=data/train_v61.jsonl --train v6.1-q8_0=data/train_v61.jsonl --train v6.1-qwen3=data/train_v61.jsonl --human <逐則標記.csv> -o runs/v61/judge_comparison.png`。
- 完整說明見 report 庫〈system_testing/qwen25_05b_sft_v6_vs_v61_comparison.md〉。

## v6.1 Q8_0 驗收（2026-10-06）

固定題 47 題 × 5 個種子（`colab/reeval.sh`，`runs/v61_seeds/`），v6 對 Q8_0：該用的藥寫成不要用 0／0、0.8.8 已知錯誤 16/80 → 2/80、自動評分可直接用 74% → 82%，但可能誤導用藥或管理 7 → 8 則（Q8_0 集中在煤煙病「用藥要注意什麼」編藥名），事先訂的標準 B3 未通過。依使用者指示暫時放棄改進，採用平均正確率最高、固定題沒有在手機重現嚴重錯誤的 v6.1 Q8_0。標準、逐項結果與決定見 [`runs/v61_seeds/acceptance.md`](runs/v61_seeds/acceptance.md)；人工確認在 `runs/v61_seeds/claude_severe.json`，統計：`python score_seeds.py runs/v61_seeds summary`。

## Qwen3 嚴重錯誤的查證（2026-10-06）

v6.1 Qwen3 在電腦評測與平板都寫出潰瘍病「不要用登記銅劑」、潛葉蛾「新歲至秋梢期應避免用藥」。查證結果：

- 切片正確；兩題的標準答案（v6-018、v6-088，都在審查表「自動通過」）正確；292 題標準答案以兩個方向的否定檢查重跑，0 則有問題。
- 機率探測（`runs/v61/probe_out.json`，`python probe_cases.py show runs/v61 "e-010=\n3." "e-048=\n2."`）：潛葉蛾第 2 點開頭，Q8_0 選「登」0.994，Qwen3 選「新」0.644、再接「歲」0.470（預訓練常見詞「新歲」）；不加重複懲罰的 greedy 也一樣，不是懲罰造成。潰瘍病兩個模型都學到「3. 不要用」（Q8_0 在「不」之後選「要用」0.85），Q8_0 照標準答案的條列順序，第 3 點接的是「過多氮肥」；Qwen3 把第 1 點拆成兩點，銅劑移到第 3 點，接上「不要用」。
- 根因是訓練答案的「第幾點用什麼開頭」被模型記成位置，加上 Qwen3（Q4_K_M）沒記牢固定答案的條列結構（47 題固定題中點數相同 29 題，Q8_0 41 題）。寫作準則第 2 條已補上否定句的寫法。
- 原本的否定檢查只查「切片否定的藥」，所以「不要用登記銅劑」被自動評分判成可用；2026-10-06 補上反方向。驗收：抓到評測與平板兩則、292 題標準答案 0 則、評測 352 則中標出的都是人工判定不可用、v5 人工標記校準不變（54 則抓 52、誤判 7/11）。

## Gemma 3 1B／Gemma 4 E2B 加測（2026-10-08）

競賽簡章禁用 Qwen 與 DeepSeek 模型，緊急用同一份訓練資料（`data/train_v61.jsonl`）、同樣的 LoRA 設定與 88 題評測加測兩款 Gemma，對照 App 現行預設 v6.1 Q8_0。結果與限制見 [`runs/gemma/results.md`](runs/gemma/results.md)。

## NLI 裁判

1. `python judge_items.py runs/<名稱> [--extra runs/v6:v5] [--exports 0.8.8=<手機匯出資料夾>] [--alias <組員>=<手機代號>]`（匯出資料夾以組員命名，用 `--alias` 換成手機代號）
2. Qwen2.5-7B：`wsl -d Ubuntu -- bash ".../colab/judge.sh" runs/<名稱>`（543 則約 18 分）→ `judge_out.jsonl`
3. Gemini：`python judge_agy.py runs/<名稱>`（543 則約 15 分，可中斷後續跑）→ `judge_agy_out.jsonl`

用人工標記的 v5 手機回答與 Claude 逐題判定校準：人工判定有問題的 40 則，Gemini 判出 37 則、Qwen2.5-7B 只判出 24 則；Claude 判定可能誤導的 15 則，Gemini 判出 14 則、Qwen2.5-7B 7 則。Qwen2.5-7B 偏寬鬆，只當參考。忠實度裁判看的是「每句有沒有切片根據」，把別種病蟲害的藥套過來這類「句句有根據但用錯對象」的錯判不出來。

## 環境注意事項

- 訓練與評測都在 Colab（WSL Ubuntu 裡的 Colab CLI）。本機開著 Smart App Control，官方 llama.cpp Windows 版會被擋。
- `colab exec` 預設逾時 30 秒；`colab upload` 一次傳 80 MB 以上會失敗，所以模型檔切 40 MB 分段並核對 sha256；Colab 的 Jupyter 占用 8080 埠；Colab 內建的 torchao 0.10 會讓 peft 0.21 報錯，step1 會先移除。
- `pipeline.sh` 一定會在結束時關機（trap），中途失敗也會。
- `colab exec` 用戶端偶爾送不出去、一直卡著，VM 上什麼都沒執行（`colab status` 顯示 IDLE，「Last Execution」停在上一步）。`pipeline.sh` 每個步驟第一行會在 VM 寫開始記號，2 分鐘內用 `colab ls` 看不到就重送；萬一整個流程被強制結束（`kill -9` 不會跑 trap、不會關機），用 `RESUME_SESSION=<工作階段>`（加 `SKIP_TRAIN=1` 直接從評測開始）接回。
- 不要同時跑兩條 Colab 流程：2026-10-08 `judge.sh` 結束清理工作階段時，另一條 `pipeline.sh` 的下載同時失敗並關機。
- 非 Qwen 的底模型（例如 Gemma）在 `CANDIDATES` 第四欄加 `SFT_TEMPLATE=hf`：訓練與評測改用底模型自己的對話格式（system／user 內容不變），回答後接該模型的回合結束 token；詞表 26 萬的模型 logits 很占記憶體，再加 `SFT_MICRO=4`（Gemma 4 E2B 用 2）分批前向，loss 不變。Gemma 3 的 `tokenizer.model` 由 step2 從底模型複製回合併資料夾，否則 llama.cpp 轉檔會中止。
- `DL_SKIP` 可以指定只評測、不下載的大檔。
