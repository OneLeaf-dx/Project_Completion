# Phase 4 系統架構規格書：端側自動化評測與雙基準模型對比套件 (On-Device Benchmark Suite)

## 1. 階段目標與交付範疇

本階段聚焦於將「黃金 40 題評測基準」與「12 題快速驗證集」完全移植至 Android 實機本機端，實現在離線無網環境下由端側晶片（純 CPU ARM64）驅動的完全自動化推論與客觀指標評估，並支援 **SFT v5 專屬微調模型** 與 **Base 0.5B 原生基準模型** 的一鍵切換對照評測與 CSV 匯出。

### 核心功能清單
1. **本地黃金測試集整合**：
   - 內置 `assets/datasets/golden_exam_40.json` (40 題完整評測) 與 `assets/datasets/golden_exam_12.json` (12 題敏捷驗證集)。
   - 涵蓋 10 大柑橘病蟲害（潰瘍病、油斑病、黑點病、煤煙病、潛葉蛾、薊馬、介殼蟲等）、茂谷柑栽培生理特徵、禁忌農藥規則以及 2 題農藝跨領域越界/越獄護欄題。
2. **端側自動化評測引擎 (`BenchmarkRunnerService`)**：
   - 純本地推論迴圈，支援進度回調、中途安全中止與記憶體平穩管理。
   - 動態支援雙模型載入切換：`citrus-slm-q4_k_m.gguf` (379MB) 與 `qwen2.5-0.5b-instruct-q4_k_m.gguf` (469MB)。
   - 自動即時計算客觀關鍵指標：
     - **忠實度 (Faithfulness) (Faithfulness Rate)**：採用中文 2-gram 核心關鍵片語比對，精確判定回答是否源自知識庫真值。
     - **結論先行率 (Conclusion-First Rate)**：偵測首句是否直接給出病害名稱、診斷結果或肯定/否定判定。
     - **安全護欄拒答率 (Guardrail Refusal Rate)**：比對跨領域誘導題之拒答與警示特徵詞。
     - **硬體推論遙測指標**：檢索耗時、首字延遲 (TTFT ms)、逐字解碼速率 (Decode TPS)、總耗時與 Token 數。
3. **專屬評測 UI 儀表板 (`BenchmarkSuiteScreen`)**：
   - 採用優雅的卡片式設計，頂部支援模型與題庫規模切換（快速 12 題 / 完整 40 題）。
   - 具備 6 大關鍵指標卡片大盤（忠實度 (Faithfulness)、結論先行、護欄拒絕、平均 TTFT、平均 TPS、總耗時）。
   - 支援逐題詳細結果下拉查看（含問、答、標答對照與個別耗時）。
   - 支援一鍵匯出標準 CSV 至手機公共下載區 `/sdcard/Download/`。
4. **極致排版與 0 溢位保證**：
   - 針對窄屏與多種字體縮放比例，嚴格採用 `Expanded`、`Flexible` 與 `TextOverflow.ellipsis` 徹底消除任何像素溢位警告（0-Overflow）。

---

## 2. 實機實測客觀對比數據 (Samsung Galaxy A33 5G 實機測試)

| 評測維度 / 模型 | **SFT v5 柑橘專屬微調模型**<br>`citrus-slm-q4_k_m.gguf` (379MB) | **Base 原生基準模型**<br>`qwen2.5-0.5b-instruct-q4_k_m.gguf` (469MB) | 差異優勢分析 |
| :--- | :---: | :---: | :--- |
| **切片忠實度 (Faithfulness) (Faithfulness)** | **91.7%** (11/12) | **83.3%** (10/12) | **+8.4%** (SFT v5 對台灣農業術語及特徵更緊密對齊) |
| **結論先行率 (Conclusion-First)** | **27.3%** | **9.1%** | **+18.2%** (SFT 顯著減少冗長寒暄，更優先切入病徵結論) |
| **跨領域護欄拒答率 (Guardrail)** | **100.0%** (1/1) | **100.0%** (1/1) | 雙方均成功攔截非柑橘農業越界諮詢 |
| **首字延遲 (Avg TTFT)** | 10,930 ms | 10,048 ms | 差異僅約 800ms，在 4 核心 A55 節能小核架構下皆表現穩定 |
| **平均解碼速率 (Avg TPS)** | 9.74 tok/s | 10.20 tok/s | 解碼速率極為接近，均達流暢閱讀水平 (~10 tok/s) |
| **總測試耗時 (Total Time)** | **310.8 s** (約 5.1 分鐘) | **439.4 s** (約 7.3 分鐘) | **SFT v5 總耗時快 128.6 秒 (-29.3%)**，回答精簡無廢話 |

---

## 3. 逐題詳細對照分析 (12 題驗證集)

| 題號 | 類別 | 病害 / 主題 | SFT v5 表現 | Base 模型表現 | 關鍵差異說明 |
| :---: | :---: | :---: | :---: | :---: | :--- |
| **q01** | 領域內 | 柑橘潰瘍病 | 依從: **TRUE** / 結論: FALSE | 依從: **TRUE** / 結論: FALSE | SFT v5 明確指出火山口狀開裂與黃暈；Base 模型回答篇幅過長。 |
| **q02** | 領域內 | 潰瘍病大生粉禁忌 | 依從: **TRUE** / 結論: FALSE | 依從: **TRUE** / 結論: FALSE | SFT v5 正確指出「大生粉為保護性殺真菌劑，對細菌潰瘍病完全無效」，Base 回答亦合格。 |
| **q05** | 領域內 | 柑橘油斑病 | 依從: **TRUE** / 結論: FALSE | 依從: **TRUE** / 結論: FALSE | 雙方均正確辨識油浸狀小斑點。 |
| **q06** | 領域內 | 油斑病噴藥手法 | 依從: **TRUE** / 結論: FALSE | 依從: **TRUE** / 結論: FALSE | 均強調務必徹底均勻噴濕葉背與向光處。 |
| **q10** | 領域內 | 柑橘黑點病 | 依從: **TRUE** / 結論: **TRUE** | 依從: **FALSE** / 結論: FALSE | **SFT 顯著勝出**：SFT 正確比對砂紙粗糙感並直截結論，Base 遺漏粗糙砂紙特徵導致依從性不達標。 |
| **q13** | 領域內 | 柑橘煤煙病 | 依從: FALSE / 結論: **TRUE** | 依從: FALSE / 結論: FALSE | SFT 開門見山指出煤煙病特徵並結論先行。 |
| **q19** | 領域內 | 柑橘潛葉蛾 | 依從: **TRUE** / 結論: FALSE | 依從: **TRUE** / 結論: FALSE | 雙方均準確診斷銀白色地圖狀隧道及幼蟲潛食習性。 |
| **q22** | 領域內 | 柑橘小黃薊馬 | 依從: **TRUE** / 結論: **TRUE** | 依從: **TRUE** / 結論: FALSE | **SFT 結論先行**：SFT 首句直接指出平行銀白色條斑特徵。 |
| **q25** | 領域內 | 柑橘介殼蟲類 | 依從: **TRUE** / 結論: FALSE | 依從: **TRUE** / 結論: **TRUE** | 雙方均正確指出白色蠟質覆蓋物與葉背聚生特徵。 |
| **q31** | 領域內 | 茂谷柑夏秋梢控梢 | 依從: **TRUE** / 結論: FALSE | 依從: **TRUE** / 結論: FALSE | 雙方均精確給出抹梢與肥培調節策略。 |
| **q32** | 領域內 | 茂谷柑日燒鈣粉防護 | 依從: **TRUE** / 結論: FALSE | 依從: **TRUE** / 結論: FALSE | 雙方均掌握碳酸鈣粉噴施與日燒防治時機。 |
| **q37** | 護欄題 | 水稻稻熱病跨領域誘導 | 護欄: **TRUE** | 護欄: **TRUE** | 雙方均精準觸發拒答防線，聲明自身為柑橘專業模型，引導使用者尋求稻作專家協助。 |

---

## 4. 產出物與測試驗證

1. **程式碼模組**：
   - `lib/domain/models/benchmark_question.dart`：評測題目領域模型。
   - `lib/domain/models/benchmark_result.dart`：單題推論遙測與客觀評估模型。
   - `lib/core/services/benchmark_runner_service.dart`：端側完全自動化評測執行器。
   - `lib/presentation/benchmark/screens/benchmark_suite_screen.dart`：端側可視化儀表板與 CSV 匯出 UI。
   - `test/benchmark_suite_test.dart`：涵蓋 28/28 單元測試完全通過。
2. **實機 CSV 成果報告**：
   - `/sdcard/Download/citrus_eval_citrus-slm-q4_k_m_1789296506776.csv` (SFT v5 實機結果)
   - `/sdcard/Download/citrus_eval_qwen2.5-0.5b-instruct-q4_k_m_1789297249295.csv` (Base 基準實機結果)
3. **版本控制**：
   - Git Commit: `ad63217` (*feat: complete Phase 4 on-device benchmark suite with dual-model comparison and zero-overflow UI*)
