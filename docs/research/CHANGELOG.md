# CHANGELOG

本檔記錄這個共用 repo 的**每一次異動**——不論是團隊成員或 AI agent 做的。目的是讓任何人不必翻 `git log` 就能快速看懂「最近發生了什麼」。

## 規則

- **每個 commit 對應一筆 log**，寫在本檔**最上方**（新到舊）。不覆寫、不刪除舊條目。
- 寫入時機與流程見 [`.agent/skills/commit-and-push/SKILL.md`](.agent/skills/commit-and-push/SKILL.md)——log 是 commit 流程的必要步驟，不是事後補記。
- 固定欄位如下，缺一不可：

| 欄位 | 說明 |
| --- | --- |
| 日期時間 | `YYYY-MM-DD HH:mm`，本地時間 |
| 異動人/Agent | 人類寫真名或代稱；AI agent 寫工具名（如 `Claude Code`） |
| 範圍 | 固定分類詞之一：`檔名`／`內容`／`結構`／`連結修復`／`規則文件`／`其他` |
| 摘要 | 一到兩句話講做了什麼、為什麼；可直接沿用 commit message 第一段 |
| 影響檔案 | 相對路徑列點；檔案多時可寫「資料夾 + 檔數」 |
| commit | 對應的 git short hash |

條目範本：

```markdown
## 2026-09-14 18:12 ── Antigravity

- **類別**：內容
- **摘要**：同步 Notion 最新端側 RAG 落地方案與 40 題 SLM 學術評測消融實驗結論
- **影響檔案**：citrus-pest-recognition/rag/architecture.md、citrus-pest-recognition/rag/slm_generation_metrics.md
- **commit**：2528458d5eb20b

---

## 2026-08-27 14:30 — Claude Code

- **範圍**：檔名
- **摘要**：套用命名規範，重新命名 48 張圖、13 篇報告、4 個資產資料夾
- **影響檔案**：`detection_model/` 下 4 個資料夾共 48 張圖；13 篇報告檔名
- **commit**：`07cb204`
```

封存：2026-08-27 ~ 2026-09-14 的 39 筆紀錄已移至 [`.agent/changelog_archive/20260827_20260914_changelog.md`](.agent/changelog_archive/20260827_20260914_changelog.md)。

---

## 2026-10-29 14:31 — Claude Code

- **範圍**：其他
- **摘要**：依使用者指示，新增 TAAI 2026 #163 camera-ready 打包檔。依 OpenReview 三份審查意見修訂 09-28 定稿：新增系統架構圖（新圖 1）；3.3 節補檢索分數、雙門檻與護欄決策的式 (1)–(3) 及 SFT v5 微調設定；第 1 節區分採用元件與本文貢獻；4.4 節補量化限制，4.6 節以混淆矩陣分析偵測錯誤如何傳到回答，4.7 節補延遲的可用性說明；結論改為保守措辭；最後以 sepia 潤稿 13 處。英文版 6 頁；中文版不上傳，經使用者同意為 7 頁。因 .gitignore 排除 PDF，以 zip 打包，內含清稿、PDF、修訂標註版、潤稿標註版、〈修訂說明〉與腳本。既有 docx、.tex 與〈論文修訂說明〉未同步。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/TAAI2026/20261029_camera_ready.zip`
- **commit**：`eca3499`

---

## 2026-10-19 17:28 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，在〈系統測試與評估〉新增〈Qwen2.5-0.5B SFT v6.1 Q8_0 與 Gemma 4 E2B Q4_K_M 天璣 8300 平板回答品質比較報告〉，並在章導覽掛上連結。同一台平板、同一份 App 1.0.0，0.8.9 題組（26 則）與 1.0 題組（73 則）分開計算平均正確率：Gemma 93.6%／91.8%，v6.1 83.3%／75.3%，兩組合計 77 則 91.8%／76.6%；Gemma 每則回答約 34～50 秒，慢約 4.7 倍。數字取自 APP 庫 `tools/sft/runs/model_compare/results.md`（commit `96e61c6`）。草稿經使用者 2026-10-19 核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v61_q8_vs_gemma4_e2b_q4_dimensity8300_comparison.md`；修改 `citrus-pest-recognition/README.md`
- **commit**：`7a9f10d`

---

## 2026-10-19 13:00 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，原本把 0.8.9 手機實測的 84.0% 當作和 1.0.0 回歸同範圍來比，現改成只比同題型。兩次題組不同，只比自動提問、「用藥要注意什麼」與 11 號背景圖的兩張卡片時，0.8.9 兩支手機 44 則為 82.6%，1.0.0 兩台合計 44 則為 80.3%，差 2.3 點。數字取自 APP 庫 `tools/sft/runs/regression_compare/results.md`（commit `f88fd0f`）。修改經使用者 2026-10-19 核准。兩支關卡腳本皆 PASS
- **影響檔案**：修改 `SUMMARY.md`、`citrus-pest-recognition/progress_reports/20261018_weekly_report.md`、`citrus-pest-recognition/system_testing/qwen25_05b_sft_v61_q8_app_v1_regression_benchmark.md`
- **commit**：`331bfa4`

---

## 2026-10-18 22:55 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，在〈一葉知病階段性進度報告（2026-10-18）：App 0.9.5 至 1.0.0 交付〉與 SUMMARY.md 補入 OPPO CPH2641（Snapdragon 662）的 App 1.0.0 回歸：兩台平均正確率都是 75.3%，9 項驗收改為 8 項通過（手機單欄已實測）、問答未達 80%；表 4-2 與 SUMMARY §6.2 改為平板與手機兩欄，§5、§7 的還開著的問題改為組員手機待測，簡體字則數補上手機。數字取自〈OneLeaf App 1.0.0（Qwen2.5-0.5B SFT v6.1 Q8_0）Snapdragon 662 手機回歸實機測試報告〉。兩處修改都經使用者 2026-10-18 核准。兩支關卡腳本皆 PASS
- **影響檔案**：修改 `SUMMARY.md`、`citrus-pest-recognition/progress_reports/20261018_weekly_report.md`
- **commit**：`a761e64`

---

## 2026-10-18 21:00 — Claude Code

- **範圍**：內容
- **摘要**：依 App 1.0 交付計畫，在〈系統測試與評估〉新增〈OneLeaf App 1.0.0（Qwen2.5-0.5B SFT v6.1 Q8_0）Snapdragon 662 手機回歸實機測試報告〉（基準測試格式）：OPPO CPH2641（RAM 3.5 GB）以與平板相同的流程測 App 1.0.0，辨識 11/11 與電腦端相同；73 則回答平均正確率 75.3%（與平板相同），未達登記的 80%，錯誤都屬已知型態；每則回答約 20～33 秒，內含模型版第一次啟動約 16～21 秒複製完成；歷史紀錄、匯入、覆蓋安裝與單欄版面正常。資料來源為 APP 庫 commit `d9f4a61`。章導覽加一行連結。未修改既有報告。敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v61_q8_app_v1_snapdragon662_benchmark.md`；修改 `citrus-pest-recognition/README.md`
- **commit**：`e29ea12`

---

## 2026-10-18 19:21 — Claude Code

- **範圍**：內容
- **摘要**：依 App 1.0 交付計畫，在 App 1.0.0 完成後整頁改寫 SUMMARY.md，內容經 Cheng-Yan Cai 於 2026-10-18 核准：§2～§4.2（影像辨識、資料集、即時辨識門檻與三平台對照）沿用前一版的摘錄；改寫全案現況，新增 App 的拍照辨識延遲、語言模型與 RAG（llama.cpp 引擎、SFT v6.1 Q8_0、知識庫 v2.2 與檢索、追問記憶）、App（版本、1.0 交付前回歸）與還開著的問題；「七章」改成不寫章數。只摘錄、不新增論述，數字逐字取自原報告。兩支關卡腳本皆 PASS
- **影響檔案**：修改 `SUMMARY.md`
- **commit**：`4972cba`

---

## 2026-10-18 19:11 — Claude Code

- **範圍**：內容
- **摘要**：依 App 1.0 交付計畫第五階段，在〈系統測試與評估〉新增〈OneLeaf App 1.0.0（Qwen2.5-0.5B SFT v6.1 Q8_0）交付前回歸實機測試報告〉（基準測試格式）：天璣 8300 平板上依 9 項驗收測 App 1.0.0，辨識 11/11 與預期相同且與 0.10.0 逐框一致；73 則回答平均正確率 75.3%，未達登記的 80%，錯誤都屬已知問題的型態；歷史紀錄、匯入、覆蓋安裝與首次啟動複製都通過；記錄自動化誤觸「全部刪除」的經過。另在〈階段性報告〉新增〈一葉知病階段性進度報告（2026-10-18）：App 0.9.5 至 1.0.0 交付〉，只引用本期五篇報告的結論。資料來源為 APP 庫 commit `72a62ab`。章導覽各加一行連結。未修改既有報告，SUMMARY.md 未動。敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v61_q8_app_v1_regression_benchmark.md`、`citrus-pest-recognition/progress_reports/20261018_weekly_report.md`；修改 `citrus-pest-recognition/README.md`
- **commit**：`da74c0d`

---

## 2026-10-18 18:00 — Claude Code

- **範圍**：內容
- **摘要**：依 App 1.0 交付計畫第四階段，在〈行動端應用程式開發〉新增〈OneLeaf App 品牌圖示與平板雙欄版面〉（設計／說明格式）：App 0.12.0 的圖示改為深綠底柑橘並做成 adaptive icon（主體縮到 66dp 安全圓內）、啟動畫面同色、主題以深綠產生並把柑橘黃放在 tertiary（13 組文字／底色對比以單元測試檢查 WCAG AA）、寬度 840 dp 以上時結果頁與歷史頁改為雙欄。資料來源為 APP 庫 commit `6db550e`。章導覽加一行連結。未修改既有報告。敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/mobile_app/branding_and_tablet_layout.md`；修改 `citrus-pest-recognition/README.md`
- **commit**：`8969dd1`

---

## 2026-10-18 13:10 — Claude Code

- **範圍**：內容
- **摘要**：依 App 1.0 交付計畫第三階段，在〈系統測試與評估〉新增〈Qwen2.5-0.5B SFT v6.1 Q8_0 追問不帶記憶與帶最近一輪比較報告〉：App 0.11.0 加入從歷史紀錄續問後，在天璣 8300 平板以 11 張固定測試圖比較打字追問「不帶／帶最近一輪」（每張 4 題追問＋續問 2 題，Claude 與 Gemini 兩位裁判，判準實測前登記）。帶最近一輪時指代題可直接用 12 → 11／30、可能誤導用藥 11 → 19、與上一輪的重複率中位數 26% → 50%，5 項判準 4 項不成立，預設維持不帶。資料來源為 APP 庫 commit `67750f4`。章導覽加一行連結。未修改既有報告。敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v61_q8_no_memory_vs_last_turn_comparison.md`；修改 `citrus-pest-recognition/README.md`
- **commit**：`3fbe19f`

---

## 2026-10-18 10:10 — Claude Code

- **範圍**：內容
- **摘要**：依 App 1.0 交付計畫第二階段，在〈行動端應用程式開發〉新增〈OneLeaf App 模組拆分與正式簽章〉（設計／說明格式）：App 0.10.0 把 1,626 行的 `main.dart` 拆成 10 個檔案並合併重複元件、移除 5 個未用依賴與 24 MB 未打包資產、改用正式簽章金鑰（只記公開的憑證指紋，不含金鑰位置與密碼）與發布腳本的簽章檢查；功能不變的確認方式（測試、prompt 逐字比對、平板 11 張圖）只寫結論，數字連回〈系統測試與評估〉。資料來源為 APP 庫 commit `6aad14b`。章導覽加一行連結。未修改既有報告。敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/mobile_app/module_split_and_signing.md`；修改 `citrus-pest-recognition/README.md`
- **commit**：`4b188a7`

---

## 2026-10-18 09:40 — Claude Code

- **範圍**：內容
- **摘要**：依 App 1.0 交付計畫第一階段，在〈系統測試與評估〉新增〈OneLeaf App 內含 Qwen2.5-0.5B SFT v6.1 Q8_0 之 APK 安裝與首次啟動複製實機測試報告〉：天璣 8300 平板實測 0.9.4／0.9.5 兩種 APK，首次啟動複製約 2 秒、約 3.2 秒可回答；中斷、互相覆蓋、從 0.9.4 升級都正確；證實 0.9.4「中斷後改裝不含模型版，暫存檔殘留 182 MB」的錯誤，0.9.5 已修正並重測通過；11 張固定測試圖偵測與電腦端 11/11 相同。資料來源為 APP 庫 commit `401ac10`。章導覽加一行連結。未修改既有報告。敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v61_q8_bundled_apk_benchmark.md`；修改 `citrus-pest-recognition/README.md`
- **commit**：`f808c3f`

---

## 2026-10-14 16:06 — Claude Code

- **範圍**：結構
- **摘要**：依使用者指示，新增第九章〈階段性報告〉放置跨模組的階段總結，第一篇為〈一葉知病階段性進度報告（2026-10-14）：LLM、RAG 與 App〉（週期報告格式；整理 2026-09-23 至 10-14 的 App 0.2.0 → 0.9.4、語言模型換成 SFT v6.1 Q8_0、知識庫 v2.2 與檢索，數據只引用並連回〈系統測試與評估〉五篇原報告）。`SPECIFICATION.md` §2 新增本章職責，並寫明與 L0 `SUMMARY.md` 的分工（本章一期一篇、不覆寫；`SUMMARY.md` 只摘錄現況，本次未修改）；章導覽新增區塊；根 README「八章」改「九章」；`AGENTS.md` 報告與圖表數更新為 42 篇、63 張；週報範本的用法註解補上本章。未修改既有報告正文。報告敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/progress_reports/20261014_weekly_report.md`；修改 `.agent/SPECIFICATION.md`、`.agent/templates/weekly_report_template.md`、`AGENTS.md`、`README.md`、`citrus-pest-recognition/README.md`
- **commit**：`2b412ca`

---

## 2026-10-09 01:33 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，在〈Qwen2.5-0.5B SFT v6.1 與 Gemma 3 1B／Gemma 4 E2B 微調模型回答品質比較報告〉補上 App 0.9.3 平板實測：新增 3.5 節（表 3-6、圖 3-3：每則 8.4 秒 → 45.3 秒、解碼 35.4 → 6.8 tok/s、App 記憶體約 1.0 → 1.9 GB、可直接用 6/8 → 7/8，以及重算的 Faithfulness），原 3.5、3.6 節與表號順延；摘要、核心指標表、背景、結論、限制與「未涵蓋」改成反映平板結果，並連到 Word／PDF 說明。資料來源補 APP 庫 commit `d7992b8`。敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：修改 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v61_vs_gemma_sft_comparison.md`；新增 `Image/qwen25_05b_sft_v61_vs_gemma_sft_comparison/qwen25_05b_sft_v61_vs_gemma_sft_metrics_curve_device.png`
- **commit**：`e1f5033`

---

## 2026-10-09 01:21 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，在〈系統測試與評估〉新增〈Gemma 3 1B／Gemma 4 E2B 緊急加測結果說明〉Word 與 PDF 版（3 頁、3 張圖、3 張表）：Colab 評測（平均正確率 SFT v6.1 Q8_0 75.0% → Gemma 4 E2B Q4_K_M 85.2%、Q8_0 91.3%）、階段性評測採用的生成端指標以三位裁判重算（Faithfulness 0.80 → 0.86／0.91）、檢索類指標沿用 0.8.10 階段性評測，以及 App 0.9.3 平板實測（每則 8.4 秒 → 45.3 秒、解碼 35.4 → 6.8 tok/s、記憶體約 1.0 → 1.9 GB）。資料來源為 APP 庫 `tools/sft/runs/gemma/`（commit `d7992b8`）。`.gitignore` 加上這份 PDF 的例外（專題自己產出的文件，不是第三方論文）。章導覽加一行連結。未修改既有報告。敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/system_testing/20261009_gemma_sft_emergency_test.docx`、`.pdf`；修改 `.gitignore`、`citrus-pest-recognition/README.md`
- **commit**：`1a692f8`

---

## 2026-10-09 00:10 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，在〈系統測試與評估〉新增〈Qwen2.5-0.5B SFT v6.1 與 Gemma 3 1B／Gemma 4 E2B 微調模型回答品質比較報告〉：競賽簡章禁用 Qwen 與 DeepSeek 模型，以同一份訓練資料（386 題）、同一套 88 題評測與三位裁判加測兩款 Gemma。平均正確率 SFT v6.1 Q8_0 75.0% → Gemma 4 E2B Q4_K_M 85.2%、Q8_0 91.3%，Gemma 3 1B Q4_K_M 69.3%、Q8_0 78.4%；Gemma 4 E2B 模型檔 3.42 GB、Colab CPU 上慢 3 倍，尚未實機測試。附 2 張圖。資料來源為 APP 庫 `tools/sft/runs/gemma/`（commit `6709ade`）。未修改既有報告。報告敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v61_vs_gemma_sft_comparison.md` 與 `Image/qwen25_05b_sft_v61_vs_gemma_sft_comparison/`（2 張圖）；修改 `citrus-pest-recognition/README.md`（章導覽加一行連結）
- **commit**：`737e16c`

---

## 2026-10-07 20:57 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，在〈系統測試與評估〉新增〈Qwen2.5-0.5B SFT v6.1 Q8_0 與 RAG 檢索階段性評測報告〉，作為 App 0.8.10（預設模型改為 SFT v6.1 Q8_0、此後暫停更新語言模型與知識庫）的階段性統整：平均正確率（電腦 76.9%、手機 84.0%）、檢索指標（Hit Rate@2 88.2%、MRR 0.845、NDCG@2 0.864、Context Relevance 0.702）、Faithfulness／Answer Relevance／Context Recall（Qwen2.5-7B、Gemini、Claude 三位裁判）、BERTScore／語意相似度／ROUGE-L／BLEU 與手機實測速度，共 9 張圖。資料來源為 APP 庫 `tools/sft/runs/stage_0810/`（commit `d6040cd`）。未修改既有報告；〈效能指標評估〉沒有收錄的新指標只在本報告寫明算法。報告敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v61_q8_benchmark.md` 與 `Image/qwen25_05b_sft_v61_q8_benchmark/`（9 張圖）；修改 `citrus-pest-recognition/README.md`（章導覽加一行連結）
- **commit**：`bb9d1ef`

---

## 2026-10-06 05:44 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，在〈系統測試與評估〉新增〈Qwen2.5-0.5B SFT v6 與 SFT v6.1 Q8_0 多種子驗收比較報告〉：查證 v6.1 Qwen3「不要用登記銅劑」「新歲」的成因（切片與訓練答案無誤，是條列位置聯想；逐 token 機率探測佐證）、反方向否定檢查的驗收（四項通過），以及固定題 47 題 × 5 種子的 Q8_0 驗收：0.8.8 已知錯誤 16/80 → 2/80、可直接用 74% → 82%，但可能誤導 7 → 8 則，標準 B3 未通過，依使用者指示因期限採用平均正確率最高的 v6.1 Q8_0。資料來源為 APP 庫 `tools/sft/`（commit `9bf7a69`）。未修改既有報告。報告敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v6_vs_v61_q8_comparison.md`；修改 `citrus-pest-recognition/README.md`（章導覽加一行連結）
- **commit**：`69033a8`

---

## 2026-10-06 02:47 — Claude Code

- **範圍**：內容
- **摘要**：〈Qwen2.5-0.5B SFT v6 與 SFT v6.1 候選模型回答品質比較報告〉的資料來源補上 APP 庫 commit `63eb1df`（v6.1 評測與裁判輸出已進版控），並移除不進版控的 Colab 流程記錄。兩支關卡腳本皆 PASS
- **影響檔案**：修改 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v6_vs_v61_comparison.md`
- **commit**：`de8c02d`

---

## 2026-10-06 02:40 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，在〈系統測試與評估〉新增〈Qwen2.5-0.5B SFT v6 與 SFT v6.1 候選模型回答品質比較報告〉：針對 App 0.8.8 手機實測重現的錯補訓練資料（v6.1，386 題），比較 v6 與三個候選（Qwen2.5-0.5B Q4_K_M、Q8_0、Qwen3-0.6B）。Claude 判定可直接用 v6 66 題 → Q8_0 74、Qwen3 73，手機已知錯法 5/16 → 0～1，但四版各有 3～4 則可能誤導用藥或管理；另以 citrus-ragas-eval 的判定標準比較 Qwen2.5-7B 與 Gemini 3.8 Flash 兩個 NLI 裁判，7B 偏寬鬆。附比較圖一張。章導覽加上連結。資料來源為 APP 庫 `tools/sft/runs/v61/`（v6.1 部分尚未 commit）。報告敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v6_vs_v61_comparison.md`、`citrus-pest-recognition/system_testing/Image/qwen25_05b_sft_v6_vs_v61_comparison/qwen25_05b_sft_v6_vs_v61_metrics_curve.png`；修改 `citrus-pest-recognition/README.md`
- **commit**：`cf5ac4f`

---

## 2026-10-05 17:51 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，在〈系統測試與評估〉新增〈Qwen2.5-0.5B SFT v5 與 SFT v6 回答品質比較報告〉：citrus-slm v6 以 App 實際送出的 prompt 重新微調（292 題），同一份 88 題評測、App 的取樣參數下，可直接用的回答由 4 題增加到 63 題，訓練沒看過的問法由 0 題增加到 27 題；並列出 v6 仍有的 14 題錯誤（5 題可能誤導用藥），註明與 RAGAs 數字不可互比。章導覽加上連結。資料來源為 APP 庫 `tools/sft/`（commit `17f8939`）。報告敘述與結論待作者群核准。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/system_testing/qwen25_05b_sft_v5_vs_v6_comparison.md`；修改 `citrus-pest-recognition/README.md`
- **commit**：`a58f325`

---

## 2026-09-28 16:34 — Claude Code

- **範圍**：其他
- **摘要**：依使用者指示，將 TAAI 2026 官方的中文與英文完整論文範本（原檔，未修改）一併放入 `20260928_final.zip` 的 `template/` 子資料夾，作為格式檢查的依據；兩份範本同日自徵稿頁重新下載比對，與官網逐位元相同。zip 內的〈論文修訂與數據來源說明〉§1、§5 同步列出這兩個檔案。兩支關卡腳本皆 PASS
- **影響檔案**：修改 `citrus-pest-recognition/TAAI2026/20260928_final.zip`
- **commit**：`1f5d363`

---

## 2026-09-28 16:32 — Claude Code

- **範圍**：其他
- **摘要**：依使用者指示，將 TAAI 2026 國內論文的 2026-09-28 投稿版打包為 `20260928_final.zip` 加入 TAAI2026 資料夾。內含國內中文版與英文版的 docx、pdf（Word 16 排版各 6 頁）及〈論文修訂與數據來源說明〉。本版相對 09-27 版：更正 D1（知識庫約 19 KB）、D2（八類 0.8508／0.8527 標明 pooled）、D5（±2SE 措辭）；中文版參考文獻依官方中文範本改為作者姓氏排序與範本書目樣式、正文引用重編、誌謝移至文獻後；英文版修正 43 處用字，摘要 148 字。因 `.gitignore` 排除 PDF，以 zip 打包；本資料夾既有的 docx、`.tex` 與〈論文修訂說明〉未同步修改。兩支關卡腳本皆 PASS
- **影響檔案**：新增 `citrus-pest-recognition/TAAI2026/20260928_final.zip`
- **commit**：`61af339`

---

## 2026-09-26 20:58 — Claude Code

- **範圍**：其他
- **摘要**：依使用者指示封存 CHANGELOG：主檔已有 54 筆、55,606 bytes，超過封存門檻（> 50 筆或 > 50 KB）。依 `commit-and-push` skill，主檔保留最近 15 筆（2026-09-14 15:39 起），2026-08-27 ~ 2026-09-14 的其餘 39 筆連同分隔線整段搬到 `.agent/changelog_archive/20260827_20260914_changelog.md`，條目逐字未改；規則區分隔線上方補一行封存索引，封存目錄 README 的「目前狀態」改列此封存檔。兩支關卡腳本皆 PASS
- **影響檔案**：`CHANGELOG.md`；新增 `.agent/changelog_archive/20260827_20260914_changelog.md`；修改 `.agent/changelog_archive/README.md`
- **commit**：`58a868b`

---

## 2026-09-26 20:46 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指名並指示以 PR 提出（不直接改 main），依〈論文修訂說明〉表 7-3 更正兩篇報告。〈消融報告〉：百分點差由「%」改為「個百分點」（§1、表 3-1、§4.1），「提升 2.7 倍」改為「為基線的 3.7 倍」（85.05／22.92），「茶樹葉枯病」改為與題庫一致的「茶樹輪斑病」，補回 §2.6 被吃掉的公式符號（S、s_i、C、G）與 Faithfulness 公式的數學環境；§4.4 第 2 點的第 39 題敘述待原始 CSV 確認，未修改。〈架構設計〉：知識庫大小由 30 KB 更正為約 19 KB（兩處），補回句尾截掉的字（診斷服務、公用函式、施藥禁忌）、5 處右括號與 2 處句尾冒號，開頭的「1. 系統總覽」改為不編號的前言以消除重號。〈論文修訂說明〉同步更新 X2、X5、X7 的狀態。兩支關卡腳本皆 PASS
- **影響檔案**：`citrus-pest-recognition/system_testing/20260924_citrus_rag_ablation_study.md`、`citrus-pest-recognition/rag/architecture.md`、`citrus-pest-recognition/TAAI2026/paper_revision_notes.md`
- **commit**：`8877e2d`

---

## 2026-09-26 20:40 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示製作 TAAI 2026 國內論文英文版：以中文修訂稿逐段翻譯，套用官方英文完整論文範本（題目 14 pt 全大寫、第一層標題全大寫置中、圖說「Fig. 1.」在圖下、表說「Table 1.」在表上、三線表、無頁碼、誌謝在參考文獻前），範本樣式的字型統一為 Times New Roman；Word 16 排版 6 頁，最後一頁兩欄平衡。題目與作者英文姓名沿用作者群原英文版；摘要依範本 100–150 字的規定精簡為 146 字；D1–D5 依決定照原句翻譯。驗證：38 段與中文版逐段比對，199 個數字與引用編號相同，23 筆參考文獻逐字相同；Word 版與 LaTeX 版 35 段、186 個數字與 30 處引用一致；PDF 只使用 Times New Roman。〈論文修訂說明〉新增 §12 英文版論文（翻譯原則、用語、範本規定、驗證與待確認事項），原 §12、§13 順延；另更正中文版 `.tex` 註解中過時的「§10.8」為「§8」。兩支關卡腳本皆 PASS
- **影響檔案**：`citrus-pest-recognition/TAAI2026/` 下新增 `taai2026-domestic-full-paper-en.docx`、`taai2026-domestic-full-paper-en.tex`；修改 `taai2026-domestic-full-paper.tex`（註解）、`paper_revision_notes.md`
- **commit**：`95b7d60`

---

## 2026-09-26 20:17 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示統一 TAAI 2026 國內論文 Word 版的字型：官方範本的標題樣式英數字為 Arial、7 個內文樣式的中文為新細明體、預設字型為佈景主題的 Calibri 與新細明體，改為全部使用標楷體＋Times New Roman（論文 3.3、4.3 節標題的「RAG」原為 Arial）；89 段、445 行的逐段行數不變，Word 16 排版仍為 6 頁，匯出 PDF 的可見文字只剩標楷體與 Times New Roman。查核待辦 6–9，寫入〈論文修訂說明〉§7.2、§7.3：第 39 題由 0-Hit 防線拒答，論文敘述與程式一致，但消融各階段的設定與原始 CSV 未推送；detection 評估包 `dataset` 欄位的 v5.6 是舊 notebook 寫死的字串，實際為 v5.7（以 provenance 檢查與 Thrips_Damage 框數兩種方法確認）；列出〈消融報告〉與〈架構設計〉的建議修正；英文版仍是修訂前的內容。問題總覽由 48 項增為 56 項，並記錄使用者當日的決定。兩支關卡腳本皆 PASS
- **影響檔案**：`citrus-pest-recognition/TAAI2026/` 下 `taai2026-domestic-full-paper.docx`、`paper_revision_notes.md`
- **commit**：`00637b7`

---

## 2026-09-26 01:08 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，以作者群提供的原版論文（2026-09-21 PDF）為準重新驗證 TAAI 2026 國內論文的參考文獻：23 篇逐筆以 Crossref、arXiv 與出版社頁面查核，兩版引用的是同一批文章；更正原版 3 處書目錯誤（[9] 第一作者應為 Ashurov、[11] 作者應為 Goyal 與 Lakhwani、[20] Pocket RAG 標題應為單數 environment），並記錄 [14] 頁碼與 [19] 年份的版本差異。依作者群決定，參考文獻恢復原版的引用順序與 IEEE 格式（正文引用編號與原版相同，RAGAS 保留為 [23]），誌謝移到參考文獻之前；數字未更動，Word 16 排版仍為 6 頁，`.tex` 與 Word 版 90 段逐字一致。〈論文修訂說明〉重整為 13 章：新增 §2 總覽，集中列出找到的問題（48 項，含狀態）、各輪修改、待辦事項與待決定事項，原第二輪的內容依主題拆成 §6–§9，驗證與逐段對照各自合併。兩支關卡腳本皆 PASS
- **影響檔案**：`citrus-pest-recognition/TAAI2026/` 下 `taai2026-domestic-full-paper.docx`、`taai2026-domestic-full-paper.tex`、`paper_revision_notes.md`
- **commit**：`3850e9a`

---

## 2026-09-25 21:01 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示潤飾 TAAI 2026 國內論文中文版的文法與學術用語：統一為臺灣學術用語（「在地端」改「於端側」、「精度」改「準確度」、「域」改「領域」、「標準化混淆矩陣」改「正規化混淆矩陣」、「漏洩」改「洩漏」等），口語改為書面語，修正句首連接詞、列舉不一致、重複介詞與省略的主詞；英文摘要改寫懸空結構並統一主詞與術語；誌謝改用補助機關全銜與 NSTC 編號格式。數字未更動（潤飾前後 115 個數值逐一比對相同），D1–D5 數據疑義維持原句；Word 16 排版仍為 6 頁（逐段行數比對，全文多 1 行）。`.tex` 改由同一份內容以腳本產生，與 Word 版 90 段逐字一致、12 條來源註解保留。〈論文修訂說明〉新增 §10.7（用語修正表、40 段逐段對照與驗證），§10 標題加上「文字潤飾」。兩支關卡腳本皆 PASS
- **影響檔案**：`citrus-pest-recognition/TAAI2026/` 下 `taai2026-domestic-full-paper.docx`、`taai2026-domestic-full-paper.tex`、`paper_revision_notes.md`
- **commit**：`c6023c6`

---

## 2026-09-25 17:08 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，第二輪修訂 TAAI 2026 國內論文中文版：(1) 作者排序依作者群指定改為Cheng-Yan Cai、Yuan-Chin Tu、You-Jia Huang、Chen-En Chien、Huan-Yu Chen（通訊作者），並補上範本要求的聯絡地址；(2) Word 版改用 TAAI 2026 國內論文組官方中文範本重建（A4、2.5 cm 邊界、雙欄、10 pt 標楷體＋Times New Roman、新增英文摘要、圖表標題置下、參考文獻依姓氏排序並列出全部作者、誌謝移到參考文獻後）；套用範本後為 7 頁，依使用者指示不刪段落、逐段精簡 35 段措辭，Word 16 排版回到 6 頁，原稿正文 121 個數值全數保留；(3) 查核 23 筆文獻，更正作者錯誤的 2 筆（原 [11] 應為 Goyal & Lakhwani，原 [9] 第一作者應為 Ashurov）；(4) 五項數據疑義（知識庫大小、pooled 標示、Context Precision 定義與分母、320 輸入精度、±2SE 措辭）依指示只記錄於〈論文修訂說明〉§10、未改論文數字。`.tex` 同步為相同文字（本機無 XeLaTeX，未編譯）。〈論文修訂說明〉新增 §10，原 §10 結論順延為 §11，待確認事項增為 16 項。兩支關卡腳本皆 PASS
- **影響檔案**：`citrus-pest-recognition/TAAI2026/` 下 `taai2026-domestic-full-paper.docx`、`taai2026-domestic-full-paper.tex`、`paper_revision_notes.md`
- **commit**：`b8894df`

---

## 2026-09-25 00:28 — Claude Code

- **範圍**：內容
- **摘要**：依 Cheng-Yan Cai 指示，〈TAAI2026〉章新增 Word 版論文 `taai2026-domestic-full-paper.docx`，並移除繪圖腳本 `make_figs.py`（使用者要求不上傳生成腳本）。Word 版由 `.tex` 逐段轉出，版面沿用 PDF（A4、雙欄、12 pt、Times New Roman＋Noto Sans TC Thin）：與 PDF 的文字逐字比對一致，差異只有圖表浮動位置與行尾連字號；通過 OOXML 結構驗證；以 LibreOffice 轉成 PDF 為 6 頁。〈論文修訂說明〉、章導覽、`SPECIFICATION.md` §2 與 `.tex` 開頭註解中對腳本的引用一併改寫，表 10-1 新增第 11 項「Word 版的版面」。論文文字與數據未變動。兩支關卡腳本皆 PASS
- **影響檔案**：`citrus-pest-recognition/TAAI2026/` 下新增 `taai2026-domestic-full-paper.docx`、刪除 `make_figs.py`、修改 `paper_revision_notes.md` 與 `taai2026-domestic-full-paper.tex`（僅註解）；`citrus-pest-recognition/README.md`；`.agent/SPECIFICATION.md`
- **commit**：`a50d925`

---

## 2026-09-24 23:43 — Claude Code

- **範圍**：內容
- **摘要**：依 Cheng-Yan Cai 指示，把需作者群確認的事項補進〈TAAI 2026 國內論文（中文版）修訂說明〉：表 10-1 由 6 項增為 10 項，新增「為維持 6 頁所做的刪減」「公開可見性（合併到 main 後論文全文公開）」「論文敘述與結論的核准」「正式投稿前以 Times New Roman 重新編譯」四項，並在 §1 摘要後加一句指向表 10-1。論文修訂稿與其他檔案未變動。本次起本機已安裝 pre-commit hook，兩支關卡腳本皆 PASS
- **影響檔案**：`citrus-pest-recognition/TAAI2026/paper_revision_notes.md`
- **commit**：`22a5d87`

---

## 2026-09-24 23:34 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示，在報告本體新增〈TAAI2026〉一章，放入 TAAI 2026 國內論文中文版修訂稿與修訂說明。原稿的端側 RAG 數字取自交付前的舊 App 與早期原型，兩張偵測圖取自 2026-07-28 的 8 類、150 輪舊模型；本次依交付版本（detection v13 模型＋v5.7 資料集、`citrus-rag-mobile` 交付系統、2026-09-24 消融報告階段 5）更正 22 處數據與方法描述，新增 LLM+RAG 五階段累加消融（論文 §4.3、表 1），以 v13 原始輸出重繪圖 1、圖 2，補上原本未被引用的 [5] 與 RAGAS 文獻，維持 6 頁。〈論文修訂說明〉逐項列出錯誤段落、原因、修正內容與引用檔案，附數字核對表與逐段對照。新章同步登記於章導覽、`SPECIFICATION.md` §2 的章職責表、根目錄 `README.md`（七章改八章）與 `AGENTS.md` 的篇數與圖數（36 篇、50 張）。英文版未改，既有報告正文未改，編譯出的 PDF 依 `.gitignore` 不進版控。兩支關卡腳本皆 PASS
- **影響檔案**：`citrus-pest-recognition/TAAI2026/` 下 `paper_revision_notes.md`、`taai2026-domestic-full-paper.tex`、`make_figs.py`、`Image/paper_revision_notes/` 2 張圖（皆新增）；`citrus-pest-recognition/README.md`；`.agent/SPECIFICATION.md`；`README.md`；`AGENTS.md`
- **commit**：`bf150b2`

---

## 2026-09-24 22:15 ── Antigravity

- **範圍**：內容
- **摘要**：補充消融實驗報告 §2.4 專有名詞與指標定義（PREP Rate、Faithfulness、Context Precision/Recall 等）及 §2.5~2.6 裁判模型 (Qwen2.5-7B @ T=0.0) 配置與 NLI 語意審計評分流程。兩支關卡腳本皆 PASS
- **影響檔案**：citrus-pest-recognition/system_testing/20260924_citrus_rag_ablation_study.md
- **commit**：d5b41fc

---

## 2026-09-24 22:08 ── Antigravity

- **範圍**：內容
- **摘要**：校正消融實驗報告 §2.2 與 §3.3 之 40 題病蟲害分類與逐題清單，精確對齊黃金考卷之 4 大病害、4 大害蟲與栽培用藥主題。兩支關卡腳本皆 PASS
- **影響檔案**：citrus-pest-recognition/system_testing/20260924_citrus_rag_ablation_study.md
- **commit**：4af6f9

---

## 2026-09-24 21:55 ── Antigravity

- **範圍**：內容
- **摘要**：新增柑橘病蟲害端側 RAG 五階段累加式消融實驗報告（Samsung Galaxy A33 5G 實機 40 題評測數據，涵蓋知識解耦、自適應提權、SFT 農業模型微調與端側規則護欄之全量 NLI 審計指標），同步更新章導覽索引。兩支關卡腳本皆 PASS
- **影響檔案**：citrus-pest-recognition/system_testing/20260924_citrus_rag_ablation_study.md、citrus-pest-recognition/README.md
- **commit**：6ed6e97

---

## 2026-09-15 18:07 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指名，把 2026-09-15 週會決議同步進〈柑橘病蟲害辨識階段性進度週報（2026-09-13）〉與 `SUMMARY.md`：模型部分停止開發、「即時辨識」納入未來功能、最終交付 v13 模型與 v5.7 資料集。週報摘要加一條決議；§3.3 改名「週會決議與仍待決定」，原「App 是否依裝置等級開放即時辨識」改為「即時辨識：納入未來功能」並列重開時的前置；表 6-1 模型端、部署端補上決議；表 6-3 的 `Scale_Insect` 框一致性與模型精度標為「不執行」，App 分級一列改為「即時辨識（未來功能）」，GPU＋640 改為隨即時辨識重開時再登記；§6.4 下一步改為定版、拍照模式延遲上限、即時辨識未來功能三項；§7 結論 1、3、4 補上決議。`SUMMARY.md` 從週報同步 §1 全案現況、表格與 §6 還開著的問題，並更新日期。數字未變動。兩支關卡腳本皆 PASS
- **影響檔案**：`citrus-pest-recognition/detection_model/20260913_weekly_report.md`、`SUMMARY.md`
- **commit**：`3054fba`

---

## 2026-09-15 01:20 — Claude Code

- **範圍**：內容
- **摘要**：依使用者決定，交付模型定代號 v13。查明版本號是全案共用的流水號、不是「資料集＋模型尺度」（v11 與 v11.5 都是 v5.6＋nano；v12 至 v12.3 是部署線工作），run 名格式為「{資料集}_{訓練版本}」，因此 09-13 起交付的權重（run `v5.7_v11_5`，v11.5 訓練碼＋v5.7 資料集）原本沒有自己的版本號，前一筆寫成「v11.5（v5.7 資料集）」。v13 只當別名：訓練輸出、run 名與檔名都不改。訓練評估報告標題改為〈柑橘病蟲害 YOLO26-nano-P2 v13 訓練評估與交付報告〉，檔名不變，各篇連結文字同步；表內「v11.5 對照臂」「v5.7 資料集（對照臂）」等欄名改為 v13，外部影像臂寫作「v13 外部影像臂」；各篇資訊區塊的更新說明補上代號。數字未變動。兩支關卡腳本皆 PASS
- **影響檔案**：`SUMMARY.md`；`citrus-pest-recognition/README.md`；`detection_model/` 下 `20260913_weekly_report.md`、`20260913_yolo26n_p2_training_report.md`；`system_testing/` 下 `yolo26n_p2_dimensity8300_benchmark.md`、`yolo26n_p2_snapdragon8gen2_benchmark.md`、`yolo26n_p2_three_platforms_benchmark.md`、`yolo26n_p2_realtime_gate_benchmark.md`；`dataset_analysis/yolo26_v5-7_dataset_stats.md`
- **commit**：`3231877`

---

## 2026-09-15 00:45 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指示（處理程式碼庫 `OneLeaf-dx/detection` 2026-09-14 勘誤清單所列各篇），以原始輸出核對後更正 2026-09 的 YOLO 報告。一、交付模型命名：模型是 v11.5、v5.7 是資料集，改寫為「v11.5（v5.7 資料集）」；訓練評估報告標題改為〈柑橘病蟲害 YOLO26-nano-P2 v5.7 資料集訓練評估與交付報告〉，檔名不變，各篇連結文字同步。二、行動端 mAP50 原把同一解析度的 end2end 開與關填成同一個值，依匯出驗證逐變體更正（320 開 0.78012；416、512、640 關 0.81482、0.82528、0.82603），匯出參數報告表 3-3 拆成兩欄。三、因此天璣 8300 階段 2 原本漏量了精度最高的 `fp32@416`（end2end 關），已依原規則補量（量測前登記，程式碼庫 `f2f76d3`），最後 3 段最差 42.63 ms，未通過，結論不變；天璣 8300 報告新增逐段表 3-4（原表 3-4、3-5 順延），三平台、Snapdragon 8 Gen 2 報告與 `SUMMARY.md` 同步。四、訓練評估報告表 3-7：兩臂最佳輪次 44、48 更正為 53、47，TP／FP／FN 與 Detection Jaccard 依混淆矩陣以與 v5.6 資料集那一欄相同的算法重算（675／118／135、0.72737；678／152／132、0.70478）。五、資料集報告：框數相同的 15 張中位 IoU 0.872 更正為同一統計量的 0.829；重標組成改為 18 張併框、38 張重畫座標；分組一致性改為未變動 13 張 0.849、有變動 7 張 0.749；`Thrips_Damage` ±2SE 0.082 更正為 0.083。兩支關卡腳本皆 PASS
- **影響檔案**：`SUMMARY.md`；`citrus-pest-recognition/README.md`；`detection_model/` 下 `20260913_weekly_report.md`、`20260913_yolo26n_p2_training_report.md`；`system_testing/` 下 `yolo26n_p2_dimensity8300_benchmark.md`、`yolo26n_p2_snapdragon8gen2_benchmark.md`、`yolo26n_p2_three_platforms_benchmark.md`、`yolo26n_p2_realtime_gate_benchmark.md`、`yolo26n_p2_export_params_benchmark.md`；`dataset_analysis/yolo26_v5-7_dataset_stats.md`
- **commit**：`771efc5`

---

## 2026-09-14 15:39 — Claude Code

- **範圍**：內容
- **摘要**：依使用者指名，改寫〈柑橘病蟲害辨識階段性進度週報（2026-09-13）〉。這篇週報在 09-13 18:17 寫成，比 09-13 晚間兩台高階裝置的量測早，和程式碼庫 `OneLeaf-dx/detection` 為同一場週會（09-15）寫的最終版週報 `docs/v12.3_report_weekly_progress.md` 不一致：本庫仍寫「即時辨識不採用」「高階裝置是否加測尚未決定」。改寫內容如下。資訊區塊加註更新日期與對應文件。摘要改為回答七個問題，新增「部署線從不採用變成分裝置」一條，核心結果表加兩台高階裝置。§2.2 表 2-1 加高階裝置判準的登記時間。§3 拆為 Snapdragon 662（原文保留）、高階裝置（新增表 3-1，只引用結論，完整數據連回天璣 8300、Snapdragon 8 Gen 2 與三平台三篇實測報告）、仍待決定。表 6-1 部署端改為分裝置；表 6-2 加「只憑短時間量測下即時辨識結論」；表 6-3 把「結論只成立於一台裝置」換成「App 是否依裝置等級開放即時辨識」，並新增 GPU＋640 與 Zenfone 10 CPU 頻率上限兩列；§6.4 加 App 分級決策。§7 結論 1 改為分裝置，產出報告從三篇增為五篇，未涵蓋改為中階裝置界線與 GPU 持續負載。135 個數字逐一比對來源都找得到。本週（09-14 起）程式碼庫尚無新進度，不另開新週報。`SUMMARY.md` 從本週報摘錄的 §1 結論、全案現況表與 §6 還開著的問題同步更新，並移除兩條已不需要的加註。兩份檔案經 DreamOver9183 審閱核准
- **影響檔案**：`citrus-pest-recognition/detection_model/20260913_weekly_report.md`、`SUMMARY.md`
- **commit**：`c2a4135`
