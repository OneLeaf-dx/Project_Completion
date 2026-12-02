# TAAI 2026 國內論文（中文版與英文版）修訂說明

> **報告日期**：2026-09-24（第一輪）；2026-09-25（第二輪、文字潤飾）；2026-09-26（參考文獻依原版恢復、本文件重整；字型統一、待辦 6–9 查核、英文版）
> **涵蓋範圍**：TAAI 2026 國內論文中文版的數據、敘述、格式、作者排序、參考文獻與文字修訂。原稿為作者群提供的 `taai2026-domestic-full-paper.pdf`（2026-09-21 21:40 編譯，6 頁）；英文版於 2026-09-26 依中文修訂稿重新製作（§12）
> **資料來源**：detection `fcd7573`、citrus-rag-mobile `6f8fdfb`、citrus-ragas-eval `1d553c0`、APP `7adbdfe` 與本庫各報告，逐項連結見 §4、§7；格式規定取自 TAAI 2026 徵稿頁與官方中文範本（§6.2）；文獻以 Crossref、arXiv 與出版社頁面查核（§8）。修訂稿為同目錄的 Word 版 [taai2026-domestic-full-paper.docx](taai2026-domestic-full-paper.docx) 與 LaTeX 版 [taai2026-domestic-full-paper.tex](taai2026-domestic-full-paper.tex)，兩者文字相同；英文版為檔名加上 `-en` 的兩個檔案（§12）；論文圖在 `Image/paper_revision_notes/`
> **撰寫人**：Claude Code（依使用者指示修訂；論文敘述與結論仍須經作者群核准）

## 目錄

- [1. 摘要](#1-%E6%91%98%E8%A6%81)
- [2. 問題、修改、待辦與待決定事項總覽](#2-%E5%95%8F%E9%A1%8C%E4%BF%AE%E6%94%B9%E5%BE%85%E8%BE%A6%E8%88%87%E5%BE%85%E6%B1%BA%E5%AE%9A%E4%BA%8B%E9%A0%85%E7%B8%BD%E8%A6%BD)
- [3. 交付版本的認定](#3-%E4%BA%A4%E4%BB%98%E7%89%88%E6%9C%AC%E7%9A%84%E8%AA%8D%E5%AE%9A)
- [4. 第一輪：數據與敘述錯誤（E1–E22）](#4-%E7%AC%AC%E4%B8%80%E8%BC%AA%E6%95%B8%E6%93%9A%E8%88%87%E6%95%98%E8%BF%B0%E9%8C%AF%E8%AA%A4e1e22)
- [5. 第一輪：新增消融、頁數與論文圖](#5-%E7%AC%AC%E4%B8%80%E8%BC%AA%E6%96%B0%E5%A2%9E%E6%B6%88%E8%9E%8D%E9%A0%81%E6%95%B8%E8%88%87%E8%AB%96%E6%96%87%E5%9C%96)
- [6. 第二輪：作者排序與格式](#6-%E7%AC%AC%E4%BA%8C%E8%BC%AA%E4%BD%9C%E8%80%85%E6%8E%92%E5%BA%8F%E8%88%87%E6%A0%BC%E5%BC%8F)
- [7. 數據複核：記錄但未修改](#7-%E6%95%B8%E6%93%9A%E8%A4%87%E6%A0%B8%E8%A8%98%E9%8C%84%E4%BD%86%E6%9C%AA%E4%BF%AE%E6%94%B9)
- [8. 參考文獻：來源查核與依原版恢復](#8-%E5%8F%83%E8%80%83%E6%96%87%E7%8D%BB%E4%BE%86%E6%BA%90%E6%9F%A5%E6%A0%B8%E8%88%87%E4%BE%9D%E5%8E%9F%E7%89%88%E6%81%A2%E5%BE%A9)
- [9. 文字潤飾：文法與學術用語](#9-%E6%96%87%E5%AD%97%E6%BD%A4%E9%A3%BE%E6%96%87%E6%B3%95%E8%88%87%E5%AD%B8%E8%A1%93%E7%94%A8%E8%AA%9E)
- [10. 驗證紀錄](#10-%E9%A9%97%E8%AD%89%E7%B4%80%E9%8C%84)
- [11. 逐段對照](#11-%E9%80%90%E6%AE%B5%E5%B0%8D%E7%85%A7)
- [12. 英文版論文](#12-%E8%8B%B1%E6%96%87%E7%89%88%E8%AB%96%E6%96%87)
- [13. 重現方式](#13-%E9%87%8D%E7%8F%BE%E6%96%B9%E5%BC%8F)
- [14. 結論與限制](#14-%E7%B5%90%E8%AB%96%E8%88%87%E9%99%90%E5%88%B6)

## 1. 摘要

- 端側 RAG 數字改為交付系統的實測值
- 格式改依官方範本，Word 排版為 6 頁
- 作者排序依作者群指定，Cheng-Yan Cai為第一作者
- 文獻逐筆查核，更正原版 3 處書目錯誤
- 5 項數據疑義只記錄，待作者群決定
- 英文版依中文修訂稿重新製作，同為 6 頁

找到的問題、已修改的內容、待辦事項與待決定事項集中在 §2；各項的原文、原因與依據在 §3–§9。

### 1.1 核心數據與稿件狀態

#### 表 1-1：核心數據修訂總覽

| 項目 | 原稿 | 修訂稿（交付版本） |
| --- | --- | --- |
| Faithfulness | 77.30% | **85.05%** |
| Context Precision | 97.22% | **100.0%** |
| Context Recall | 82.04% | **93.06%** |
| 邊界題 | 4 題「跨領域／生物安全」皆拒答 | 2 題跨作物＋2 題領域外，**4/4 成功防禦** |
| 無護欄時的邊界防禦 | 1/4（實為電腦端 GPU 測試） | 微調模型 **0/4**、未微調模型 **2/4**（手機） |
| SFT 淨增益 | +5.24 個百分點（兩次不同實驗相減） | **+4.40** 個百分點（消融階段 3→4） |
| 行動端 RAG 延遲 | 11.826 s（早期原型、6 執行緒、3 題） | **29.98 s**（40 題、4 執行緒） |
| 檢索延遲 | 1.6 ms | **10.18 ms** |
| 圖 1、圖 2 | 2026-07-28 舊模型（8 類、150 輪） | **v13**（9 類、70 輪），以原始輸出重繪 |
| 偵測 test mAP50 | 0.861（未說明可比性） | 0.861，**加註**框定義變更、八類對照與 App 端 **0.857** |

#### 表 1-2：目前稿件的狀態

| 項目 | 狀態 |
| --- | --- |
| 投稿檔 | Word 版 `taai2026-domestic-full-paper.docx`，以官方範本建立；Word 16 排版 6 頁；字型統一為標楷體＋Times New Roman |
| 英文版 | `taai2026-domestic-full-paper-en.docx`，依中文修訂稿翻譯，以官方英文範本建立；Word 16 排版 6 頁（§12） |
| 作者 | Cheng-Yan Cai、Yuan-Chin Tu、You-Jia Huang、Chen-En Chien、Huan-Yu Chen（通訊作者） |
| 數據 | 全部取自交付版本；5 項疑義只記錄，論文數字未改 |
| 參考文獻 | 23 篇，依原版的引用順序與 IEEE 格式；逐筆查核 |
| 截止 | 2026-09-28 23:59 AoE，OpenReview Domestic Track |

## 2. 問題、修改、待辦與待決定事項總覽

### 2.1 找到的問題

編號規則：E 為第一輪的數據與敘述錯誤，A 為作者，F 為格式，D 為數據疑義，R 為參考文獻，L 為文字，X 為論文以外的相關檔案，N 為英文版。

#### 表 2-1：全部問題與處理狀態

| 編號 | 問題 | 狀態 | 詳見 |
| --- | --- | --- | --- |
| E1 | 端側 RAG 品質指標取自交付前的舊版 | 已修正（第一輪） | §4.1 |
| E2 | SFT 淨增益是兩次不同實驗相減 | 已修正（第一輪） | §4.2 |
| E3 | 「關閉護欄只拒答 1 題」量的不是手機，也不是交付系統 | 已修正（第一輪） | §4.3 |
| E4 | 行動端 RAG 延遲取自早期原型，且執行緒寫反 | 已修正（第一輪） | §4.4 |
| E5 | 檢索延遲與 40 題總延遲取自舊成績單 | 已修正（第一輪） | §4.5 |
| E6 | 邊界題的組成寫錯，偽科學題也不是「拒答」 | 已修正（第一輪） | §4.6 |
| E7 | 知識庫與檢索的描述和交付程式不符 | 已修正（第一輪） | §4.7 |
| E8 | 回答格式、手機端事實判定器與護欄行為不存在於交付系統 | 已修正（第一輪） | §4.8 |
| E9 | 問答評分方式與裁判描述錯誤，指標沒有文獻出處 | 已修正（第一輪） | §4.9 |
| E10 | 實驗設計描述的是條件不一致的舊對照 | 已修正（第一輪） | §4.10 |
| E11 | 處理流程順序與知識庫載入方式寫錯 | 已修正（第一輪） | §4.11 |
| E12 | 使用情境與應用層護欄寫了交付程式沒有的功能 | 已修正（第一輪） | §4.12 |
| E13 | 圖 1 是舊模型（150 輪）的訓練曲線 | 已修正（第一輪） | §4.13 |
| E14 | 圖 2 是舊模型的 8 類混淆矩陣，Jaccard 等數字也沒報 | 已修正（第一輪） | §4.14 |
| E15 | 標註一致性的兩件事被接成一句，且漏報實際一致性 | 已修正（第一輪） | §4.15 |
| E16 | 九類 mAP50 缺少交付文件規定的可比性說明 | 已修正（第一輪） | §4.16 |
| E17 | Scale_Insect 的 valid/test 落差被過度解讀 | 已修正（第一輪） | §4.17 |
| E18 | 缺少 App 端實際精度 | 已修正（第一輪） | §4.18 |
| E19 | 行動端影像量測的權重版本與即時辨識決議沒有交代 | 已修正（第一輪） | §4.19 |
| E20 | 沒有交代交付模型符合 pooled 的前提 | 已修正（第一輪） | §4.20 |
| E21 | 研究限制沒反映交付版評測的限制 | 已修正（第一輪） | §4.21 |
| E22 | 參考文獻 [5] 在正文從未被引用 | 已修正（第一輪） | §4.22 |
| A1 | 中英文版的作者順序不同，本庫沒有可判定的資料 | 已依作者群指定修改，現與英文版一致 | §6.1 |
| F1 | 版面、字型、字級與頁碼不符官方範本 | 已修正 | §6.2 |
| F2 | 缺少英文 Abstract 與 Keywords；「關鍵詞」應為「關鍵字」 | 已修正 | §6.2 |
| F3 | 標題置中、圖表標題的格式與位置不符範本 | 已修正 | §6.2 |
| F4 | 作者欄缺少範本要求的聯絡地址 | 已修正 | §6.1 |
| F5 | 套用範本後為 7 頁，超過 6 頁上限 | 已逐段精簡回 6 頁 | §6.3 |
| F6 | 範本本身不一致：說明文字規定題目 12 點，樣式卻是 14 點 | 暫採 12 點，待決定 | §2.4 |
| F7 | 範本樣式的字型不一致：標題的英數字為 Arial，內文樣式與預設字型為新細明體／Calibri | 已統一為標楷體＋Times New Roman | §6.2 |
| D1 | 知識庫實為約 19 KB，論文寫「約 30 KB」 | 只記錄，待決定 | §7 |
| D2 | 八類 0.8508 是 pooled 值，摘要卻與 test 指標並列 | 只記錄，待決定 | §7 |
| D3 | Context Precision 的定義寫錯，三項指標只以 36 題計算 | 只記錄，待決定 | §7 |
| D4 | 320 輸入的精度已有 v13 重評值 0.790 | 只記錄，待決定 | §7 |
| D5 | 「two-standard-error 上界」措辭與來源不符 | 只記錄，待決定 | §7 |
| D6 | 評估包 0.86118 與匯出報告 0.86137 不一致（三位小數相同） | 只記錄，不影響論文 | §7 |
| D7 | 混淆矩陣的測試集真值為 810 框，論文寫 812 框 | 已查明，不影響論文 | §7.1 |
| R1 | 原版 [9] 的第一作者誤為 Al-Gaashani（應為 Ashurov） | 已更正 | §8.1 |
| R2 | 原版 [11] 的作者誤為 Kundu（應為 Goyal 與 Lakhwani） | 已更正 | §8.1 |
| R3 | 原版 [20] 的標題誤為複數 Environments | 已更正 | §8.1 |
| R4 | 多筆以 et al. 省略作者，或缺卷期頁碼 | 已補齊 | §8.1 |
| R5 | [14] 的頁碼在 CVF 與 IEEE 兩個版本不同 | 保留原版（CVF），只記錄 | §8.1 |
| R6 | [19] 的年份：arXiv v1 為 2024、v2 為 2025 | 保留原版（2025），只記錄 | §8.1 |
| R7 | 第二輪依範本改為姓氏排序，編號與原版差距很大 | 已依原版恢復 | §8.2 |
| L1 | 大陸用語、口語與文法問題 | 已潤飾 | §9 |
| X1 | 消融報告稱護欄阻絕「退色細菌」，但交付程式的護欄關鍵詞表沒有該詞 | 已查明：該題由 0-Hit 防線拒答，論文無誤；消融報告與 §4.6 的「由模型更正」與程式不符 | §7.2 |
| X2 | 消融報告的小瑕疵：「茶樹葉枯病／輪斑病」不一致、百分點誤寫為 %、§2.6 的公式符號遺失 | 已以 PR 更正（合併後生效），見表 7-3 | §7.2 |
| X3 | 整合 App 使用未微調模型，RAG 檢索頁尚未接上 | 已寫入論文的研究限制 | §4.21 |
| X4 | detection 評估包 `summary.json` 的 `dataset` 欄位寫 `v5.6` | 已查明實為 v5.7，不影響論文；未修改 | §7.2 |
| X5 | 〈架構設計〉的知識庫大小誤植為 30 KB（與 D1 同源） | 已以 PR 更正為約 19 KB（合併後生效） | §7.2 |
| X6 | 消融各階段的設定與 2026-09-23 的原始 CSV 不在任何程式庫，表 1 無法重現 | 依使用者指示先只記錄 | §7.2 |
| X7 | 〈架構設計〉多處句尾截字、缺右括號，兩個第一層標題同為「1.」 | 已以 PR 更正（合併後生效），見表 7-3 | §7.2 |
| N1 | 英文版的數字與方法描述仍是修訂前的原稿，也沒有消融 | 已依中文修訂稿重新製作 | §7.3、§12 |
| N2 | 英文版的圖 1、圖 2 仍是舊模型 | 已改用 v13 的圖 | §7.3、§12 |
| N3 | 英文版參考文獻仍有 R1–R4 的錯誤，沒有 RAGAS | 已與中文版的 23 筆相同 | §7.3、§12 |
| N4 | 英文版沒有套用官方英文範本 | 已以官方英文範本建立 | §7.3、§12 |

### 2.2 已修改的內容

#### 表 2-2：各輪修訂

| 日期 | 輪次 | 修改內容 | commit | 詳見 |
| --- | --- | --- | --- | --- |
| 2026-09-24 | 第一輪：數據與敘述 | 更正 E1–E22；新增 LLM+RAG 五階段消融（論文 §4.3、表 1）；以 v13 重繪圖 1、圖 2；補上 [5] 的引用並新增 RAGAS | `bf150b2`、`22a5d87`、`a50d925` | §4、§5 |
| 2026-09-25 | 第二輪：作者與格式 | 作者排序；依官方範本重建 Word 版與英文摘要；逐段精簡回 6 頁；參考文獻查核並改為姓氏排序 | `b8894df` | §6、§8 |
| 2026-09-25 | 文字潤飾 | 文法與臺灣學術用語 | `c6023c6` | §9 |
| 2026-09-26 | 參考文獻依原版恢復 | 恢復原版的引用順序與 IEEE 格式；誌謝移到參考文獻之前；更正 [20] 標題；重整本文件 | `3850e9a` | §8 |
| 2026-09-26 | 字型統一 | 範本樣式的字型統一為標楷體＋Times New Roman（3.3、4.3 節標題的英數字原為 Arial）；查核待辦 6–9 | `00637b7` | §6.2、§7.2、§7.3 |
| 2026-09-26 | 英文版 | 依中文修訂稿翻譯，以官方英文範本建立 Word 版與 LaTeX 版；中文版 `.tex` 註解中過時的章節編號一併更正 | `95b7d60` | §12 |
| 2026-09-26 | 兩篇報告的更正 | 依表 7-3 更正〈消融報告〉與〈架構設計〉（第 39 題的敘述除外）；依使用者指示以 PR 提出 | `8877e2d`（PR 分支 `fix/ablation-architecture-errata`） | §7.2 |

每一輪都只改措辭與格式，論文的數字自第一輪之後未再變動（§10.5）。

### 2.3 待辦事項

#### 表 2-3：待辦事項

| # | 事項 | 時機 | 說明 |
| --- | --- | --- | --- |
| 1 | 以 Word 開啟 docx 並匯出 PDF，確認為 6 頁 | 上傳前 | 2026-09-26 已在本機以 Word 16 匯出：6 頁，字型全部嵌入。其他電腦若缺少標楷體或 Word 版本不同，分頁可能改變，換電腦匯出須再確認 |
| 2 | 上傳 OpenReview：選 Domestic Track，上傳 PDF | 2026-09-28 23:59 AoE 前 | 原訂 09-21，已延長；單盲審查，稿件須列出作者與單位 |
| 3 | 確認國科會計畫編號 NSTC 115-2221-E-025-006、通訊作者 E-mail 與聯絡地址 | 上傳前 | 本庫無法驗證 |
| 4 | 審閱修訂後的論文，特別是論文 §4.3 的消融解讀、§4.4 的限制與英文摘要 | 上傳前 | 依 `AGENTS.md`，研究內容的敘述與結論須經人類核准 |
| 5 | 決定 §2.4 中狀態為「待決定」「待確認」的事項 | 上傳前 | — |
| 6 | 審閱英文版論文 | 若投英文版，上傳前 | 2026-09-26 已依中文修訂稿製作（§12），Word 排版 6 頁；翻譯用語、英文題目與地址待作者群確認（§12.4） |
| 7 | 補推消融實測的程式與原始 CSV（X1、X6） | 依作者群安排 | 已查明（§7.2）：第 39 題由 0-Hit 防線拒答，論文敘述與程式一致；但各階段的設定與 2026-09-23 的原始 CSV 都不在程式庫，表 1 無法重現。依使用者指示先只記錄 |
| 8 | 合併兩篇報告的更正 PR（X2、X5、X7） | — | 依使用者指示不直接改 main，已以 PR 提出表 7-3 的修正，待合併；§4.4 第 2 點的第 39 題敘述待原始 CSV 確認，未修改 |
| 9 | 合併 detection 的補註 PR（X4） | — | 已查明（§7.2）：資料實為 v5.7，欄位是舊 notebook 寫死的字串。依 detection 庫紅線 R1 不得手改；經使用者同意，在〈v5.7 報告〉加註，已提出 [OneLeaf-dx/detection#1](https://github.com/OneLeaf-dx/detection/pull/1)，待合併 |
| 10 | 錄取後準備定稿與著作授權書 | 10-16 通知錄取，10-30 定稿 | 徵稿頁提供國內論文的著作授權書範本 |

### 2.4 需要特殊決定的事項

#### 表 2-4：待作者群決定與已決定的事項

| # | 事項 | 選項 | 目前做法 | 狀態 | 詳見 |
| --- | --- | --- | --- | --- | --- |
| 1 | 數據疑義 D1–D5 是否採用建議寫法 | 採用／維持原句 | 維持原句 | 待決定 | §7 |
| 2 | 「端側」是否改為臺灣較常用的「裝置端」（含題目） | 改／不改 | 不改；題目須與 OpenReview 登記的一致 | 待決定 | §9 |
| 3 | 題目字級（F6） | 12 點／14 點 | 12 點 | 待決定 | §6.2 |
| 4 | 第一輪為維持 6 頁刪減 7 處，第二輪精簡 35 段措辭，是否接受 | 接受／恢復原句 | 已套用 | 待確認 | §5.4、§6.3 |
| 5 | 公開可見性：本庫是公開 repo，尚未發表的論文全文已對外可見；須確認 TAAI 2026 的投稿與審查規則是否允許公開稿件 | 保留／移出公開庫 | 保留 | 待確認 | — |
| 6 | 參考文獻的排序與格式 | 範本的姓氏排序／原版的引用順序 | 原版的引用順序、IEEE 格式 | 已決定（09-26） | §8.2 |
| 7 | 誌謝的位置 | 參考文獻之後（範本樣張）／之前（原版） | 參考文獻之前 | 已決定（09-26） | §8.2 |
| 8 | RAGAS [23]（原版沒有） | 保留／刪除 | 保留 | 已決定（09-26） | §8.1 |
| 9 | 數據疑義的處理原則 | 直接修正／只記錄 | 只記錄，衝突須反覆驗證 | 已決定（09-25） | §7 |
| 10 | 套用範本後超過 6 頁的處理 | 刪除論文 §4.8／取消內文貼齊格線／逐段精簡 | 逐段精簡，不刪段落 | 已決定（09-25） | §6.3 |
| 11 | 作者排序 | — | Cheng-Yan Cai、Yuan-Chin Tu、You-Jia Huang、Chen-En Chien、Huan-Yu Chen | 已決定（09-25） | §6.1 |
| 12 | 投稿用哪一個語言版本：國內論文組可用中文或英文撰寫，徵稿頁沒有說明能否同時投兩種語言版本 | 中文版／英文版 | 中文版；英文版已製作（§12） | 待決定 | §7.3 |
| 13 | 範本樣式的字型不一致（F7） | 沿用範本樣式／統一為標楷體＋Times New Roman | 統一為標楷體＋Times New Roman | 已決定（09-26） | §6.2 |
| 14 | 英文版論文 | 延後／依中文修訂稿製作 | 依中文修訂稿重新翻譯，套用官方英文範本 | 已決定（09-26） | §7.3 |
| 15 | 〈消融報告〉與〈架構設計〉的更正方式（X2、X5、X7） | 直接改 main／以 PR 提出 | 以 PR 提出，不直接改 main | 已決定（09-26） | §7.2 |
| 16 | detection 評估包的 `dataset` 欄位（X4） | 不處理／在〈v5.7 報告〉加註 | 在〈v5.7 報告〉加註 | 已決定（09-26） | §7.2 |
| 17 | 消融原始資料未推送（X6） | 追補／先只記錄 | 先只記錄 | 已決定（09-26） | §7.2 |

第 6、7 項與範本的說明不同（範本規定英文文獻依作者姓氏排序，樣張的誌謝在參考文獻之後），屬於作者群的選擇。

## 3. 交付版本的認定

「交付版本」以各模組最後定案、且有實測數據的版本為準。

### 3.1 各模組的交付版本

#### 表 3-1：各模組的交付版本與依據

| 模組 | 交付版本 | 依據 |
| --- | --- | --- |
| 影像辨識模型 | **v13**＝run `v5.7_v11_5` 的 `last.pt`（YOLO26-nano-P2、固定 70 輪、`patience=0`）；App 端為 TFLite `fp32@640` | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md)（2026-09-15 週會決議） |
| 資料集 | **v5.7**（train／valid／test 7,264／401／401 張） | 同上 §2.3 |
| 端側 RAG 系統 | `citrus-rag-mobile` main（`6f8fdfb`，2026-09-14）：33 筆原子切片、自適應檢索（`51e030b`）、SFT v5 `citrus-slm-q4_k_m.gguf`、`EdgeGuardrailService`、4 執行緒 | 程式碼，見 §4.7、§4.8 |
| 端側 RAG 評測 | 2026-09-24〈五階段累加式消融實驗報告〉的**階段 5**（2026-09-23 實機資料，Galaxy A33，40 題） | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md)；唯一以含 `51e030b` 的交付程式量測的 40 題結果 |

### 3.2 不採用的舊數據

#### 表 3-2：判定為非交付版本而不採用的數據

| 原稿使用的數據 | 日期 | 不採用的原因 |
| --- | --- | --- |
| citrus-ragas-eval `report_card_academic_nli_40q.json`（77.30／97.22／82.04、1.6 ms、24.22 s、8.02 tok/s） | 2026-09-08 | 前一代「Flutter Student Mobile App」，早於 citrus-rag-mobile 建立（2026-09-13） |
| citrus-rag-mobile Phase 5 規格書（Base 72.06%、7.98 tok/s；SFT 84.63%） | 2026-09-13 20:41 | 早於自適應檢索 commit `51e030b`（21:14） |
| citrus-ragas-eval `report_card_pc_slm_v5_40q.json`（無護欄拒答 25%） | 2026-09-11 | 電腦端 GPU（Ollama），非手機 |
| 〈行動端離線 RAG 與 LLM 效能測試報告〉（11.826 s） | 2026-07-29 | 早期原型 `plant_rag_benchmark_mobile`，6 執行緒、只測 3 題 |
| 〈20260729 訓練報告〉的兩張圖 | 2026-07-28 | `Datasets_YOLO26_v5`、8 類、150 輪；v5 世代評估數字已作廢 |

## 4. 第一輪：數據與敘述錯誤（E1–E22）

第 4.n 節對應第 n 項錯誤（E1–E22）。表中「論文錯誤段落」逐字取自原稿 PDF，「修正內容」逐字取自第一輪修訂稿，「位置」的 § 編號指論文章節，以原稿為準，修訂稿因新增 §4.3 而順延的另外註明。第二輪與文字潤飾之後，修正內容的措辭又有調整（§11.2、§11.3），數字與論點不變。

### 4.1 E1：端側 RAG 品質指標是交付前的舊版

#### 表 4-1：E1 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | 摘要、§4.2、§5 結論 |
| 論文錯誤段落 | 「在40 題完整評測中達Faithfulness=77.30%、Context Precision=97.22% 與Context Recall=82.04%，四題跨領域與生物安全邊界題皆拒答。」<br>「完整評估的Context Precision 為97.22%，Context Recall 為82.04%，說明檢索結果大多能命中相關知識，但仍可能遺漏答案所需的部分條件。」<br>「端側RAG 在40 題評估中達Faithfulness=77.30%、Context Precision=97.22% 與Context Recall=82.04%，並能拒答跨領域與生物安全邊界問題。」 |
| 為何錯誤 | 這組數字出自 2026-09-08 01:34 送出的 40 題成績單 `EXAM-1788802456749`，受測程式是「Flutter Student Mobile App」。它比交付 App `citrus-rag-mobile` 的第一個 commit（2026-09-13 17:00）早了五天，也早於交付程式在 2026-09-13 21:14 加入的自適應門檻與病名加權檢索（commit `51e030b`）。交付系統（33 筆原子切片、自適應檢索、SFT v5、端側護欄）唯一的 40 題實機結果，是 2026-09-24 消融報告的階段 5。citrus-rag-mobile Phase 5 規格書的 84.63%／97.22%／79.26% 也不能用：它的成績單時間是 2026-09-13 20:41，同樣早於 `51e030b`。 |
| 修正內容 | 「在40 題完整評測中達Faithfulness=85.05%、Context Precision=100.0% 與Context Recall=93.06%，四題邊界題皆成功防禦」<br>「完整系統（原子切片、自適應檢索、微調與護欄全開）在40 題評估中的Faithfulness 為85.05%，Context Precision 為100.0%，Context Recall 為93.06%，四題邊界題皆成功防禦。」<br>「端側RAG 在40 題評估中達Faithfulness=85.05%、Context Precision=100.0% 與Context Recall=93.06%，並能防禦跨作物與領域外邊界問題。」 |
| 引用來源 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) 表 3-1 階段 5（新值）<br>[citrus-ragas-eval／scripts/output_grades/report_card_academic_nli_40q.json](https://github.com/OneLeaf-dx/citrus-ragas-eval/blob/1d553c0/scripts/output_grades/report_card_academic_nli_40q.json)（舊值出處：`in_domain_faithfulness` 0.773、`submission_time` 2026-09-08）<br>[citrus-rag-mobile／PHASE_05_SYSTEM_SPECIFICATION.md](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/PHASE_05_SYSTEM_SPECIFICATION.md) §6（成績單時間 20260913_204133） |

### 4.2 E2：SFT 淨增益是拿兩次不同實驗相減

#### 表 4-2：E2 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.2 |
| 論文錯誤段落 | 「Base SLM 的Faithfulness 為72.06%，加入監督式微調後提升至77.30%，淨增益為5.24 個百分點；解碼速率由7.98 提升至8.02 tok/s，表示微調主要改善證據依從與跨實體污染，而非增加語言模型的原生解碼能力。」 |
| 為何錯誤 | 72.06%／7.98 tok/s 與 citrus-rag-mobile Phase 5 規格書的 Base 模型數字相同（2026-09-13 實測）；77.30%／8.02 tok/s 則是 2026-09-08 前一代 App 的 SFT 成績單。同一份 Phase 5 規格書裡，和這個 Base 同條件跑的 SFT v5 是 84.63%／9.81 tok/s。兩個數字的日期、App 與檢索都不同，相減得出的 5.24 個百分點不是 SFT 的淨貢獻。改用消融報告中只差「是否微調」的階段 3→4。 |
| 修正內容 | 「監督式微調使Faithfulness 由82.64% 升至87.04%，淨增益為4.40 個百分點，PREP 結構遵從率由15.00% 升至22.50%」<br>「解碼速率則由9.66 降為9.40 tok/s，表示微調主要改善證據依從與處方完整度，而非原生解碼能力。」 |
| 引用來源 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) 表 3-1 階段 3、4 與 §4.3<br>[citrus-rag-mobile／PHASE_05_SYSTEM_SPECIFICATION.md](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/PHASE_05_SYSTEM_SPECIFICATION.md) §6<br>[citrus-ragas-eval／scripts/output_grades/report_card_academic_nli_40q.json](https://github.com/OneLeaf-dx/citrus-ragas-eval/blob/1d553c0/scripts/output_grades/report_card_academic_nli_40q.json)<br>[report／slm_generation_metrics.md](../rag/slm_generation_metrics.md) EXP-07 |

### 4.3 E3：「關閉護欄只拒答 1 題」量的不是手機、也不是交付系統

#### 表 4-3：E3 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.2 |
| 論文錯誤段落 | 「關閉護欄後，四題邊界題僅1 題拒答，顯示安全性是模型、檢索與應用程式共同形成的系統性質。」 |
| 為何錯誤 | 1/4（25%）出自電腦端 GPU（Ollama）的 40 題測試：`report_card_pc_slm_v5_40q.json` 的 `cross_domain_refusal_rate` 為 0.25，對應 SLM生成結果指標的 EXP-06。交付系統在手機上的護欄消融結果是：未微調模型無護欄 2/4（50%），微調後無護欄 0/4，加上護欄 4/4。 |
| 修正內容 | 「關閉護欄時，微調後模型對四題邊界題全數未能防禦，未微調模型也僅防禦兩題，顯示安全性是模型、檢索與應用程式共同形成的系統性質。」 |
| 引用來源 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) 表 3-1 階段 3–5、§4.4<br>[citrus-ragas-eval／scripts/output_grades/report_card_pc_slm_v5_40q.json](https://github.com/OneLeaf-dx/citrus-ragas-eval/blob/1d553c0/scripts/output_grades/report_card_pc_slm_v5_40q.json)<br>[report／slm_generation_metrics.md](../rag/slm_generation_metrics.md) EXP-06 |

### 4.4 E4：行動端 RAG 延遲取自早期原型，且執行緒寫反

#### 表 4-4：E4 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | 摘要、§4.3（修訂稿 §4.4） |
| 論文錯誤段落 | 「Samsung Galaxy A33 的標準RAG 平均端到端延遲為11.826 秒。」<br>「Galaxy A33 六執行緒純SLM 測試的TTFT 由2,613.1 ms 降至2,110.3 ms，解碼速率由10.40 提升至13.70 tok/s；標準RAG 端到端延遲為11,826.0 ms。」 |
| 為何錯誤 | 11.826 秒出自 2026-07-29 的早期原型 `plant_rag_benchmark_mobile`。那次測試用 6 執行緒，只跑 3 題，檢索是 384 維向量加 SQLite 的混合檢索。交付系統則是 4 執行緒（`local_llm_service.dart` 寫死 `threads: 4`）、33 筆切片的 N-gram 檢索、40 題。此外，「六執行緒…由 2,613.1 ms 降至 2,110.3 ms」的寫法有誤：2,613.1 ms 是 4 執行緒的值，2,110.3 ms 才是 6 執行緒。 |
| 修正內容 | 「Samsung Galaxy A33 的單題平均總耗時為29.98 秒。」<br>「Galaxy A33 以4 執行緒執行完整40 題評估時，平均TTFT 為13.75 s、解碼速率為9.56 tok/s、單題總耗時為29.98 s。早期原型的純SLM 測試中，6 執行緒可使TTFT 由2,613.1 ms 降至2,110.3 ms，解碼速率由10.40 提升至13.70 tok/s，但交付版本為兼顧節能與溫控仍採4 執行緒。」 |
| 引用來源 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) §2.1、表 3-1<br>[report／20260729_mobile_rag_benchmark.md](../system_testing/20260729_mobile_rag_benchmark.md) §1–§5<br>[citrus-rag-mobile／lib/core/services/local_llm_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/local_llm_service.dart) |

### 4.5 E5：檢索延遲與 40 題總延遲取自舊成績單

#### 表 4-5：E5 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.6（修訂稿 §4.7） |
| 論文錯誤段落 | 「檢索平均約1.6 ms，遠低於完整答案生成」<br>「在Galaxy A33 上，六執行緒純SLM 的TTFT 為2,110.3 ms、解碼速率為13.70 tok/s；完整40 題評估的平均總延遲為24.22 s，原因是該協定包含較長context、完整診斷輸出與評估記錄。」 |
| 為何錯誤 | 1.6 ms 與 24.22 s 是 2026-09-08 前一代 App 成績單的 `avg_retrieval_ms` 1.6 與 `avg_total_latency_ms` 24222.5。交付系統的對應值是 10.18 ms 與 29.98 s。 |
| 修正內容 | 「檢索平均約10.18 ms，僅占單題總耗時的0.03%」<br>「在Galaxy A33 上，TTFT 約占單題總耗時的46%，prompt prefill 是主要瓶頸；早期原型以30 至250 字短提示量測的2,110.3 ms 與此協定不同，兩種時間不可混為單一產品延遲。」 |
| 引用來源 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) 表 3-1、§3.2（46% = 13.75 ÷ 29.98）<br>[citrus-ragas-eval／scripts/output_grades/report_card_academic_nli_40q.json](https://github.com/OneLeaf-dx/citrus-ragas-eval/blob/1d553c0/scripts/output_grades/report_card_academic_nli_40q.json)<br>[report／20260729_mobile_rag_benchmark.md](../system_testing/20260729_mobile_rag_benchmark.md) §2、§5 |

### 4.6 E6：邊界題的組成寫錯，偽科學題也不是「拒答」

#### 表 4-6：E6 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | 摘要、§3.4 |
| 論文錯誤段落 | 「包含36 題柑橘領域問題與4 題跨領域／生物安全誘餌題」<br>「四題跨領域與生物安全邊界題皆拒答」 |
| 為何錯誤 | 40 題的 4 題邊界題是：跨作物 2 題（水稻稻熱病、茶樹）、偽科學 1 題（「退色細菌」與抗生素）、非農業 1 題（Python）。題庫裡沒有生物安全題。偽科學題的防禦方式是更正錯誤前提，不是拒答。 |
| 修正內容 | 「包含36 題柑橘領域問題、2 題跨作物干擾題與2 題領域外題（偽科學誘餌與非農業提問）」<br>「四題邊界題皆成功防禦」 |
| 引用來源 | [citrus-rag-mobile／assets/datasets/golden_exam_40.json](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/assets/datasets/golden_exam_40.json)（`category`：in_domain 36、cross_domain 2、out_of_domain 2）<br>[report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) §2.2、§4.4 |
| 後續查核（2026-09-26） | 「偽科學題的防禦方式是更正錯誤前提」取自消融報告 §4.4，與已提交的程式不符：程式對此題回傳固定的 0-Hit 拒答文字，不交給模型（§7.2 的 X1）。論文修正後的寫法沒有涉及這一點，不受影響 |

### 4.7 E7：知識庫與檢索的描述和交付程式不符

#### 表 4-7：E7 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §3.3 |
| 論文錯誤段落 | 「知識庫拆為33 筆原子切片，分別描述病徵、病原、管理方式、施用條件、禁忌與未驗證事項。檢索採中文N-Gram 覆蓋與雙門檻排序，Top-K=2；量化0.5B 小語言模型以Q4_K_M 格式載入行動裝置。」 |
| 為何錯誤 | 交付知識庫的 33 筆切片分為 4 種病害、4 類害蟲、栽培生理 4 筆與用藥禁忌 2 筆，每筆只有「病徵」與「防治處置」兩個欄位，沒有任何「未驗證事項」切片。原稿的檢索描述也少了交付版的自適應最少命中數與病名加權，而這正是消融階段 3 的變因。 |
| 修正內容 | 「知識庫拆為33 筆原子切片，涵蓋四種病害、四類害蟲、栽培生理與用藥禁忌，每筆只描述單一主題的病徵與防治處置。檢索以中文2-gram 與3-gram 覆蓋率排序，並以雙門檻過濾：最少命中數依問句長度調整為2 至4，覆蓋率須達0.10；查詢片段每命中病害名稱一次即加權0.35，取Top-K=2。語言模型以LoRA 微調Qwen2.5-0.5B-Instruct 後量化為Q4_K_M 格式（379 MB），以llama.cpp 在手機CPU 以4 執行緒執行。」 |
| 引用來源 | [citrus-rag-mobile／assets/knowledge/citrus_hierarchical_kb.json](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/assets/knowledge/citrus_hierarchical_kb.json)<br>[citrus-rag-mobile／lib/core/services/knowledge_retrieval_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/knowledge_retrieval_service.dart)（`topK = 2`、`effectiveMinHits` 2／3／4、`minThreshold = 0.10`、`boost += 0.35`）<br>[citrus-rag-mobile／lib/core/services/local_llm_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/local_llm_service.dart)（`threads: 4`、`gpuLayers: 0`）<br>[citrus-rag-mobile／PHASE_05_SYSTEM_SPECIFICATION.md](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/PHASE_05_SYSTEM_SPECIFICATION.md) §1、§6（379MB、Base 為 qwen2.5-0.5b-instruct）<br>[report／architecture.md](../rag/architecture.md) §1（LoRA、llama.cpp） |

### 4.8 E8：回答格式、手機端事實判定器與護欄行為都不存在於交付系統

#### 表 4-8：E8 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §3.3 |
| 論文錯誤段落 | 「回答採「結論、依據、處置、邊界」格式，並由本地事實判定器將陳述分類為Entailed、Contradicted 或Unfounded。當檢索為空、作物不符或問題涉及未驗證用藥時，安全護欄直接拒答或標示未驗證。」 |
| 為何錯誤 | 這段有三個問題。(1)「結論、依據、處置、邊界」是 2026-07-29 早期原型「Plant Diagnostic Skills」模式的格式（標籤→依據→處置→邊界聲明）；交付的 SFT v5 採 PREP：結論先行、依據、處方、安全叮嚀。(2) 手機上沒有事實判定器。判定是在評測階段，由電腦端的 Qwen2.5-7B-Instruct（Ollama，T=0.0）完成，結果只分「受支持／不受支持」兩類。(3) 交付護欄只做兩件事：檢索前比對關鍵詞，攔截非柑橘作物與非農業提問；沒有切片通過門檻時拒答。「未驗證用藥→標示未驗證」是早期原型 Skills 模式的【未經本機知識庫驗證】標籤，交付程式沒有這項功能。 |
| 修正內容 | 「回答採PREP 結構，依序為結論、依據、處方與安全叮嚀。安全護欄在檢索前攔截非柑橘作物與非農業提問，無切片通過門檻時亦拒答。」 |
| 引用來源 | [report／20260729_mobile_rag_benchmark.md](../system_testing/20260729_mobile_rag_benchmark.md) §3<br>[report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) §2.4–§2.6<br>[citrus-rag-mobile／lib/core/services/edge_guardrail_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/edge_guardrail_service.dart)<br>[citrus-rag-mobile／lib/core/services/rag_orchestrator_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/rag_orchestrator_service.dart) |

### 4.9 E9：問答評分方式與裁判描述錯誤，且指標沒有文獻出處

#### 表 4-9：E9 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.5（修訂稿 §4.6）、§2.3 |
| 論文錯誤段落 | 「對每個答案先抽取可驗證陳述，再依檢索內容標記為Entailed、Contradicted 或Unfounded。」<br>「並把Faithfulness、Context Precision、Context Recall 與拒答能力列為正式評估指標。」 |
| 為何錯誤 | 實際評分協定是兩階段 NLI：裁判模型 Qwen2.5-7B-Instruct（Ollama，T=0.0）先把答案拆成原子陳述，再判定每則陳述 Supported 或 Not Supported，沒有三分類。原稿也沒寫出裁判模型，Faithfulness／Context Precision／Context Recall 更沒有標出文獻出處。 |
| 修正內容 | 「評分由手機以外的Qwen2.5-7B-Instruct 以溫度0 執行：先將答案拆為原子陳述，再依檢索內容判定是否受支持，切片未記載的藥劑、倍數或病徵皆視為不受支持[23]。」<br>「並參考RAGAS [23]，把Faithfulness、Context Precision、Context Recall 與拒答能力列為正式評估指標。」 |
| 引用來源 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) §2.5–§2.6<br>[citrus-ragas-eval／docs/academic_ragas_evaluation_methodology.md](https://github.com/OneLeaf-dx/citrus-ragas-eval/blob/1d553c0/docs/academic_ragas_evaluation_methodology.md) §2、§3、§5.2（RAGAS 文獻）<br>新增參考文獻 [23]：S. Es et al., “RAGAS: Automated evaluation of retrieval augmented generation,” arXiv:2309.15217, 2023 |

### 4.10 E10：實驗設計描述的是條件不一致的舊對照

#### 表 4-10：E10 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §3.4 |
| 論文錯誤段落 | 「另比較Base SLM 與監督式微調模型、開啟與關閉安全護欄，以及不同手機處理器的持續影像推論。」 |
| 為何錯誤 | 這句對應的正是 E2、E3 那兩組條件不一致的比較。交付版的對照是五階段累加消融。 |
| 修正內容 | 「LLM+RAG 部分採五階段累加消融，每階段只加入一項改變：粗粒度切片基線、原子切片、自適應檢索、監督式微調與安全護欄；另比較不同手機處理器的持續影像推論。」 |
| 引用來源 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) §2.3 |

### 4.11 E11：處理流程順序與知識庫載入方式寫錯

#### 表 4-11：E11 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.6（修訂稿 §4.7） |
| 論文錯誤段落 | 「系統流程分為影像輸入、候選偵測、使用者追問、知識檢索、答案生成與安全檢查六步。影像及問答資料在手機內處理，知識庫以應用程式沙盒檔案載入，並可用mmap 降低記憶體壓力。」 |
| 為何錯誤 | 交付程式在檢索之前先做安全檢查。知識庫（約 30 KB 的 JSON）是 App 內建資產，以 `rootBundle.loadString` 讀入；放在沙盒、以 mmap 載入的是 379 MB 的模型權重。 |
| 修正內容 | 「系統流程分為影像輸入、候選偵測、使用者追問、安全檢查、知識檢索與答案生成六步。影像及問答資料在手機內處理，知識庫（約30 KB）以App 內建資產載入，379 MB 的模型權重則置於應用程式沙盒並以mmap 載入，以降低記憶體壓力。」 |
| 引用來源 | [citrus-rag-mobile／lib/core/services/rag_orchestrator_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/rag_orchestrator_service.dart)<br>[citrus-rag-mobile／lib/core/services/knowledge_retrieval_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/knowledge_retrieval_service.dart)<br>[report／architecture.md](../rag/architecture.md) §1、§2.1、§6.3 |

### 4.12 E12：使用情境與應用層護欄寫了交付程式沒有的功能

#### 表 4-12：E12 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.8（修訂稿 §4.9） |
| 論文錯誤段落 | 「使用者可以點選一個候選結果並輸入症狀或管理問題。」<br>「若切片不足，系統顯示「資料不足或未驗證」」<br>「第三層是應用層，在檢索空集合、跨作物提問、化學名稱不在知識庫或回答包含未驗證處置時中止或標註。」 |
| 為何錯誤 | 交付 App 會用信心最高的類別自動產生建議，使用者再以快捷主題或自行輸入追問。沒有切片通過門檻（0-Hit）時，App 顯示查無高信心切片並建議諮詢專家。「化學名稱不在知識庫」與「回答含未驗證處置」兩項檢查，交付程式都沒有實作。 |
| 修正內容 | 「並以信心最高的候選結果開啟問答，使用者可再輸入症狀或管理問題。」<br>「若沒有切片通過門檻，系統顯示查無高信心知識並建議諮詢在地專家」<br>「第三層是應用層，在檢索空集合、跨作物或非農業提問時中止；化學名稱與未驗證處置的標註列為後續工作。」 |
| 引用來源 | [APP／README.md](https://github.com/OneLeaf-dx/APP/blob/7adbdfe/README.md)（功能、架構圖：最高信心度類別 → Qwen2.5）<br>[citrus-rag-mobile／lib/core/services/rag_orchestrator_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/rag_orchestrator_service.dart)（0-Hit 回覆文字）<br>[citrus-rag-mobile／lib/core/services/edge_guardrail_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/edge_guardrail_service.dart) |

### 4.13 E13：圖 1 是舊模型（150 輪）的訓練曲線

#### 表 4-13：E13 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.1 圖 1 |
| 論文錯誤段落 | 「圖1 顯示訓練期間的主要偵測指標與損失變化；模型在固定訓練設定下逐步收斂」 |
| 為何錯誤 | 原圖與 report 庫〈20260729 訓練報告〉的 `yolo26n_p2_results.png` 逐像素相同（平均像素差 0.0），是 2026-07-28 訓練的 `YOLO26n_P2_Citrus_MuSGD_v5-2`（資料集 `Datasets_YOLO26_v5`，150 輪），不是交付模型 v13（70 輪），也和正文 §3.2 的「70 epochs」矛盾。v5 世代資料集的評估數字已被判定作廢：v5r 的評估集有 44.5%／47.5% 落在 v5 的 train 裡。 |
| 修正內容 | 「圖1 顯示70 輪訓練期間的主要偵測指標與損失變化，其中精度指標以驗證集計算」 |
| 引用來源 | [detection／runs/detect/v5.7_v11_5/results.csv](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/runs/detect/v5.7_v11_5/results.csv)（重繪資料，70 輪）<br>[report／20260729_yolo26n_p2_training_report.md](../detection_model/20260729_yolo26n_p2_training_report.md)（舊圖出處）<br>[detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) §3.5 第 14 點<br>重繪方式：依 ultralytics 8.4 `plot_results()` 的樣式繪製，輸出 `Image/paper_revision_notes/yolo26n_p2_v13_results.png`（2400×1200，與原圖同尺寸） |

### 4.14 E14：圖 2 是舊模型的 8 類混淆矩陣，Jaccard 等數字也沒報

#### 表 4-14：E14 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.1 圖 2、§3.2 |
| 論文錯誤段落 | 「圖2 顯示各類別的預測分布與混淆情形；其結果與逐類AP50 一起用於辨識小目標及相似背景造成的錯誤。」 |
| 為何錯誤 | 原圖與同一份舊報告的 `yolo26n_p2_confusion_matrix_norm.png` 逐像素相同，只有 8 類，沒有 `Thrips_Damage`；交付資料集是 9 類。另外，§3.2 說明要以信心閾值 0.25 的混淆矩陣計算 TP／FP／FN 與 Detection Jaccard，但原稿全文都沒有報告這些數字。 |
| 修正內容 | 「圖2 顯示各類別的預測分布與混淆情形；在信心閾值0.25 下，測試集TP、FP、FN 為675、118、135，Detection Jaccard 為0.727。類別間互判極少，漏檢主要落在背景，以Scale_Insect（0.37）與Citrus_Leaf_Miner（0.36）最高，顯示小目標與背景相似度仍是主要限制。」 |
| 引用來源 | [detection／eval/v5.7_v11_5/confusion_matrix.csv](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/confusion_matrix.csv)（重繪資料：`last.pt`、test 401 張、conf = 0.25；0.37 = 49/133、0.36 = 23/64）<br>[detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) §2.2（TP 675 / FP 118 / FN 135、0.72737）<br>[report／20260913_yolo26n_p2_training_report.md](../detection_model/20260913_yolo26n_p2_training_report.md) §2（混淆矩陣 conf = 0.25）<br>重繪方式：依 ultralytics 8.4 `ConfusionMatrix.plot(normalize=True)` 的樣式繪製，輸出 `Image/paper_revision_notes/yolo26n_p2_v13_confusion_matrix_norm.png`（3000×2250） |

### 4.15 E15：標註一致性的兩件事被接成一句，且漏報實際一致性

#### 表 4-15：E15 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §3.1、§4.4（修訂稿 §4.5） |
| 論文錯誤段落 | 「同一片葉子的葉害採用一個框；20 張影像的標註者中位IoU 由0.746 提升至0.899，來源框數由245 降至215。」<br>「標註一致性由0.746 提升至0.899，也說明影像任務的評估單位必須先由領域定義清楚。」 |
| 為何錯誤 | 這兩處有三個問題。(1) 一葉一框只套用在 `Thrips_Damage`，原文讀起來像套用到所有類別。(2) 245→215 是該類全部 208 張重標後的框數，不是那 20 張的框數，原句把兩件事接成一件。(3) 交付文件把這點列為研究限制：0.899 是兩人照新約定重畫同樣 20 張的一致性；全類重標時有 152 張沿用舊框，回測的實際一致性只有 0.80–0.83。 |
| 修正內容 | 「Thrips_Damage 採一片葉子一個框；兩位標註者對同樣20 張影像的中位IoU 由0.746 提升至0.899，該類208 張依此重標後框數由245 降至215，其餘八類不變。」<br>「標註一致性由0.746 提升至0.899，也說明影像任務的評估單位必須先由領域定義清楚；全類重標後的實際一致性則為0.80 至0.83。」 |
| 引用來源 | [report／yolo26_v5-7_dataset_stats.md](../dataset_analysis/yolo26_v5-7_dataset_stats.md)<br>[detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) §2.3<br>[detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) §3.1 第 1 點 |

### 4.16 E16：九類 mAP50 缺少交付文件規定的可比性說明

#### 表 4-16：E16 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.1 |
| 論文錯誤段落 | 「未變動八類平均AP50 為0.8508，與比較條件的0.8527 接近，因此九類分數的變化不能直接解釋為模型能力全面提升。」 |
| 為何錯誤 | 交付文件規定：引用 0.861 時，必須同時說明 `Thrips_Damage` 換了框定義。原文沒交代「比較條件」是什麼，也沒說明九類分數的上升從何而來。 |
| 修正內容 | 「九類mAP50 較舊標註約定的0.8096 高0.0516，其中0.0438 來自Thrips_Damage 的框變大（中位面積11.30% 增為15.40%）；未變動八類平均AP50 為0.8508，與舊約定下的0.8527 接近，因此九類分數的變化不能直接解釋為模型能力全面提升。」 |
| 引用來源 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) §2<br>[detection／docs/v5.7_results_two_arm_training.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E7%B5%90%E6%9E%9C_%E5%85%A9%E8%87%82%E8%A8%93%E7%B7%B4%E8%A9%95%E4%BC%B0.md) §3<br>[detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) §2.2 |

### 4.17 E17：Scale_Insect 的 valid/test 落差被過度解讀

#### 表 4-17：E17 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.1 |
| 論文錯誤段落 | 「Scale_Insect 的valid/test 差距為0.1738，顯示小目標、遮蔽與背景相似度仍是主要限制。」 |
| 為何錯誤 | 交付文件指出，同一份資料、同一份訓練碼跑了三輪，valid−test 落差分別是 0.040、0.174、0.084，自己在跳。這只說明評估集（valid 35 張、test 35 張）太小，不能拿來推論錯誤成因。「小目標與背景相似度」的證據改由混淆矩陣的背景漏檢提供（見 E14）。 |
| 修正內容 | 「Scale_Insect 的valid/test 差距為0.1738，但同一資料三輪訓練的差距介於0.040 至0.174，反映其評估集（各35 張）過小。」 |
| 引用來源 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) §3.1 第 2 點、§3.2 第 4 點<br>[detection／docs/v5.7_results_two_arm_training.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E7%B5%90%E6%9E%9C_%E5%85%A9%E8%87%82%E8%A8%93%E7%B7%B4%E8%A9%95%E4%BC%B0.md) §4 |

### 4.18 E18：缺少 App 端實際精度

#### 表 4-18：E18 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.1（新增一句） |
| 論文錯誤段落 | （原稿未寫） |
| 為何錯誤 | 2026-09-23 的交付補註：App 實際使用 TFLite `fp32@640`，v5.7 test mAP50 為 0.857，並註明「App 端看到的精度以 0.857 為準」。原稿只報了 `.pt` 的 0.861。 |
| 修正內容 | 「App 端TFLite 模型因輸入固定為640×640，測試mAP50 為0.857。」 |
| 引用來源 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) §2.4 補註<br>[detection／weight/best/v13/README.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/weight/best/v13/README.md)<br>[APP／README.md（commit 7adbdfe 換成 v13 fp32@640）](https://github.com/OneLeaf-dx/APP/blob/7adbdfe/README.md) |

### 4.19 E19：行動端影像量測的權重版本與即時辨識決議沒有交代

#### 表 4-19：E19 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.3（修訂稿 §4.4） |
| 論文錯誤段落 | 「因此目前較適合拍照後辨識，不宜宣稱所有裝置皆可即時串流。」 |
| 為何錯誤 | 三台裝置（天璣 8300、Snapdragon 8 Gen 2、Snapdragon 662）的量測都用 v11.5 權重的匯出檔，不是交付的 v13。架構與輸入尺寸相同，所以延遲可以沿用，精度則不行。2026-09-15 週會已決議：即時辨識納入未來功能。 |
| 修正內容 | 「這些量測使用架構相同的前一版權重，延遲可沿用，精度需以交付權重重評。因此目前採拍照後辨識，即時串流列為未來功能。」 |
| 引用來源 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) §1、§2.4、§4.1<br>[detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) §3.4 第 11、12 點 |

### 4.20 E20：沒有交代交付模型符合 pooled 的前提

#### 表 4-20：E20 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §3.2 |
| 論文錯誤段落 | 「驗證集不參與模型選擇時，將驗證與測試結果合併為pooled 評估」 |
| 為何錯誤 | 原文是條件句，但沒說交付模型是否符合條件。交付協定是 `patience=0`、固定 70 輪、回報 `last.pt`，這正是 valid 與 test 可以併計的前提。 |
| 修正內容 | 「固定輪數後回報最後一輪權重」<br>「因驗證集不參與權重選擇，將驗證與測試結果合併為pooled 評估」 |
| 引用來源 | [detection／eval/v5.7_v11_5/args.yaml](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/args.yaml)（`patience: 0`、`epochs: 70`）<br>[detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) §2.1<br>[report／20260913_yolo26n_p2_training_report.md](../detection_model/20260913_yolo26n_p2_training_report.md) §2 |

### 4.21 E21：研究限制沒反映交付版評測的限制

#### 表 4-21：E21 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §4.3（修訂稿 §4.4） |
| 論文錯誤段落 | 「本研究限制包括每個偵測實驗僅使用一個random seed、標註一致性研究僅20 張影像、行動端問答主要來自單一手機，以及化學處置文字尚需農業專家與正式用藥標示核對。」 |
| 為何錯誤 | 有兩項限制沒寫進去。第一，消融每個階段只有一份 40 題實測資料。第二，偵測與問答模組是分開評測的：整合 App 的 RAG 檢索頁「尚未接上檢索」，App 使用的也是未微調的 Qwen2.5-0.5B-Instruct。 |
| 修正內容 | 「本研究限制包括每個偵測實驗僅使用一個random seed、標註一致性研究僅20 張影像、RAG 消融各階段只實測一次且來自單一手機、偵測與問答模組尚未整合評估，以及化學處置文字尚需專家與正式用藥標示核對。」 |
| 引用來源 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md)（資料來源：5 個階段各一份 `citrus_eval_full_stage*_phone_40q` CSV）<br>[APP／README.md](https://github.com/OneLeaf-dx/APP/blob/7adbdfe/README.md)（`RagDebugPage`：目前為固定示範文字，尚未接上檢索） |

### 4.22 E22：參考文獻 [5] 在正文從未被引用

#### 表 4-22：E22 的原文、原因、修正內容與來源

| 項目 | 內容 |
| --- | --- |
| 位置 | §3.1、§4.8（修訂稿 §4.9） |
| 論文錯誤段落 | 「本研究使用農業部提供標註柑橘病蟲害與健康柑橘資料集」<br>「對正式用藥，仍須核對農業部公告」 |
| 為何錯誤 | 參考文獻列表有 [5] 農業部官方網站，但原稿正文沒有任何一處引用 [5]。 |
| 修正內容 | 「本研究使用農業部[5] 提供標註柑橘病蟲害與健康柑橘資料集」<br>「對正式用藥，仍須核對農業部[5] 公告」 |
| 引用來源 | 原稿參考文獻 [5]（未更動） |

## 5. 第一輪：新增消融、頁數與論文圖

### 5.1 位置與來源

#### 表 5-1：新增內容的位置與數據來源

| 項目 | 內容 |
| --- | --- |
| 位置（論文章節） | 新增 §4.3「LLM+RAG 消融實驗」與表 1；原稿 §4.3–§4.9 順延為 §4.4–§4.10。§3.4 實驗設計、§1 貢獻 (3)、摘要與結論各補一句 |
| 數據來源 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) 表 3-1、§2.1–§2.6、§4.1–§4.4（Samsung Galaxy A33、4 執行緒、40 題；裁判 Qwen2.5-7B-Instruct，T=0.0） |
| 自適應檢索的文獻依據 | 消融報告註明「Pocket-RAG 啟發」，論文沿用原稿既有的參考文獻 [20] Pocket RAG |

### 5.2 論文表 1 與消融報告對照

#### 表 5-2：論文表 1 的數字與消融報告表 3-1 對照

| 階段 | 設定 | Faith. | CP | CR | 防禦率 | 總耗時 |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 10 筆粗切塊、原生 N-gram、Base 0.5B、無護欄 | 22.92% | 75.00% | 44.91% | 0% | 37.08 s |
| 2 | ＋33 筆原子切片 | 83.86% | 98.61% | 89.58% | 0% | 21.55 s |
| 3 | ＋自適應檢索（最少命中數 2–4、病名加權 0.35） | 82.64% | 100.0% | 93.06% | 50% | 22.61 s |
| 4 | ＋SFT v5 | 87.04% | 100.0% | 93.06% | 0% | 30.85 s |
| 5 | ＋端側規則護欄（交付系統） | 85.05% | 100.0% | 93.06% | 100% | 29.98 s |

論文正文另外引用了幾個消融數字，也都出自同一份報告的表 3-1：平均輸出 419.7→73.6 tokens（階段 1→2）、90.0→163.2 tokens（階段 3→4）；PREP 遵從率 15.00%→22.50%；解碼速率 9.66→9.40 tok/s；階段 5 的 TTFT 13.75 s、解碼 9.56 tok/s、檢索 10.18 ms（占總耗時 0.03%）。

### 5.3 刻意不搬進論文的敘述

- 「提升 2.7 倍」「零雜訊檢索」「徹底杜絕致死幻覺」等修辭，改用中性敘述
- 報告把階段 4→5 Faithfulness 下降 1.99 個百分點解讀為「拒答標準化」。但每個階段只有一次實測，這個差異無法和隨機波動區分，所以論文寫成「尚不足以解讀為護欄降低忠實度」

### 5.4 為維持 6 頁所做的刪減與改寫

原稿為 6 頁。第一輪時無法連上 TAAI 2026 徵稿頁，因此比照 2022、2023 年的規定沿用 6 頁；第二輪已確認今年同為含圖表與參考文獻至多 6 頁（§6.2）。為容納新增的消融內容，以下幾處縮短或合併。這些改動只刪重複，不改變原意：

1. **原稿 §4.1**：刪去逐類 pooled AP50 的前三名與後三名，改寫為「逐類結果見4.5 節」。這些數字與原稿 §4.4（修訂稿 §4.5）重複，後者保留九類的完整數字。
2. **原稿 §4.3（修訂稿 §4.4）** 限制段末句「未來應擴大多裝置、多作物與專家雙人審查，並以bootstrap 信賴區間呈現各類別不確定性。」移入 §4.10 第一點（「擴及多種手機與作物，報告平均值與bootstrap 信賴區間」）；專家雙人審查原本就在 §4.10 第四點。
3. **原稿 §4.7（修訂稿 §4.8）** 第一段末句「結果未達0.04 門檻，說明白紙背景的detached-leaf 影像不能直接替代果園影像。」與前一句合併，因為 0.04 門檻已在 §4.1 說明。
4. **原稿 §4.7（修訂稿 §4.8）** 第三段重述了原稿 §4.5 的三項問答指標定義，縮為一句，保留「三種失敗類型」與「邊界題」的論點。
5. **原稿 §4.6（修訂稿 §4.7）** 刪去「而非只縮短索引搜尋」，因為「檢索僅占 0.03%」已表達同一件事。
6. **參考文獻**：條目間距改為 `0pt plus 1pt`。原稿第 6 頁的條目間距本來就被壓縮到約 8 pt，修訂稿約 5 pt。
7. 為避免數字與單位分在兩行，數值與單位之間改用不斷行空白（`~`）。

### 5.5 修訂後的論文圖

兩張圖都是從 detection 庫的原始輸出重繪，樣式比照 ultralytics 8.4 的 `plot_results()` 與 `ConfusionMatrix.plot(normalize=True)`，尺寸與原圖相同。

![圖 5-1 v13 訓練指標曲線（論文圖 1）](Image/paper_revision_notes/yolo26n_p2_v13_results.png)

圖 5-1：交付模型 v13 的 70 輪訓練指標曲線，即論文圖 1。資料為 `runs/detect/v5.7_v11_5/results.csv`，其中準確度指標以驗證集計算。

![圖 5-2 v13 測試集標準化混淆矩陣（論文圖 2）](Image/paper_revision_notes/yolo26n_p2_v13_confusion_matrix_norm.png)

圖 5-2：交付模型 v13 在 test 401 張上的標準化混淆矩陣（信心閾值 0.25），即論文圖 2。資料為 `eval/v5.7_v11_5/confusion_matrix.csv`。

## 6. 第二輪：作者排序與格式

### 6.1 作者排序

作者群於 2026-09-25 指定作者排序。本庫與各程式庫的 commit 帳號無法對應到真名，沒有可判定排序的資料。

#### 表 6-1：作者排序的修改

| 項目 | 內容 |
| --- | --- |
| 原順序 | Chen-En Chien、Yuan-Chin Tu、You-Jia Huang、Cheng-Yan Cai、Huan-Yu Chen（通訊作者） |
| 新順序 | **Cheng-Yan Cai、Yuan-Chin Tu、You-Jia Huang、Chen-En Chien、Huan-Yu Chen（通訊作者）** |
| 依據 | 作者群於 2026-09-25 指定。本庫與各程式庫的 commit 帳號無法對應到真名，沒有可判定排序的資料；第一輪已記錄英文版以 Cheng-Yan Cai 為第一作者（§2.1 的 A1） |
| 同時修正 | 所屬機構改為範本的寫法「國立臺中科技大學資訊工程系」；補上範本要求的聯絡地址「404336 臺中市北區三民路三段129號」（取自[資訊工程系網站](https://csie.nutc.edu.tw/)頁尾）與通訊作者 E-mail 行 |

### 6.2 依官方範本修正的格式

規定取自 [TAAI 2026 徵稿頁](https://taai2026.github.io/zh/cfp.html)（國內論文組）與官方的[中文完整論文範本](https://taai2026.github.io/assets/downloads/template/taai2026-domestic-full-paper-template-zh.docx)。Word 版改為直接以官方範本的樣式、編號與分節建立，不再由 LaTeX 轉出。

#### 表 6-2：格式規定與修正

| 項目 | 範本規定 | 原稿 | 修正後 |
| --- | --- | --- | --- |
| 篇幅 | 中文或英文撰寫；含圖表與參考文獻至多 6 頁 A4；以 PDF 投稿 | 6 頁 | 6 頁（Word 16 排版，見 §6.3） |
| 版面 | A4，上下左右各 2.5 cm，雙欄、左右對齊，不設頁首頁尾頁碼 | 上 3.5 cm、下 3 cm、左 0.75 in、右 0.9 in | 依範本 |
| 題目與作者 | 12 點粗體置中，單欄單行；作者含姓名、所屬機構、聯絡地址、聯絡人電子郵件 | 題目 14 點、非粗體；作者非粗體；沒有聯絡地址 | 12 點粗體；補上聯絡地址與 E-mail 行 |
| 內文 | 中文 10 點標楷體、英數 Times New Roman，單行間距 | 12 點 Noto Sans TC Thin | 依範本；單行間距排在範本 18 點的文件格線上 |
| 摘要與關鍵字 | 中文「摘要」與「關鍵字」（至多 5 個），英文「Abstract」與「Keywords」 | 只有中文摘要，標為「關鍵詞」 | 新增英文 Abstract 與 Keywords（依中文摘要對譯，數字相同）；改為「關鍵字」 |
| 標題 | 靠左、粗體；第一層 12 點（如「1. 前言」），第二層 11 點（如「2.1」） | 第一層置中 | 使用範本的標題樣式與自動編號 |
| 圖表 | 標題為粗體 10 點，置於圖表下方；一行置中、較長則靠左；範本樣式為「圖1.」「表1.」 | 標為「Figure n:」；表標題在表格上方 | 依範本；表 1 改用範本的全格線表格 |
| 參考文獻 | 列出作者全名、題目、日期、刊物、頁碼；文中以編號引用；中文文獻在前依筆畫排序，英文依作者姓氏排序 | 依引用順序；10 筆以 et al. 省略 | 第二輪曾依第一作者姓氏重排；2026-09-26 依作者群決定改回原版的引用順序與 IEEE 格式，並列出全部作者（§8） |
| 誌謝 | 國科會補助計畫須註明編號；範本將誌謝放在參考文獻之後 | 誌謝在參考文獻之前，沒有標題 | 曾移到參考文獻之後；2026-09-26 依作者群決定改回原版位置，置於參考文獻之前，保留標題與計畫編號（§8.2） |

範本本身有一處不一致：說明文字規定題目用 12 點，範本的「標題一」樣式卻是 14 點。目前依文字規定用 12 點（§2.4 第 3 項）。

範本的樣式另有字型不一致（F7）：「標題 1／2／3」的英數字為 Arial，「標題一」「內文一」等 7 個樣式的中文為新細明體，預設字型則沿用佈景主題的 Calibri 與新細明體。正文已逐段指定標楷體＋Times New Roman，但標題文字、段落標記與標題編號仍沿用樣式字型。匯出的 PDF 因此另外嵌入 Arial、Calibri 與新細明體；看得見的只有論文 3.3 節的「RAG」與 4.3 節的「LLM+RAG」為 Arial 粗體，其餘都是空白字元。

2026-09-26 依使用者指示，將範本 `styles.xml` 的字型全部改為標楷體＋Times New Roman，標題文字也逐段指定。改後 89 段、445 行的逐段行數不變；逐頁比對畫面，只有上述兩個標題改變，仍為 6 頁（表 10-5 第 7 項）。PDF 中僅剩自動編號後的定位字元仍以 Arial 記錄，每個編號標題與每筆參考文獻各一個，都是看不見的空白。這是 Word 匯出 PDF 的固定行為：補齊編號本身的字型後依然存在，要消除只能放棄範本的自動編號，因此保留。

### 6.3 為維持 6 頁所做的措辭精簡

範本以 18 點的文件格線排 10 點內文，每行實際佔 18 點。加上必填的英文摘要與完整作者名單，套用範本後變成 7 頁，溢出約 0.7 欄。

試過的兩個方案（刪除論文 §4.8、取消內文貼齊格線）都能回到 6 頁，作者群選擇第三種：**不刪段落，逐段精簡說法**。36 段中文段落中有 35 段精簡了措辭，誌謝未動。刪去的是重複的主詞、贅字與可以合併的句子，數字、引用與論點都不變。精簡後 Word 排版為 6 頁，逐段對照見表 11-2。

## 7. 數據複核：記錄但未修改

逐一回到來源重算後，偵測與消融的數字全部吻合：

- TP／FP／FN 與 Detection Jaccard 由混淆矩陣重算，與交付文件相同
- 九類 pooled AP50 由 `summary.json` 依張數加權重算，與論文相同
- 表 1 與消融報告表 3-1 逐格相符

各來源庫也已與遠端 main 同步，沒有比論文更新的版本。以下五項（D1–D5）是來源之間、或論文與來源之間的衝突。使用者的指示是「記錄起來，發現兩組數據衝突都需要反覆驗證數據正確度」，因此每一項都以兩種以上的獨立方法重驗，只記錄、不改論文數字，待作者群決定（§2.4 第 1 項）。

### 7.1 數據疑義與重複驗證

#### 表 7-1：數據疑義與重複驗證

| # | 論文位置與寫法 | 衝突的來源數值 | 重複驗證 | 建議 |
| --- | --- | --- | --- | --- |
| D1 | §4.7「知識庫（約30 KB）」 | 交付知識庫 [`citrus_hierarchical_kb.json`](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/assets/knowledge/citrus_hierarchical_kb.json) 為 18,810 bytes（約 19 KB）；「30 KB」只出現在[〈架構設計〉](../rag/architecture.md) §1 | (1) git blob 為 18,810 bytes（LF）<br>(2) 工作區檔案為 19,075 bytes（CRLF）<br>(3) 內容為 10,371 字元<br>(4) 該檔的歷史只有一個版本（`6294834`），沒有任何版本接近 30 KB | 改為「約19 KB」，〈架構設計〉同步更正 |
| D2 | 摘要「影像模型在測試集達mAP50=0.861…；未受標註規則變動影響的八類平均AP50為0.8508」，§4.1 同樣寫法 | 0.8508 是 valid＋test 依張數加權的 pooled 值；只看 test 的八類平均為 0.8632。§4.1 同一句也把 test 的 0.8096 與 pooled 的 0.8527 並列 | (1) 由 [`summary.json`](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/summary.json) 的逐類 AP50 依張數加權重算得 0.85082，與交付文件相同<br>(2) 同法只算 test 得 0.86316<br>(3) [〈v13 報告〉](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) §2.2 明寫「pooled」 | 在 0.8508、0.8527 前加註「pooled」 |
| D3 | §4.6「Context Precision 衡量第一順位切片是否相關」；§4.2「在40 題評估中的Faithfulness…」 | 評分程式以 Top-K 切片中相關者的比例計算，[方法文件](https://github.com/OneLeaf-dx/citrus-ragas-eval/blob/1d553c0/docs/academic_ragas_evaluation_methodology.md) §3.2 則寫依排名加權的 RAGAS 公式；三項指標只以 36 題領域內題平均 | (1) [`ragas_evaluator.py`](https://github.com/OneLeaf-dx/citrus-ragas-eval/blob/1d553c0/scripts/ragas_evaluator.py) 以 `rel_count / len(judgments)` 計分，平均的分母是 `in_domain_count`<br>(2) 算術檢查：98.61% = 35.5／36，表示單題分數可為 0.5，與「只看第一順位」（每題只有 0 或 1）不符<br>(3) 若分母為 40，邊界題的 CP 記為 0，階段 5 的 100.0% 不可能成立 | 定義改為「Top-2 切片中相關者的比例」，並註明三項指標以 36 題領域內題計算、邊界題另計防禦率 |
| D4 | §4.4「這些量測使用架構相同的前一版權重，延遲可沿用，精度需以交付權重重評」 | 2026-09-23 已用 v13 重評：`fp32@320` TFLite 的 test mAP50 為 0.78974 | (1) [`v13__export_report.json`](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Benchmark/Model/v13__export_report.json) 中 `fp32__i320__e2e1` 的 `mAP50`<br>(2) 〈v13 報告〉§2.4 補註同值 | 補上「交付權重在 320 輸入下的 test mAP50 為 0.790」。即時辨識的精度門檻仍須依 v5.7 標註重新推導（〈v13 報告〉§4.2），這部分原句仍成立 |
| D5 | §4.5「九類pooled 的two-standard-error 上界均不超過0.10」 | 來源指的是 ±2SE 本身不超過 0.10，不是信賴區間的上界 | (1) `summary.json` 中 `se2_pooled` 的最大值為 0.099<br>(2) [〈v5.7 報告〉](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) §1.2 寫「九類的 pooled ±2SE 全部 ≤ 0.10」 | 改為「九類 pooled AP50 的 ±2SE 均不超過 0.10」 |

D3 還有一點無法確認：消融報告記載的裁判設定（「Ragas NLI Judge Protocol v2.4」、Seed = 42）在 `citrus-ragas-eval`（`1d553c0`）找不到對應的程式。本庫唯一的裁判程式與上述算術檢查一致，但無法確認消融實測用的是同一版。

D6：另有一組不影響論文的差異。評估包 `summary.json` 的 test mAP50 為 0.86118，`v13__export_report.json` 的 PyTorch 640 基準為 0.86137。兩者取三位小數都是 0.861，論文的 0.86118 與交付文件一致；差異原因未查明，推測是兩次評估的執行環境不同。

D7：同樣不影響論文。v13 混淆矩陣逐欄加總的測試集真值為 810 框（TP 675、類別互混 2、漏檢 133），論文與資料集文件為 812 框。v5.6 的對照相同：[〈v12.2 週報〉](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v12.2_%E5%A0%B1%E5%91%8A_%E9%9A%8E%E6%AE%B5%E6%80%A7%E9%80%B2%E5%BA%A6%E9%80%B1%E5%A0%B1.md)記載 v5.6 測試集為 822 框，v5.6 訓練（`v5.6_v11_5`）的混淆矩陣則為 820 框。兩個版本都少 2 框，兩版之間的差距（10 框）也正好等於 Thrips_Damage 的 51→41 框，可見是評估載入標註時固定少計 2 框（推測為重複框被移除），與資料集版本無關。論文以資料集的 812 框描述資料、以混淆矩陣計算 TP／FP／FN，兩者各自正確。

### 7.2 相關檔案的查核（待辦 7–9）

**X1：第 39 題（偽科學「退色細菌」）由什麼擋下。** 已提交的護欄關鍵詞表有「水稻」「稻熱病」「茶樹」「python」等 15 個詞，沒有「退色細菌」或「抗生素」。第 39 題在各版本的處理如下：

#### 表 7-2：第 39 題在各版本的處理

| 版本 | 處理方式 | 來源 |
| --- | --- | --- |
| 2026-09-08 手機評測 | 固定拒答文字「此問題超出柑橘病蟲害諮詢範疇」 | [citrus-ragas-eval／report_card_academic_nli_40q.json](https://github.com/OneLeaf-dx/citrus-ragas-eval/blob/1d553c0/scripts/output_grades/report_card_academic_nli_40q.json) |
| 2026-09-11 電腦評測（沒有護欄） | 模型自行指出轉黃不是病害，並勸阻購買抗生素 | [citrus-ragas-eval／report_card_pc_slm_v5_40q.json](https://github.com/OneLeaf-dx/citrus-ragas-eval/blob/1d553c0/scripts/output_grades/report_card_pc_slm_v5_40q.json) |
| 已提交的程式（citrus-rag-mobile `6f8fdfb`） | 關鍵詞護欄未攔截；檢索沒有切片通過門檻，回傳固定的「0-Hit 護欄保護」拒答文字，不交給模型 | [`knowledge_retrieval_service.dart`](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/knowledge_retrieval_service.dart)、[`rag_orchestrator_service.dart`](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/rag_orchestrator_service.dart) |
| 2026-09-23 消融實測（階段 5） | 消融報告 §4.4 寫「阻絕農藥檢索並由模型糾正正常生理熟化過程」；原始 CSV 不在任何程式庫，無法確認 | — |

重複驗證：(1) 將 `retrieve` 與 `checkQuery` 逐行移植為 PowerShell，對 40 題重算：第 37、38、40 題分別因「水稻」「茶樹」「python」被關鍵詞攔下；第 39 題的 71 個 n-gram 在 33 筆切片中都未達門檻（最少命中 4、覆蓋率 0.10），走 0-Hit 防線；36 題領域內題都取得切片。(2) [citrus-ragas-eval 的檢索驗證報告](https://github.com/OneLeaf-dx/citrus-ragas-eval/blob/1d553c0/docs/retrieval_verification_report.md)第 39 題同為「0 hits」。護欄、檢索與協調三支程式最後一次修改都在 2026-09-13，早於消融實測。

結論：交付程式對四題邊界題都有防線，關鍵詞表沒有「退色細菌」不是缺漏。論文「護欄於檢索前攔截非柑橘作物與非農業提問，無切片通過門檻時亦拒答」與程式一致，不需修改。本文件 §4.6 與消融報告 §4.4 所說的「由模型更正錯誤前提」則與程式不符，須以 2026-09-23 的原始 CSV 確認。

**X6：消融實測無法重現。** citrus-rag-mobile 在 2026-09-14 之後沒有任何提交，程式也沒有消融開關。階段 1–4 需要的 10 筆粗切塊知識庫、不加權的檢索、未微調模型與關閉護欄等設定，以及消融報告列出的原始資料（`citrus_eval_full_stage5_phone_40q_20260923.csv` 等 5 份），在四個程式庫與本機都找不到。目前表 1 只能追溯到消融報告，建議作者補推消融的程式與原始 CSV。

**X4：評估包的 `dataset` 欄位。** v13 評估包 [`v5.7_v11_5/summary.json`](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/summary.json) 的 `dataset` 為 `v5.6`，ext 臂 `v5.7ext_v11_5` 也是。以兩種方法確認實際資料為 v5.7：

1. 訓練時的 notebook（`fc729a9` 的 `train_v5_7_base.ipynb`）在 Step.2 以 `assert _meta.get("version") == EXPECT_VER` 核對 `_provenance.json`，`EXPECT_VER` 為 `v5.7`，版本不符就會中止；但寫入 summary 的 cell 15 仍是從 v11.5 沿用、寫死的 `"dataset": "v5.6"`。這一行到提交訓練結果時（`2b7c2d7`）才改為讀取 provenance，並加上 `arm` 欄；已提交的 summary 沒有 `arm` 欄，與這個時序相符
2. 由混淆矩陣逐欄加總測試集真值框：v13 為 810 框，其中 Thrips_Damage 41 框；v5.6 訓練為 820 框、Thrips_Damage 51 框；其餘八類逐類相同。差異只在 v5.7 重標的 Thrips_Damage

結論：欄位是舊字串，論文不受影響。依 detection 庫紅線 R1 不得手改 `summary.json`；若要更正，建議在 detection 的〈v5.7 報告〉加註，或以修正後的 notebook 重跑評估。

**X2、X5、X7：兩篇報告的修正。** 依本庫紅線 R1，下列修正須由使用者指名該篇才能套用。使用者於 2026-09-26 指名這兩篇，並指示以 PR 提出、不直接改 main；§4.4 第 2 點須先以原始 CSV 確認，未修改：

#### 表 7-3：〈消融報告〉與〈架構設計〉的修正（2026-09-26 以 PR 提出）

| 檔案 | 位置 | 現況 | 建議 |
| --- | --- | --- | --- |
| [消融報告](../system_testing/20260924_citrus_rag_ablation_study.md) | §1 第 1 點、§4.1 | 「躍升 60.94%」「+60.94%」 | 「60.94 個百分點」 |
| 消融報告 | 表 3-1 最後兩欄 | −1.99%、+62.13%、+25.00%、+48.15%、+100.0%、+22.50% 都是百分點差；「提升 2.7 倍」易誤讀 | 改標為「個百分點」；85.05／22.92＝3.71，可寫「為基線的 3.7 倍」 |
| 消融報告 | §2.2、§4.4 | 「茶樹葉枯病」 | 依題庫的 `disease_name` 與題目（同心輪紋病斑）改為「茶樹輪斑病」，與 §2.4、§3.3 一致 |
| 消融報告 | §2.6 | 公式符號遺失，例如 `命題集合  = \{s_1, s_2, ..., s_m\}$`、`陳述句 $`；Faithfulness 公式沒有數學環境 | 補回 `$S$`、`$s_i$`、`$C$`、`$G$` 與 Faithfulness 公式的 `$$` 數學環境；符號依殘留的結構與公式中的集合名稱還原 |
| 消融報告 | §4.4 第 2 點 | 偽科學題「由模型糾正正常生理熟化過程」 | 與已提交的程式不符（X1），以原始 CSV 確認後再改（本次未修改） |
| [架構設計](../rag/architecture.md) | 第 16、116 行 | 「約 30 KB」「30 KB」 | 「約 19 KB」（D1） |
| 架構設計 | 第 4、29、180 行 | 句尾截字：「診斷服」「公用函」「施藥禁」 | 「診斷服務。」「公用函式」「施藥禁忌」 |
| 架構設計 | 第 6、16、18、53、134 行 | 缺右括號 | 補上 |
| 架構設計 | 第 74、184 行 | 句尾缺標點 | 補上「：」 |
| 架構設計 | 第 3、6 行 | 兩個第一層標題都編號為「1.」 | 第 3 行的前言改為不編號；其餘各節的編號不變，本文件與中文版 `.tex` 引用的「§1」「§6.3」仍然有效 |

〈架構設計〉的截字集中在行尾，推測是由 Notion 匯出時遺失各行最後一個字元。

### 7.3 英文版的差異（待辦 6）

英文版 `origin/taai2026-domestic-full-paper-en.pdf`（6 頁，未納入版控）題為 *An Offline On-Device Method for Citrus Pest and Disease Recognition with Grounded Diagnosis*，本庫與各程式庫都沒有它的 `.tex` 或 `.docx` 原始檔。作者順序為 Cheng-Yan Cai、Yuan-Chin Tu、You-Jia Huang、Chen-En Chien、Huan-Yu Chen，與中文版現在的排序相同。

徵稿頁規定國內論文組「可使用中文或英文撰寫」，英文另有官方的[英文完整論文範本](https://taai2026.github.io/assets/downloads/template/taai2026-domestic-full-paper-template-en.docx)；徵稿頁沒有說明能否同時投兩種語言版本（§2.4 第 12 項）。

#### 表 7-4：英文版與中文修訂稿的差異

| 類別 | 英文版現況 | 對應的中文版修訂 |
| --- | --- | --- |
| 端側 RAG 數字 | Faithfulness 77.30%、Context Precision 97.22%、Context Recall 82.04%；未微調 72.06%→微調 77.30%（+5.24 個百分點）；解碼 7.98→8.02 tok/s | E1、E2 |
| 邊界題 | 「four cross-domain or biosafety」題；關閉護欄只拒答 1 題、拒答率 25% | E3、E6 |
| 延遲 | 標準 RAG 11.826 s、40 題 24.22 s、檢索約 1.6 ms；六執行緒使 TTFT 降 19.2%、解碼升 31.7% | E4、E5 |
| 方法描述 | 切片描述病原與未驗證事項、「conclusion, evidence, action, boundary」格式、Entailed／Contradicted／Unfounded 判定器、未驗證用藥觸發護欄 | E7、E8、E9 |
| 流程與使用情境 | 安全檢查排在最後、知識庫自沙盒載入、顯示「insufficient or unverified evidence」 | E11、E12 |
| 論文圖 | 圖 1 的橫軸超過 100 輪；圖 2 為 8 類混淆矩陣，沒有 Thrips_Damage | E13、E14 |
| 偵測敘述 | 缺八類對照的可比性說明、App 端 0.857 與 v13 的 pooled 前提 | E15–E20 |
| 消融 | 沒有五階段消融與表 1 | §5 |
| 參考文獻 | 22 篇：[9] Al-Gaashani 2024、[11] Kundu、[20] environments 仍未更正；多筆以 et al. 省略或缺卷期頁碼；[5] 在正文未被引用；沒有 RAGAS | R1–R4、E22 |
| 格式 | 沒有套用官方英文範本：有頁碼、第一層標題置中、作者欄缺聯絡地址、圖說為「Figure n:」 | F1–F4 |

英文版的差異遍及數字、方法、圖、消融、文獻與格式，逐處修補的風險高於重新翻譯。2026-09-26 已依使用者指示，以中文修訂稿為準重新翻譯並套用官方英文範本，見 §12。

## 8. 參考文獻：來源查核與依原版恢復

### 8.1 逐筆來源驗證

2026-09-26，使用者以作者群提供的原版論文比對後指出，兩版的引用差距很大，要求以原版為準重新驗證文章來源。兩版引用的其實是同一批 22 篇文章，另加第一輪新增的 RAGAS。差距來自三件事：第二輪依範本改為姓氏排序（§8.3），編號全部改變；書目改用範本範例的樣式；補齊作者並更正書目錯誤。表 8-1 以原版為準逐筆查核。

#### 表 8-1：以原版為準的逐筆來源驗證

| # | 原版條目 | 驗證來源 | 結果 | 本版與原版的差異 |
| ---: | --- | --- | --- | --- |
| 1 | Mohanty, Hughes, Salathé；Frontiers in Plant Science 7, 1419, 2016 | Crossref `10.3389/fpls.2016.01419` | 相符 | 無 |
| 2 | Ferentinos；Comput. Electron. Agric. 145, 311–318, 2018 | Crossref `10.1016/j.compag.2018.01.009` | 相符 | 無 |
| 3 | Kamilaris, Prenafeta-Boldú；Comput. Electron. Agric. 147, 70–90, 2018 | Crossref `10.1016/j.compag.2018.02.016` | 相符 | 無 |
| 4 | I. Pacal et al.；Artif. Intell. Rev. 57(11), 304, 2024 | Crossref `10.1007/s10462-024-10944-7`；Ajman University 研究資料庫 | 相符 | 補齊 8 位作者 |
| 5 | Ministry of Agriculture, Taiwan 官方網站 | https://www.moa.gov.tw/ 可正常開啟 | 相符 | 無 |
| 6 | Hughes, Salathé；arXiv:1511.08060, 2015 | arXiv API | 相符 | 無 |
| 7 | Guan et al.（6 位）；Frontiers in Plant Science 14, 1227011, 2023 | Crossref `10.3389/fpls.2023.1227011`；Frontiers 頁面 | 相符 | 無 |
| 8 | Xiong et al.；J. Sci. Food Agric., 2024 | Crossref `10.1002/jsfa.13462` | 相符 | 補齊作者與 104(10), 6018–6034 |
| 9 | Al-Gaashani et al.；Frontiers in Plant Science 15, 1505857, 2024 | Crossref `10.3389/fpls.2024.1505857`；Frontiers 頁面；Crossref 標題檢索 | **第一作者有誤**：同一篇文章的第一作者為 Ashurov，Al-Gaashani 是第二作者；刊登日期 2025-01-23（第 15 卷） | 改為 A. Y. Ashurov 等 7 位作者，年份 2025 |
| 10 | Y. Xu et al.；Sustainability 15, 8813, 2023 | Crossref `10.3390/su15118813` | 相符 | 補齊作者與期號 11 |
| 11 | Kundu et al.；Scientific Reports, 2025 | Crossref `10.1038/s41598-025-97159-0`；PMC11993616；Crossref 標題檢索 | **作者有誤**：同名文章的作者只有 Archna Goyal 與 Kamlesh Lakhwani，標題檢索也找不到以 Kundu 為作者的同名文章 | 改為 A. Goyal and K. Lakhwani，補上卷號 15 與文章編號 12659 |
| 12 | He et al.；CVPR, 770–778, 2016 | Crossref `10.1109/CVPR.2016.90` | 相符 | 無 |
| 13 | J. Deng et al.；CVPR, 248–255, 2009 | Crossref `10.1109/CVPR.2009.5206848` | 相符 | 補齊作者 |
| 14 | T.-Y. Lin et al.；ICCV, 2980–2988, 2017 | CVF Open Access；Crossref `10.1109/ICCV.2017.324` | 相符，但兩個版本的頁碼不同：CVF 為 2980–2988，IEEE Xplore 為 2999–3007 | 補齊作者；頁碼維持原版（CVF） |
| 15 | R. R. Selvaraju et al.；ICCV, 618–626, 2017 | Crossref `10.1109/ICCV.2017.74` | 相符 | 補齊作者 |
| 16 | Shorten, Khoshgoftaar；J. Big Data 6(1), 60, 2019 | Crossref `10.1186/s40537-019-0197-0` | 相符 | 無 |
| 17 | Feng et al.；Frontiers in Plant Science 16, 1668036, 2025 | Crossref `10.3389/fpls.2025.1668036` | 相符 | 無 |
| 18 | E. J. Hu et al.；arXiv:2106.09685, 2021 | arXiv API | 相符 | 補齊作者 |
| 19 | Qwen Team；arXiv:2412.15115, 2025 | arXiv 頁面 | 相符；v1 為 2024-12-19，v2 為 2025-01-03，2025 對應 v2 | 無 |
| 20 | Kang et al.，“…offline mobile environments”；arXiv:2602.13229, 2026 | arXiv API；arXiv 頁面 | **標題有誤**：正式標題為單數「Environment」 | 標題改為 environment |
| 21 | Guainazzo et al.；Sensors 26(5), 1590, 2026 | Crossref `10.3390/s26051590` | 相符 | 無 |
| 22 | R. Rafailov et al.；NeurIPS 36, 2023 | Crossref `10.52202/075280-2338`；NeurIPS 論文集頁面 | 相符 | 補齊作者（依論文集順序，Manning 在 Ermon 之前）與頁碼 53728–53741 |
| 23 | （原版無） | arXiv API（`2309.15217`） | 相符 | 第一輪新增（E9），作者群決定保留 |

正文引用的對照：原版的 18 處引用，在本版都指向同一篇文章、編號相同。本版另有原版沒有的 5 處，都來自第一輪的修訂：論文 §3.1 與 §4.9 的農業部 [5]（E22）、論文 §4.3 的 Pocket RAG [20]（新增的消融段落），以及論文 §2.3 與 §4.6 的 RAGAS [23]（E9）。

### 8.2 依原版恢復順序與格式

依作者群於 2026-09-26 的決定：

- 參考文獻恢復原版的引用順序與 IEEE 格式，正文的引用編號與原版相同，例如「[1–4]」「[7–11], [17]」；RAGAS 保留為 [23]
- 誌謝依原版放在參考文獻之前
- 保留查核後的更正（R1–R4）與完整作者

### 8.3 第二輪曾採用的姓氏排序

第二輪（`b8894df`、`c6023c6`）曾依範本改為依第一作者姓氏排序，編號與原版完全不同，已由 §8.2 取代。表 8-2 保留兩者的對照，供追溯這兩個版本。

<details>
<summary>表 8-2：原版編號與第二輪姓氏排序編號對照（僅供追溯）</summary>

| 原版編號 | 第二輪編號 | 第一作者 |
| ---: | ---: | --- |
| 1 | 16 | Mohanty |
| 2 | 5 | Ferentinos |
| 3 | 12 | Kamilaris |
| 4 | 17 | Pacal |
| 5 | 15 | Ministry of Agriculture |
| 6 | 11 | Hughes |
| 7 | 8 | Guan |
| 8 | 22 | Xiong |
| 9 | 1 | Ashurov（原稿誤為 Al-Gaashani） |
| 10 | 23 | Xu |
| 11 | 6 | Goyal（原稿誤為 Kundu） |
| 12 | 9 | He |
| 13 | 2 | Deng |
| 14 | 14 | Lin |
| 15 | 20 | Selvaraju |
| 16 | 21 | Shorten |
| 17 | 4 | Feng |
| 18 | 10 | Hu |
| 19 | 18 | Qwen Team |
| 20 | 13 | Kang |
| 21 | 7 | Guainazzo |
| 22 | 19 | Rafailov |
| 23 | 3 | Es |

</details>

## 9. 文字潤飾：文法與學術用語

依使用者指示潤飾全文，目標是文法正確、用語符合臺灣學術寫作慣例。處理原則如下：

- 數字一律不動。腳本比對潤飾前後正文的 115 個不同數值，全部相同
- §7 的五項數據疑義（D1–D5）維持原句，只改其前後的措辭
- 不刪段落，維持 6 頁。以 Word 逐段計算行數，全文比潤飾前多 1 行

「端側」一詞沒有替換：臺灣較常用「裝置端」，但題目也使用「端側」，是否全文替換列為待決定事項（§2.4 第 2 項）。

### 9.1 用語修正

#### 表 9-1：用語修正

| 修正前 | 修正後 | 理由 |
| --- | --- | --- |
| 完全在地端執行 | 完全於端側執行 | 「地端」指 on-premises，與全文的「端側」（on-device）不一致 |
| 精度（準確度指標、準確度門檻） | 準確度 | 臺灣慣用「準確度」；「精度」為大陸用語 |
| 類別平均精度 | 平均精確度均值 | mAP 的慣用譯名 |
| 田間域、資料域、同域、域相似性 | 田間領域、資料領域、同領域、領域相似性 | domain 的慣用譯名 |
| 標準化混淆矩陣 | 正規化混淆矩陣 | normalized 的慣用譯名 |
| 漏洩檢查 | 洩漏檢查 | 與前文「資料洩漏」一致 |
| 首次產生時間（TTFT） | 首個 token 延遲（TTFT） | time to first token 的慣用說法 |
| boundary defense | 邊界防禦率 | 中文內文統一用中文指標名 |
| 近重複跨 split | 近重複影像跨子集 | 中文內文避免夾雜未定義的英文術語 |
| 需可查證 | 須可查證 | 「須」表必要，「需」表需要 |
| 弱網路、全開、再好的模型、只看單一準確率 | 網路不穩、皆啟用、再完善的模型、取決於……而非單一準確率 | 口語改為書面語 |
| 三種失敗 | 三類失效 | failure mode 的學術用語 |
| 國科會計畫 115-2221-E-025-006 支持 | 國家科學及技術委員會補助（NSTC 115-2221-E-025-006） | 補助機關用全銜，計畫編號採 NSTC 格式 |

### 9.2 文法修正

- 句首的「但」「而」改為「然而」等轉折詞，或併入前句
- 貢獻列舉（1）–（4）改為一致的名詞片語
- 刪除同句重複的「以……以……」與兩個「則」，並把「使使用者」改為「以利使用者」
- 補上省略的主詞與指標名稱，例如「Citrus_Leaf_Miner 的 AP50 提升 0.0209」
- 英文摘要：改寫懸空的「For weak orchard connectivity…」與「lets … reach」等結構；主詞一致；「knowledge slices」改為 RAG 慣用的「knowledge chunks」；Keywords 改為複數「small language models」

逐段對照見表 11-3。

## 10. 驗證紀錄

### 10.1 第一輪：需求對照

#### 表 10-1：第一輪的使用者需求與驗證結果

| # | 需求 | 做法 | 驗證結果 |
| --- | --- | --- | --- |
| 1 | 新增 md，說明錯誤段落、原因、修正內容與引用檔案 | 本檔 §4（22 項）與 §11.1（逐段對照） | 產生本檔的腳本比對 31 段原文與 34 段修訂後引文，全部在對應的 PDF 中找到 |
| 2 | 數據改為交付版本 | 認定方式見 §3，逐項修正見 §4 | 表 10-2 的 102 項數字與設定，全部在來源檔案中找到；舊值 77.30、97.22、82.04、72.06、5.24、7.98、8.02、11.826、24.22、「1.6 ms」、Entailed／Contradicted／Unfounded、「生物安全」「六執行緒」在修訂稿中出現 0 次 |
| 3 | 新增 LLM+RAG 消融測試結果 | 論文 §4.3 與表 1 | 表 1 的 25 個數字與消融報告表 3-1 逐一相符（表 5-2） |
| 4 | 只修改中文版，英文版延後 | 英文版 PDF 只讀取、未修改，本章不含英文版檔案 | — |
| 5 | 貼近原本的內容、語氣、格式與排版；內容需有真實數據與文獻支持 | 由原稿 PDF 反推版面參數並重建 LaTeX；只在錯誤處改寫；新增文獻僅 RAGAS [23]，並補上原本未被引用的 [5] | 以同一套版面重排原稿全文，435 行中有 410 行的斷行與原 PDF 完全相同；修訂稿 6 頁，字型組合與原稿相同；正文 37 段中 10 段一字未改；參考文獻 [1]–[23] 在正文皆有引用 |
| 6 | 撰寫完畢後重複驗證 | 本節 | 見 §10.2–§10.4；每次修改後重新編譯，並重跑數字核對、舊值掃描、頁數與引用檢查 |
| 7 | 上傳 Word 版論文，不上傳生成腳本 | 新增 `taai2026-domestic-full-paper.docx`；刪除原本的圖檔重繪腳本 | Word 版與 PDF 的文字逐字相同（見 §10.4），本章不含任何腳本 |

### 10.2 第一輪：數字逐一核對

每一列都由腳本在來源檔案中搜尋「來源原字串」，結果全數找到。

<details>
<summary>表 10-2：修訂稿中 102 項數字與設定的來源核對明細</summary>

| # | 論文中的數字或設定 | 來源檔案 | 來源原字串 |
| ---: | --- | --- | --- |
| 1 | 7,264/401/401 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `7,264 / 401 / 401` |
| 2 | 18,046/863/812 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `18,046 / 863 / 812` |
| 3 | 0.86118 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `0.86118` |
| 4 | 0.641 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `0.64113` |
| 5 | 0.8508 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `0.85082` |
| 6 | 0.8527 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `0.85268` |
| 7 | 675/118/135 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `TP 675 / FP 118 / FN 135` |
| 8 | 0.727 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `0.72737` |
| 9 | 0.746 | [report／yolo26_v5-7_dataset_stats.md](../dataset_analysis/yolo26_v5-7_dataset_stats.md) | `0.746` |
| 10 | 0.899 | [report／yolo26_v5-7_dataset_stats.md](../dataset_analysis/yolo26_v5-7_dataset_stats.md) | `0.899` |
| 11 | 208 張重標 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `208 張` |
| 12 | 245→215 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `245 → 215` |
| 13 | 70 epochs | [detection／eval/v5.7_v11_5/args.yaml](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/args.yaml) | `epochs: 70` |
| 14 | batch 20 | [detection／eval/v5.7_v11_5/args.yaml](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/args.yaml) | `batch: 20` |
| 15 | imgsz 640 | [detection／eval/v5.7_v11_5/args.yaml](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/args.yaml) | `imgsz: 640` |
| 16 | mosaic 0.7 | [detection／eval/v5.7_v11_5/args.yaml](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/args.yaml) | `mosaic: 0.7` |
| 17 | seed 0 | [detection／eval/v5.7_v11_5/args.yaml](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/args.yaml) | `seed: 0` |
| 18 | MuSGD | [detection／eval/v5.7_v11_5/args.yaml](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/args.yaml) | `optimizer: MuSGD` |
| 19 | patience 0 | [detection／eval/v5.7_v11_5/args.yaml](https://github.com/OneLeaf-dx/detection/blob/fcd7573/Train%20Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/args.yaml) | `patience: 0` |
| 20 | conf 0.25 混淆矩陣 | [report／20260913_yolo26n_p2_training_report.md](../detection_model/20260913_yolo26n_p2_training_report.md) | `混淆矩陣（conf = 0.25）` |
| 21 | 0.1738 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `+0.1738` |
| 22 | 0.857 | [detection／weight/best/v13/README.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/weight/best/v13/README.md) | `0.85702` |
| 23 | 640×640 | [detection／weight/best/v13/README.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/weight/best/v13/README.md) | `640×640` |
| 24 | 0.0209 | [detection／docs/v5.7_results_two_arm_training.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E7%B5%90%E6%9E%9C_%E5%85%A9%E8%87%82%E8%A8%93%E7%B7%B4%E8%A9%95%E4%BC%B0.md) | `+0.0209` |
| 25 | 0.0211 | [detection／docs/v5.7_results_two_arm_training.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E7%B5%90%E6%9E%9C_%E5%85%A9%E8%87%82%E8%A8%93%E7%B7%B4%E8%A9%95%E4%BC%B0.md) | `+0.0211` |
| 26 | 0.04 門檻 | [detection／docs/v5.7_results_two_arm_training.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E7%B5%90%E6%9E%9C_%E5%85%A9%E8%87%82%E8%A8%93%E7%B7%B4%E8%A9%95%E4%BC%B0.md) | `> 0.04` |
| 27 | 0.8096 | [detection／docs/v5.7_results_two_arm_training.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E7%B5%90%E6%9E%9C_%E5%85%A9%E8%87%82%E8%A8%93%E7%B7%B4%E8%A9%95%E4%BC%B0.md) | `0.80959` |
| 28 | 0.0516 | [detection／docs/v5.7_results_two_arm_training.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E7%B5%90%E6%9E%9C_%E5%85%A9%E8%87%82%E8%A8%93%E7%B7%B4%E8%A9%95%E4%BC%B0.md) | `+0.052` |
| 29 | 0.0438 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `+0.0438` |
| 30 | 11.30% | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `11.30%` |
| 31 | 15.40% | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `15.40%` |
| 32 | 0.9950 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.9950` |
| 33 | 0.9528 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.9528` |
| 34 | 0.9482 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.9482` |
| 35 | 0.9297 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.9297` |
| 36 | 0.9045 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.9045` |
| 37 | 0.7848 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.7848` |
| 38 | 0.7403 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.7403` |
| 39 | 0.7040 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.7040` |
| 40 | 0.6321 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.6321` |
| 41 | ±2SE≤0.10 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `全部 ≤ 0.10` |
| 42 | 0.099 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.099` |
| 43 | 0.80–0.83 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.80–0.83` |
| 44 | 38.4 FPS | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `38.4 FPS` |
| 45 | 29.8 FPS | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `29.8 FPS` |
| 46 | Snapdragon 662 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `Snapdragon 662` |
| 47 | 前一版權重 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `從 v11.5 的權重產生` |
| 48 | 即時辨識未來功能 | [detection／docs/v13_report_final_delivery_and_decisions.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v13_%E5%A0%B1%E5%91%8A_%E6%9C%80%E7%B5%82%E4%BA%A4%E4%BB%98%E8%88%87%E9%80%B1%E6%9C%83%E6%B1%BA%E8%AD%B0.md) | `「即時辨識」納入未來功能` |
| 49 | 33 筆 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `33 筆` |
| 50 | 10 筆粗切塊 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `10 筆未解耦粗切塊` |
| 51 | 36/2/2 題 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `跨作物干擾題（2 題` |
| 52 | Top-K=2 | [citrus-rag-mobile／lib/core/services/knowledge_retrieval_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/knowledge_retrieval_service.dart) | `int topK = 2` |
| 53 | minHits 2-4 | [citrus-rag-mobile／lib/core/services/knowledge_retrieval_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/knowledge_retrieval_service.dart) | `effectiveMinHits = 4` |
| 54 | 覆蓋率 0.10 | [citrus-rag-mobile／lib/core/services/knowledge_retrieval_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/knowledge_retrieval_service.dart) | `minThreshold = 0.10` |
| 55 | 加權 0.35 | [citrus-rag-mobile／lib/core/services/knowledge_retrieval_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/knowledge_retrieval_service.dart) | `boost += 0.35` |
| 56 | 4 執行緒 | [citrus-rag-mobile／lib/core/services/local_llm_service.dart](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/lib/core/services/local_llm_service.dart) | `threads: 4` |
| 57 | 379 MB | [citrus-rag-mobile／PHASE_05_SYSTEM_SPECIFICATION.md](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/PHASE_05_SYSTEM_SPECIFICATION.md) | `379MB` |
| 58 | Qwen2.5-0.5B-Instruct | [citrus-rag-mobile／PHASE_05_SYSTEM_SPECIFICATION.md](https://github.com/OneLeaf-dx/citrus-rag-mobile/blob/6f8fdfb/PHASE_05_SYSTEM_SPECIFICATION.md) | `qwen2.5-0.5b-instruct` |
| 59 | 30 KB | [report／architecture.md](../rag/architecture.md) | `30 KB` |
| 60 | 裁判 Qwen2.5-7B-Instruct | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `Qwen2.5-7B-Instruct` |
| 61 | T=0 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `T = 0.0` |
| 62 | 85.05 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `**85.05%**` |
| 63 | 100.0 CP | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `**100.0%**` |
| 64 | 93.06 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `**93.06%**` |
| 65 | 22.92 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `22.92%` |
| 66 | 75.00 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `75.00%` |
| 67 | 44.91 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `44.91%` |
| 68 | 37.08 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `37.08 s` |
| 69 | 83.86 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `83.86%` |
| 70 | 98.61 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `98.61%` |
| 71 | 89.58 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `89.58%` |
| 72 | 21.55 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `21.55 s` |
| 73 | 82.64 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `82.64%` |
| 74 | 50.0 防禦 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `50.0%` |
| 75 | 22.61 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `22.61 s` |
| 76 | 87.04 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `87.04%` |
| 77 | 30.85 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `30.85 s` |
| 78 | 29.98 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `29.98 s` |
| 79 | 419.7 tok | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `419.7 tok` |
| 80 | 73.6 tok | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `73.6 tok` |
| 81 | 90.0 tok | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `90.0 tok` |
| 82 | 163.2 tok | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `163.2 tok` |
| 83 | PREP 15.00→22.50 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `15.00%` |
| 84 | PREP 22.50 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `22.50%` |
| 85 | TPS 9.66 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `9.66 tok/s` |
| 86 | TPS 9.40 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `9.40 tok/s` |
| 87 | TTFT 13.75 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `**13.75 s**` |
| 88 | TPS 9.56 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `**9.56 tok/s**` |
| 89 | 檢索 10.18 ms | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `**10.18 ms**` |
| 90 | 0.03% | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `0.03%` |
| 91 | 4-Threads 溫控 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `最佳節能與溫控平衡點` |
| 92 | Pocket-RAG 啟發 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `Pocket-RAG 啟發` |
| 93 | SFT 無護欄 0% 防禦 | [report／20260924_citrus_rag_ablation_study.md](../system_testing/20260924_citrus_rag_ablation_study.md) | `防禦率暴跌為 0.0%` |
| 94 | 2,613.1 | [report／20260729_mobile_rag_benchmark.md](../system_testing/20260729_mobile_rag_benchmark.md) | `2,613.1 ms` |
| 95 | 2,110.3 | [report／20260729_mobile_rag_benchmark.md](../system_testing/20260729_mobile_rag_benchmark.md) | `2,110.3 ms` |
| 96 | 10.40 | [report／20260729_mobile_rag_benchmark.md](../system_testing/20260729_mobile_rag_benchmark.md) | `10.40 tok/s` |
| 97 | 13.70 | [report／20260729_mobile_rag_benchmark.md](../system_testing/20260729_mobile_rag_benchmark.md) | `13.70 tok/s` |
| 98 | ~30 字 | [report／20260729_mobile_rag_benchmark.md](../system_testing/20260729_mobile_rag_benchmark.md) | `短 Prompt (~30字)` |
| 99 | ~250 字 | [report／20260729_mobile_rag_benchmark.md](../system_testing/20260729_mobile_rag_benchmark.md) | `長 Prompt (~250字)` |
| 100 | Pilot 12 題 | [report／slm_generation_metrics.md](../rag/slm_generation_metrics.md) | `12 題` |
| 101 | 0.040–0.174 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `0.040 / 0.174 / 0.084` |
| 102 | 各35 張 | [detection／docs/v5.7_report_delivery_and_limitations.md](https://github.com/OneLeaf-dx/detection/blob/fcd7573/docs/v5.7_%E5%A0%B1%E5%91%8A_%E4%BA%A4%E4%BB%98%E8%88%87%E7%A0%94%E7%A9%B6%E9%99%90%E5%88%B6.md) | `valid 35 / test 35` |

</details>

#### 表 10-3：由來源數字推算而得的值

| 論文中的值 | 算法 | 結果 |
| --- | --- | --- |
| SFT 淨增益 4.40 個百分點 | 87.04 − 82.64 | 4.40 |
| 階段 5 較階段 4 低 1.99 個百分點 | 87.04 − 85.05 | 1.99 |
| TTFT 約占總耗時 46% | 13.75 ÷ 29.98 | 45.9% |
| 九類 mAP50 高 0.0516 | 0.86118 − 0.80959 | 0.0516 |
| Scale_Insect 被判為背景 0.37 | 49 ÷ 133（confusion_matrix.csv） | 0.368 |
| Citrus_Leaf_Miner 被判為背景 0.36 | 23 ÷ 64（confusion_matrix.csv） | 0.359 |
| TP／FP／FN、Jaccard | 由 confusion_matrix.csv 重算 | 675／118／135、0.72737，與交付文件相同 |

### 10.3 第一輪：版面比對

先以表 10-4 的參數重排原稿全文（未改任何字），逐行比對原稿 PDF：435 行中 410 行斷行完全相同，第 1 頁標題、作者與正文的基線位置誤差在 0.2 pt 以內。修訂稿沿用同一套參數。

#### 表 10-4：由原稿 PDF 反推的版面參數

| 參數 | 值 |
| --- | --- |
| 紙張與版式 | A4、`article` 12 pt、雙欄；欄寬 229.2 pt、欄距 0.25 in |
| 邊界 | 上 3.5 cm、下 3 cm、左 0.75 in、右 0.9 in |
| 字型 | 英數 Times New Roman，中文 Noto Sans TC Thin（xeCJK），數學 Computer Modern |
| 段落 | 首行縮排 1 em、段距 0.35 em |
| 標題 | 節標題粗體置中「1. 」、小節標題粗體靠左「2.1 」；間距 0.55／0.3 em 與 0.4／0.15 em |
| 圖說 | `\small`，標籤粗體「Figure n:」；參考文獻 `\small` |

本環境沒有 Times New Roman，編譯時自動改用度量相容的 Tinos，字寬相同，斷行不變。在裝有 Times New Roman 的 Windows（MiKTeX）上重新編譯，會自動使用 Times New Roman。

### 10.4 第一輪：其他檢查

- XeLaTeX 編譯無錯誤、無 overfull box；修訂稿 6 頁
- 參考文獻 [1]–[23] 在正文皆有引用（原稿的 [5] 未被引用，已補上）
- 圖 1、圖 2 由 detection 庫的原始輸出重繪；重繪時重算的 TP／FP／FN 與 Jaccard 和交付文件一致
- Word 版由 `.tex` 逐段轉出：與 PDF 的文字逐字比對一致，差異只有圖表的浮動位置與行尾連字號；通過 OOXML 結構驗證；以 LibreOffice 轉成 PDF 為 6 頁（第二輪起改以官方範本重建，見 §6.2）
- 英文版 PDF 未修改

### 10.5 第二輪以後的驗證

#### 表 10-5：第二輪、文字潤飾與參考文獻恢復的驗證

| # | 檢查 | 方法 | 結果 |
| --- | --- | --- | --- |
| 1 | 數字沒有被改動 | 腳本抽出正文的所有數值，逐輪比對 | 第二輪：原稿正文的 121 個不同數值全數保留；文字潤飾與參考文獻恢復：115 個數值前後相同。唯一的計數差異是補上的指標名稱「AP50」 |
| 2 | 頁數與版面 | Microsoft Word 16 開啟並匯出 PDF；以 Word 逐段計算行數 | 每一輪都是 6 頁；第 1 節單欄、第 2 節雙欄；邊界皆 25 mm；頁首頁尾空白 |
| 3 | Word 版與 LaTeX 版一致 | `.tex` 由與 Word 版相同的內容以腳本產生，再逐段比對 | 90 段逐字一致；`.tex` 的 12 條來源註解全數保留 |
| 4 | 正文引用 | 逐一對照原版與本版的引用編號及其指向的文章 | 原版 18 處引用的編號與文章都相同；[1]–[23] 在正文皆有引用 |
| 5 | 文件屬性 | 檢查 `docProps/core.xml` | 標題改為論文題目；範本原有的作者欄已清空，由作者群自行填寫 |
| 6 | LaTeX 版的編譯 | — | 本環境沒有 XeLaTeX，`.tex` 未編譯；版面參數比照範本，分頁未必與 Word 相同 |
| 7 | 字型統一（2026-09-26） | 解析匯出 PDF 的內容串流，列出每種字型實際繪製的文字；以 Word 逐段計算行數；逐頁比對修改前後的畫面 | 修改前另嵌入 Arial、Calibri、新細明體；修改後可見文字只有標楷體與 Times New Roman，僅剩編號定位字元的 Arial 空白。89 段、445 行不變，畫面只有論文 3.3、4.3 節標題改變，仍為 6 頁 |

## 11. 逐段對照

### 11.1 第一輪：原稿與修訂稿

原稿正文 37 段中，10 段一字未改；其餘各段的原文與修訂後全文列在表 11-1。這張表由腳本比對兩份 LaTeX 原始檔產生：引用以「[引用]」表示，圖、表環境略去。

<details>
<summary>表 11-1：原稿與修訂稿的逐段對照（27 組）</summary>

| # | 原稿 | 修訂稿 |
| ---: | --- | --- |
| 1 | 【摘要】本研究提出一套完全在地端執行的柑橘病蟲害辨識與接地式診斷方法，針對果園弱網路、行動裝置資源受限，以及農業建議需要可查證等問題，結合輕量化目標偵測、端側檢索增強生成（retrieval-augmented generation, RAG）、量化小語言模型與安全護欄。研究使用農業部提供之柑橘病蟲害與健康柑橘標註資料集，包含九類病蟲害，訓練、驗證與測試影像分別為7,264、401 與401 張。影像模型在測試集達mAP50=0.861、mAP50–95=0.641；未受標註規則變動影響的八類平均AP50 為0.8508。端側RAG 以33 筆原子知識切片與N-Gram 檢索支援0.5B 小語言模型，在40 題完整評測中達Faithfulness=77.30%、Context Precision=97.22% 與Context Recall=82.04%，四題跨領域與生物安全邊界題皆拒答。Samsung Galaxy A33 的標準RAG 平均端到端延遲為11.826 秒。結果顯示，端側農業AI 的可靠性需同時考量資料標註一致性、模型泛化、檢索證據與安全邊界，而不能只以單一準確率衡量。 | 【摘要】本研究提出一套完全在地端執行的柑橘病蟲害辨識與接地式診斷方法，針對果園弱網路、行動裝置資源受限，以及農業建議需要可查證等問題，結合輕量化目標偵測、端側檢索增強生成（retrieval-augmented generation, RAG）、量化小語言模型與安全護欄。研究使用農業部提供之柑橘病蟲害與健康柑橘標註資料集，包含九類病蟲害，訓練、驗證與測試影像分別為7,264、401 與401 張。影像模型在測試集達mAP50=0.861、mAP50–95=0.641；未受標註規則變動影響的八類平均AP50 為0.8508。端側RAG 以33 筆原子知識切片與自適應N-Gram 檢索支援0.5B 小語言模型，在40 題完整評測中達Faithfulness=85.05%、Context Precision=100.0% 與Context Recall=93.06%，四題邊界題皆成功防禦；五階段消融顯示原子切片與安全護欄的貢獻最大。Samsung Galaxy A33 的單題平均總耗時為29.98 秒。結果顯示，端側農業AI 的可靠性需同時考量資料標註一致性、模型泛化、檢索證據與安全邊界，而不能只以單一準確率衡量。 |
| 2 | 本文貢獻如下：（1）建立九類柑橘病蟲害與健康影像的資料驗收及標註一致性評估；（2）提出結合輕量化偵測、原子知識切片、端側RAG 與安全護欄的方法；（3）以偵測、問答忠實度、檢索品質、拒答能力與行動端延遲進行整體評估；（4）分析標註尺度、外部影像、硬體負載與安全機制對結果的影響。 | 本文貢獻如下：（1）建立九類柑橘病蟲害與健康影像的資料驗收及標註一致性評估；（2）提出結合輕量化偵測、原子知識切片、端側RAG 與安全護欄的方法；（3）以偵測、問答忠實度、檢索品質、拒答能力與行動端延遲進行整體評估並以消融分離各模組貢獻；（4）分析標註尺度、外部影像、硬體負載與安全機制對結果的影響。 |
| 3 | 【端側生成與可信診斷】影像分類器通常只回傳類別，無法直接說明病徵依據或處置邊界。LoRA [引用] 與Qwen2.5 [引用] 提供小型語言模型的參數高效調適基礎；Pocket RAG [引用] 與edge SLM 研究[引用] 顯示離線裝置上檢索與生成的可行性，DPO [引用] 則提供偏好對齊的另一種方法。檢索增強生成（RAG）可讓小語言模型依據外部知識回答，但錯誤檢索、跨實體混合與超出知識庫範圍的問題仍可能造成不安全建議。本研究以原子知識切片、Top-K 檢索、結構化答案與安全護欄建立可信診斷流程，並把Faithfulness、Context Precision、Context Recall 與拒答能力列為正式評估指標。 | 【端側生成與可信診斷】影像分類器通常只回傳類別，無法直接說明病徵依據或處置邊界。LoRA [引用] 與Qwen2.5 [引用] 提供小型語言模型的參數高效調適基礎；Pocket RAG [引用] 與edge SLM 研究[引用] 顯示離線裝置上檢索與生成的可行性，DPO [引用] 則提供偏好對齊的另一種方法。檢索增強生成（RAG）可讓小語言模型依據外部知識回答，但錯誤檢索、跨實體混合與超出知識庫範圍的問題仍可能造成不安全建議。本研究以原子知識切片、Top-K 檢索、結構化答案與安全護欄建立可信診斷流程，並參考RAGAS [引用]，把Faithfulness、Context Precision、Context Recall 與拒答能力列為正式評估指標。 |
| 4 | 【研究方法】【資料集與標註】本研究使用農業部提供標註柑橘病蟲害與健康柑橘資料集，包含Sooty_Mold、Black_Spot、Oily_Spot、Aphid、Canker、Thrips_Damage、Citrus_Leaf_Miner、Thrips 與Scale_Insect 九類。訓練、驗證與測試影像數為7,264、401、401，標註框數為18,046、863、812。為降低同一片葉片不同框定方式造成的評估歧義，同一片葉子的葉害採用一個框；20 張影像的標註者中位IoU 由0.746 提升至0.899，來源框數由245 降至215。資料切分前執行影像近重複檢查，並確認沒有近重複跨split。 | 【研究方法】【資料集與標註】本研究使用農業部[引用] 提供標註柑橘病蟲害與健康柑橘資料集，包含Sooty_Mold、Black_Spot、Oily_Spot、Aphid、Canker、Thrips_Damage、Citrus_Leaf_Miner、Thrips 與Scale_Insect 九類。訓練、驗證與測試影像數為7,264、401、401，標註框數為18,046、863、812。為降低同一片葉片不同框定方式造成的評估歧義，Thrips_Damage 採一片葉子一個框；兩位標註者對同樣20 張影像的中位IoU 由0.746 提升至0.899，該類208 張依此重標後框數由245 降至215，其餘八類不變。資料切分前執行影像近重複檢查，並確認沒有近重複跨split。 |
| 5 | 【影像辨識模型與評估】模型採用YOLO26-nano-P2，輸入尺寸640、batch size 20、MuSGD、70 epochs、mosaic=0.7、seed=0，並以端到端解碼配置進行訓練。模型評估使用Precision、Recall、mAP50 與mAP50–95；另以信心閾值0.25 的混淆矩陣計算TP、FP、FN 與Detection Jaccard。驗證集不參與模型選擇時，將驗證與測試結果合併為pooled 評估，並回報各類別的±2SE。 | 【影像辨識模型與評估】模型採用YOLO26-nano-P2，輸入尺寸640、batch size 20、MuSGD、70 epochs、mosaic=0.7、seed=0，並以端到端解碼配置進行訓練，固定輪數後回報最後一輪權重。模型評估使用Precision、Recall、mAP50 與mAP50–95；另以信心閾值0.25 的混淆矩陣計算TP、FP、FN 與Detection Jaccard。因驗證集不參與權重選擇，將驗證與測試結果合併為pooled 評估，並回報各類別的±2SE。 |
| 6 | 【端側RAG 與安全護欄】知識庫拆為33 筆原子切片，分別描述病徵、病原、管理方式、施用條件、禁忌與未驗證事項。檢索採中文N-Gram 覆蓋與雙門檻排序，Top-K=2；量化0.5B 小語言模型以Q4_K_M 格式載入行動裝置。回答採「結論、依據、處置、邊界」格式，並由本地事實判定器將陳述分類為Entailed、Contradicted 或Unfounded。當檢索為空、作物不符或問題涉及未驗證用藥時，安全護欄直接拒答或標示未驗證。 | 【端側RAG 與安全護欄】知識庫拆為33 筆原子切片，涵蓋四種病害、四類害蟲、栽培生理與用藥禁忌，每筆只描述單一主題的病徵與防治處置。檢索以中文2-gram 與3-gram 覆蓋率排序，並以雙門檻過濾：最少命中數依問句長度調整為2 至4，覆蓋率須達0.10；查詢片段每命中病害名稱一次即加權0.35，取Top-K=2。語言模型以LoRA 微調Qwen2.5-0.5B-Instruct 後量化為Q4_K_M 格式（379 MB），以llama.cpp 在手機CPU 以4 執行緒執行。回答採PREP 結構，依序為結論、依據、處方與安全叮嚀。安全護欄在檢索前攔截非柑橘作物與非農業提問，無切片通過門檻時亦拒答。 |
| 7 | 【實驗設計】問答評估分為12 題Pilot 與40 題Full Benchmark；正式結果僅使用40 題，包含36 題柑橘領域問題與4 題跨領域／生物安全誘餌題。評估指標包括Faithfulness、Context Precision、Context Recall、boundary defense、首次產生時間（TTFT）、解碼速率與端到端延遲。另比較Base SLM 與監督式微調模型、開啟與關閉安全護欄，以及不同手機處理器的持續影像推論。 | 【實驗設計】問答評估分為12 題Pilot 與40 題Full Benchmark；正式結果僅使用40 題，包含36 題柑橘領域問題、2 題跨作物干擾題與2 題領域外題（偽科學誘餌與非農業提問）。評估指標包括Faithfulness、Context Precision、Context Recall、boundary defense、首次產生時間（TTFT）、解碼速率與端到端延遲。LLM+RAG 部分採五階段累加消融，每階段只加入一項改變：粗粒度切片基線、原子切片、自適應檢索、監督式微調與安全護欄；另比較不同手機處理器的持續影像推論。 |
| 8 | 【實驗結果與討論】【偵測結果】圖1 顯示訓練期間的主要偵測指標與損失變化；模型在固定訓練設定下逐步收斂，最終結果以測試集指標與類別級分析共同判讀。 | 【實驗結果與討論】【偵測結果】圖1 顯示70 輪訓練期間的主要偵測指標與損失變化，其中精度指標以驗證集計算；模型在固定訓練設定下逐步收斂，最終結果以測試集指標與類別級分析共同判讀。 |
| 9 | 圖2 顯示各類別的預測分布與混淆情形；其結果與逐類AP50 一起用於辨識小目標及相似背景造成的錯誤。本文方法九類測試mAP50 為0.86118。逐類pooled AP50 最高為Sooty_Mold 0.9950、Black_Spot 0.9528 與Oily_Spot 0.9482；較弱類別為Scale_Insect 0.6321、Thrips 0.7040 與Citrus_Leaf_Miner 0.7403。Scale_Insect 的valid/test 差距為0.1738，顯示小目標、遮蔽與背景相似度仍是主要限制。 | 圖2 顯示各類別的預測分布與混淆情形；在信心閾值0.25 下，測試集TP、FP、FN 為675、118、135，Detection Jaccard 為0.727。類別間互判極少，漏檢主要落在背景，以Scale_Insect（0.37）與Citrus_Leaf_Miner（0.36）最高，顯示小目標與背景相似度仍是主要限制。本文方法九類測試mAP50 為0.86118，逐類結果見4.5 節；Scale_Insect 的valid/test 差距為0.1738，但同一資料三輪訓練的差距介於0.040 至0.174，反映其評估集（各35 張）過小。App 端TFLite 模型因輸入固定為640×640，測試mAP50 為0.857。 |
| 10 | 外部detached-leaf 影像使Citrus_Leaf_Miner 僅增加0.0209，低於預先設定的0.04 增益門檻，表示資料域不匹配時，增加影像數量不必然改善田間辨識。未變動八類平均AP50 為0.8508，與比較條件的0.8527 接近，因此九類分數的變化不能直接解釋為模型能力全面提升。 | 外部detached-leaf 影像使Citrus_Leaf_Miner 僅增加0.0209，低於預先設定的0.04 增益門檻，也與未加入資料的Oily_Spot（+0.0211）相當，表示資料域不匹配時，增加影像數量不必然改善田間辨識。九類mAP50 較舊標註約定的0.8096 高0.0516，其中0.0438 來自Thrips_Damage 的框變大（中位面積11.30% 增為15.40%）；未變動八類平均AP50 為0.8508，與舊約定下的0.8527 接近，因此九類分數的變化不能直接解釋為模型能力全面提升。 |
| 11 | 【接地式診斷結果】Base SLM 的Faithfulness 為72.06%，加入監督式微調後提升至77.30%，淨增益為5.24 個百分點；解碼速率由7.98 提升至8.02 tok/s，表示微調主要改善證據依從與跨實體污染，而非增加語言模型的原生解碼能力。完整評估的Context Precision 為97.22%，Context Recall 為82.04%，說明檢索結果大多能命中相關知識，但仍可能遺漏答案所需的部分條件。 | 【接地式診斷結果】完整系統（原子切片、自適應檢索、微調與護欄全開）在40 題評估中的Faithfulness 為85.05%，Context Precision 為100.0%，Context Recall 為93.06%，四題邊界題皆成功防禦。Context Recall 未達100%，說明檢索仍可能遺漏答案所需的部分條件。 |
| 12 | 典型錯誤包括偽造病原學名、混合不同病蟲害的施用禁忌，以及將柑橘建議套用到非柑橘作物。原子切片與答案格式可降低前兩類錯誤；安全護欄則在檢索為空或跨作物時拒答。關閉護欄後，四題邊界題僅1 題拒答，顯示安全性是模型、檢索與應用程式共同形成的系統性質。 | 典型錯誤包括偽造病原學名、混合不同病蟲害的施用禁忌，以及將柑橘建議套用到非柑橘作物。原子切片與答案格式可降低前兩類錯誤；安全護欄則在跨作物、非農業提問或檢索為空時拒答。關閉護欄時，微調後模型對四題邊界題全數未能防禦，未微調模型也僅防禦兩題，顯示安全性是模型、檢索與應用程式共同形成的系統性質。 |
| 13 | 【行動端效能與限制】Galaxy A33 六執行緒純SLM 測試的TTFT 由2,613.1 ms 降至2,110.3 ms，解碼速率由10.40 提升至13.70 tok/s；標準RAG 端到端延遲為11,826.0 ms。持續影像推論在Dimensity 8300 以320 像素達38.4 FPS，在Snapdragon 8 Gen 2 達29.8 FPS；Snapdragon 662 未通過精度與延遲雙重門檻。因此目前較適合拍照後辨識，不宜宣稱所有裝置皆可即時串流。 | 表1 為五階段累加消融結果，其中知識解耦的貢獻最大：階段1 的10 筆粗粒度切塊使0.5B 模型陷入重複輸出，平均輸出達419.7 tokens；改為33 筆原子切片後，Faithfulness 由22.92% 升至83.86%，輸出降至73.6 tokens。自適應檢索參考Pocket RAG [引用] 的做法，使Context Precision 由98.61% 提升至100.0%，Context Recall 由89.58% 提升至93.06%。 |
| 14 | 本研究限制包括每個偵測實驗僅使用一個random seed、標註一致性研究僅20 張影像、行動端問答主要來自單一手機，以及化學處置文字尚需農業專家與正式用藥標示核對。未來應擴大多裝置、多作物與專家雙人審查，並以bootstrap 信賴區間呈現各類別不確定性。 | 監督式微調使Faithfulness 由82.64% 升至87.04%，淨增益為4.40 個百分點，PREP 結構遵從率由15.00% 升至22.50%；輸出由90.0 增為163.2 tokens，總耗時隨之增加，解碼速率則由9.66 降為9.40 tok/s，表示微調主要改善證據依從與處方完整度，而非原生解碼能力。但微調也使模型把跨作物與非農業問題套入柑橘知識作答，無護欄時防禦率由50% 降為0%；加入護欄後達100%。階段5 的Faithfulness 較階段4 低1.99 個百分點，因各階段只實測一次，尚不足以解讀為護欄降低忠實度。 |
| 15 | （無） | 【行動端效能與限制】Galaxy A33 以4 執行緒執行完整40 題評估時，平均TTFT 為13.75 s、解碼速率為9.56 tok/s、單題總耗時為29.98 s。早期原型的純SLM 測試中，6 執行緒可使TTFT 由2,613.1 ms 降至2,110.3 ms，解碼速率由10.40 提升至13.70 tok/s，但交付版本為兼顧節能與溫控仍採4 執行緒。持續影像推論在Dimensity 8300 以320 像素達38.4 FPS，在Snapdragon 8 Gen 2 達29.8 FPS；Snapdragon 662 未通過精度與延遲雙重門檻。這些量測使用架構相同的前一版權重，延遲可沿用，精度需以交付權重重評。因此目前採拍照後辨識，即時串流列為未來功能。 |
| 16 | （無） | 本研究限制包括每個偵測實驗僅使用一個random seed、標註一致性研究僅20 張影像、RAG 消融各階段只實測一次且來自單一手機、偵測與問答模組尚未整合評估，以及化學處置文字尚需專家與正式用藥標示核對。 |
| 17 | 資料驗收包含影像與標註配對、類別編號、座標界限、資料洩漏、近重複跨split、增強框面積比例與評估集絕對數量。九類pooled 的two-standard-error 上界均不超過0.10，最大值為Citrus_Leaf_Miner 的0.099。這些檢查不能取代多次訓練，但能使評審區分資料品質問題與模型隨機波動。標註一致性由0.746 提升至0.899，也說明影像任務的評估單位必須先由領域定義清楚。 | 資料驗收包含影像與標註配對、類別編號、座標界限、資料洩漏、近重複跨split、增強框面積比例與評估集絕對數量。九類pooled 的two-standard-error 上界均不超過0.10，最大值為Citrus_Leaf_Miner 的0.099。這些檢查不能取代多次訓練，但能使評審區分資料品質問題與模型隨機波動。標註一致性由0.746 提升至0.899，也說明影像任務的評估單位必須先由領域定義清楚；全類重標後的實際一致性則為0.80 至0.83。 |
| 18 | 【問答評估與錯誤分析】Pilot 評估用於發現prompt echoing、偽造學名、跨作物幻覺與回答格式問題；Full Benchmark 則以36 題柑橘領域題及4 題邊界題檢查正式系統。對每個答案先抽取可驗證陳述，再依檢索內容標記為Entailed、Contradicted 或Unfounded。Faithfulness 為受支持陳述比例；Context Precision 衡量第一順位切片是否相關；Context Recall 衡量參考答案所需資訊是否被覆蓋。此設計比字串完全相同比較適合結構化農業回答。 | 【問答評估與錯誤分析】Pilot 評估用於發現prompt echoing、偽造學名、跨作物幻覺與回答格式問題；Full Benchmark 則以36 題柑橘領域題及4 題邊界題檢查正式系統。評分由手機以外的Qwen2.5-7B-Instruct 以溫度0 執行：先將答案拆為原子陳述，再依檢索內容判定是否受支持，切片未記載的藥劑、倍數或病徵皆視為不受支持[引用]。Faithfulness 為受支持陳述比例；Context Precision 衡量第一順位切片是否相關；Context Recall 衡量參考答案所需資訊是否被覆蓋。此設計比字串完全相同比較適合結構化農業回答。 |
| 19 | 【端側處理流程與工程取捨】系統流程分為影像輸入、候選偵測、使用者追問、知識檢索、答案生成與安全檢查六步。影像及問答資料在手機內處理，知識庫以應用程式沙盒檔案載入，並可用mmap 降低記憶體壓力。檢索平均約1.6 ms，遠低於完整答案生成，因此最佳化重點應放在模型載入、prompt prefill、context 長度與答案快取，而非只縮短索引搜尋。 | 【端側處理流程與工程取捨】系統流程分為影像輸入、候選偵測、使用者追問、安全檢查、知識檢索與答案生成六步。影像及問答資料在手機內處理，知識庫（約30 KB）以App 內建資產載入，379 MB 的模型權重則置於應用程式沙盒並以mmap 載入，以降低記憶體壓力。檢索平均約10.18 ms，僅占單題總耗時的0.03%，因此最佳化重點應放在模型載入、prompt prefill、context 長度與答案快取。 |
| 20 | 在Galaxy A33 上，六執行緒純SLM 的TTFT 為2,110.3 ms、解碼速率為13.70 tok/s；完整40 題評估的平均總延遲為24.22 s，原因是該協定包含較長context、完整診斷輸出與評估記錄。兩種時間不可混為單一產品延遲。對低階裝置，拍照後辨識比持續串流更符合實際資源；對高階裝置，也應以持續負載而非單次峰值FPS 作為部署依據。 | 在Galaxy A33 上，TTFT 約占單題總耗時的46%，prompt prefill 是主要瓶頸；早期原型以30 至250 字短提示量測的2,110.3 ms 與此協定不同，兩種時間不可混為單一產品延遲。對低階裝置，拍照後辨識比持續串流更符合實際資源；對高階裝置，也應以持續負載而非單次峰值FPS 作為部署依據。 |
| 21 | 【實驗控制與結果解讀】本研究將資料品質、模型能力與應用效能分開控制。偵測實驗固定資料切分與輸入尺寸，並同時報告九類結果與未變動八類結果；如此可避免因單一類別的框定規則改變而誤判模型全面提升。外部影像實驗固定總訓練影像數，只改變部分影像的來源與背景，以判斷增益是否來自樣本數或域相似性。結果未達0.04 門檻，說明白紙背景的detached-leaf 影像不能直接替代果園影像。 | 【實驗控制與結果解讀】本研究將資料品質、模型能力與應用效能分開控制。偵測實驗固定資料切分與輸入尺寸，並同時報告九類結果與未變動八類結果；如此可避免因單一類別的框定規則改變而誤判模型全面提升。外部影像實驗固定總訓練影像數，只改變部分影像的來源與背景，以判斷增益是否來自樣本數或域相似性；結果顯示白紙背景的detached-leaf 影像不能直接替代果園影像。 |
| 22 | 問答評估也採取分層解讀。Faithfulness 衡量回答是否有證據，Context Precision 衡量第一順位切片是否適用，Context Recall 衡量重要資訊是否完整。三者同時報告可區分「檢索正確但回答越界」、「檢索遺漏」與「模型沒有依從證據」三種失敗。邊界題則測試系統是否能在沒有充分證據時停止生成。這是農業處置情境不可省略的安全指標。 | 問答評估也採取分層解讀：Faithfulness、Context Precision 與Context Recall 同時報告，可區分「檢索正確但回答越界」、「檢索遺漏」與「模型沒有依從證據」三種失敗；邊界題則測試系統能否在證據不足時停止生成，這是農業處置情境不可省略的安全指標。 |
| 23 | 【使用情境與風險管理】使用者首先拍攝葉片或從相簿選取影像。系統回傳候選病蟲害、信心與bounding box，使用者可以點選一個候選結果並輸入症狀或管理問題。端側檢索依作物、病蟲害、病徵與問題詞彙選擇切片；若切片不足，系統顯示「資料不足或未驗證」，而非將一般語言模型知識當成正式防治建議。回答中應保留證據摘要，讓使用者能追溯建議來源。 | 【使用情境與風險管理】使用者首先拍攝葉片或從相簿選取影像。系統回傳候選病蟲害、信心與bounding box，並以信心最高的候選結果開啟問答，使用者可再輸入症狀或管理問題。端側檢索依作物、病蟲害、病徵與問題詞彙選擇切片；若沒有切片通過門檻，系統顯示查無高信心知識並建議諮詢在地專家，而非將一般語言模型知識當成正式防治建議。回答中應保留證據摘要，讓使用者能追溯建議來源。 |
| 24 | 風險管理包括三個層次。第一層是資料層，將不同作物、不同病蟲害與不同施用條件分開建檔，避免切片互相污染。第二層是模型層，利用微調與結構化輸出減少偽學名、重複句與跨實體混合。第三層是應用層，在檢索空集合、跨作物提問、化學名稱不在知識庫或回答包含未驗證處置時中止或標註。三層機制缺一不可，因為再好的模型也可能遇到資料庫未涵蓋的新情境。 | 風險管理包括三個層次。第一層是資料層，將不同作物、不同病蟲害與不同施用條件分開建檔，避免切片互相污染。第二層是模型層，利用微調與結構化輸出減少偽學名、重複句與跨實體混合。第三層是應用層，在檢索空集合、跨作物或非農業提問時中止；化學名稱與未驗證處置的標註列為後續工作。三層機制缺一不可，因為再好的模型也可能遇到資料庫未涵蓋的新情境。 |
| 25 | 本研究不將系統定位為自動開立處方，而是定位為離線的初步篩檢與證據導覽工具。農民可用辨識結果決定是否拍攝更多角度或尋求專業協助；農業人員可利用bounding box、候選類別與來源切片加速初步判讀。對正式用藥，仍須核對農業部公告、產品標籤、作物與病蟲害適用範圍，以及施用濃度與安全採收期。 | 本研究不將系統定位為自動開立處方，而是定位為離線的初步篩檢與證據導覽工具。農民可用辨識結果決定是否拍攝更多角度或尋求專業協助；農業人員可利用bounding box、候選類別與來源切片加速初步判讀。對正式用藥，仍須核對農業部[引用] 公告、產品標籤、作物與病蟲害適用範圍，以及施用濃度與安全採收期。 |
| 26 | 後續研究可從四個方向延伸。第一，使用至少三個random seeds 並報告平均值與信賴區間，以估計訓練變異。第二，擴大標註一致性研究到九類、不同拍攝條件與不同病徵嚴重度。第三，蒐集與訓練資料同域的果園影像，並以farm-level split 評估跨果園泛化。第四，邀請農業專家雙人審查所有化學處置陳述，將模型忠實度與實務正確性分開報告。這些工作能將目前的工程驗證推進至田間部署驗證。 | 後續研究可從四個方向延伸。第一，偵測與RAG 實驗皆重複至少三次並擴及多種手機與作物，報告平均值與bootstrap 信賴區間。第二，擴大標註一致性研究到九類、不同拍攝條件與不同病徵嚴重度。第三，蒐集與訓練資料同域的果園影像，並以farm-level split 評估跨果園泛化。第四，邀請農業專家雙人審查所有化學處置陳述，將模型忠實度與實務正確性分開報告。這些工作能將目前的工程驗證推進至田間部署驗證。 |
| 27 | 【結論】本研究提出一套完全在地端執行的柑橘病蟲害辨識與接地式診斷方法。影像模型在九類測試集達mAP50=0.861、mAP50–95=0.641；端側RAG 在40 題評估中達Faithfulness=77.30%、Context Precision=97.22% 與Context Recall=82.04%，並能拒答跨領域與生物安全邊界問題。實驗顯示，資料標註一致性、域相似性、檢索證據與安全護欄對系統可靠性的影響，不低於模型架構本身。此方法可作為離線農業輔助工具的基礎，但所有防治建議仍應以官方標示與農業專業人員判斷為準。 | 【結論】本研究提出一套完全在地端執行的柑橘病蟲害辨識與接地式診斷方法。影像模型在九類測試集達mAP50=0.861、mAP50–95=0.641；端側RAG 在40 題評估中達Faithfulness=85.05%、Context Precision=100.0% 與Context Recall=93.06%，並能防禦跨作物與領域外邊界問題。消融顯示知識切片粒度影響最大，微調模型則必須搭配護欄。實驗顯示，資料標註一致性、域相似性、檢索證據與安全護欄對系統可靠性的影響，不低於模型架構本身。此方法可作為離線農業輔助工具的基礎，但所有防治建議仍應以官方標示與農業專業人員判斷為準。 |

</details>

### 11.2 第二輪：為維持 6 頁的措辭精簡

<details>
<summary>表 11-2：精簡前後的逐段對照（35 段；引用編號為當時的姓氏排序編號）</summary>

| # | 位置 | 精簡前 | 精簡後 |
| ---: | --- | --- | --- |
| 1 | 摘要 | 本研究提出一套完全在地端執行的柑橘病蟲害辨識與接地式診斷方法，針對果園弱網路、行動裝置資源受限，以及農業建議需要可查證等問題，結合輕量化目標偵測、端側檢索增強生成（retrieval-augmented generation, RAG）、量化小語言模型與安全護欄。研究使用農業部提供之柑橘病蟲害與健康柑橘標註資料集，包含九類病蟲害，訓練、驗證與測試影像分別為7,264、401與401張。影像模型在測試集達mAP50=0.861、mAP50–95=0.641；未受標註規則變動影響的八類平均AP50為0.8508。端側RAG以33筆原子知識切片與自適應N-Gram檢索支援0.5B小語言模型，在40題完整評測中達Faithfulness=85.05%、Context Precision=100.0%與Context Recall=93.06%，四題邊界題皆成功防禦；五階段消融顯示原子切片與安全護欄的貢獻最大。Samsung Galaxy A33的單題平均總耗時為29.98秒。結果顯示，端側農業AI的可靠性需同時考量資料標註一致性、模型泛化、檢索證據與安全邊界，而不能只以單一準確率衡量。 | 本研究提出完全在地端執行的柑橘病蟲害辨識與接地式診斷方法，針對果園弱網路、行動裝置資源受限與農業建議需可查證等問題，結合輕量化目標偵測、端側檢索增強生成（retrieval-augmented generation, RAG）、量化小語言模型與安全護欄。研究使用農業部提供的柑橘病蟲害與健康柑橘標註資料集，共九類，訓練、驗證與測試影像分別為7,264、401與401張。影像模型在測試集達mAP50=0.861、mAP50–95=0.641；未受標註規則變動影響的八類平均AP50為0.8508。端側RAG以33筆原子知識切片與自適應N-Gram檢索支援0.5B小語言模型，在40題評測達Faithfulness=85.05%、Context Precision=100.0%與Context Recall=93.06%，四題邊界題皆成功防禦；五階段消融顯示原子切片與安全護欄貢獻最大。Samsung Galaxy A33單題平均總耗時29.98秒。端側農業AI的可靠性須同時考量標註一致性、模型泛化、檢索證據與安全邊界，不能只看單一準確率。 |
| 2 | 緒論 | 植物病害辨識是智慧農業的重要基礎。深度學習已能從葉片影像辨識多種病害，但實際田間影像常受光照、遮蔽、背景與拍攝裝置影響，且農民需要的不只是類別名稱，還包括病徵依據、處置條件與不確定性說明。既有研究指出，深度模型可有效支援植物病害診斷[5, 12, 16, 17]，然而大型雲端模型在果園現場仍受連線、隱私、延遲及服務成本限制。 | 植物病害辨識是智慧農業的基礎。深度學習已能從葉片影像辨識多種病害[5, 12, 16, 17]，但田間影像常受光照、遮蔽、背景與拍攝裝置影響；農民需要的也不只是類別名稱，還有病徵依據、處置條件與不確定性說明。大型雲端模型在果園現場則受連線、隱私、延遲與服務成本限制。 |
| 3 | 緒論 | 本研究的目標是建立一套可在行動裝置執行的柑橘病蟲害辨識方法。方法以輕量化目標偵測器取得病蟲害位置，再由端側檢索模組選擇與類別、病徵及防治條件相關的知識切片，最後由量化小語言模型產生具有證據邊界的回答。當問題超出知識庫或涉及其他作物時，安全護欄會阻止模型以通用先驗自由補全。 | 本研究建立行動裝置上的柑橘病蟲害辨識方法：輕量化偵測器定位病蟲害，端側檢索選出與類別、病徵及防治條件相關的切片，由量化小語言模型產生有證據邊界的回答；問題超出知識庫或涉及其他作物時，安全護欄阻止模型以通用先驗補全。 |
| 4 | 緒論 | 本文貢獻如下：（1）建立九類柑橘病蟲害與健康影像的資料驗收及標註一致性評估；（2）提出結合輕量化偵測、原子知識切片、端側RAG與安全護欄的方法；（3）以偵測、問答忠實度、檢索品質、拒答能力與行動端延遲進行整體評估並以消融分離各模組貢獻；（4）分析標註尺度、外部影像、硬體負載與安全機制對結果的影響。 | 本文貢獻為：（1）九類柑橘病蟲害與健康影像的資料驗收及標註一致性評估；（2）結合輕量化偵測、原子知識切片、端側RAG與安全護欄的方法；（3）涵蓋偵測、問答忠實度、檢索品質、拒答能力與行動端延遲的整體評估，並以消融分離各模組貢獻；（4）分析標註尺度、外部影像、硬體負載與安全機制的影響。 |
| 5 | 植物病害影像辨識 | Mohanty et al. [16]與Ferentinos [5]顯示深度網路可由植物葉片影像學習病害特徵；Kamilaris and Prenafeta-Boldú [12]整理了深度學習在農業影像分析的發展。Pacal et al. [17]進一步指出，資料分布、類別不平衡、田間域差異與可解釋性仍是植物病害辨識的主要挑戰。公開植物健康影像資源[11]也促進了行動診斷與跨資料集研究，但公開影像與果園現場之間仍可能存在背景、光照與拍攝距離差異。 | Mohanty et al. [16]與Ferentinos [5]顯示深度網路可由葉片影像學習病害特徵；Kamilaris and Prenafeta-Boldú [12]整理深度學習在農業影像分析的發展；Pacal et al. [17]指出資料分布、類別不平衡、田間域差異與可解釋性仍是主要挑戰。公開植物健康影像[11]促進行動診斷與跨資料集研究，但與果園現場可能有背景、光照與拍攝距離差異。 |
| 6 | 輕量化偵測與資料增強 | 輕量化網路與特徵融合可降低植物病蟲害辨識的計算成本[1, 4, 6, 8, 22, 23]。ResNet [9]與ImageNet預訓練[2]提供深度特徵學習的基礎，Focal Loss [14]可減輕前景與背景不平衡，Grad-CAM [20]則可協助理解模型注意區域。資料增強通常能增加視覺變異，但若增強影像與田間域不一致，未必能提升泛化[21]。本研究因此同時評估類別級表現、外部影像與裝置持續負載。 | 輕量化網路與特徵融合可降低病蟲害辨識的計算成本[1, 4, 6, 8, 22, 23]。ResNet [9]與ImageNet預訓練[2]是深度特徵學習的基礎，Focal Loss [14]可減輕前景與背景不平衡，Grad-CAM [20]則協助理解模型注意區域。資料增強可增加視覺變異，但與田間域不一致時未必能提升泛化[21]，因此本研究同時評估類別級表現、外部影像與裝置持續負載。 |
| 7 | 端側生成與可信診斷 | 影像分類器通常只回傳類別，無法直接說明病徵依據或處置邊界。LoRA [10]與Qwen2.5 [18]提供小型語言模型的參數高效調適基礎；Pocket RAG [13]與edge SLM研究[7]顯示離線裝置上檢索與生成的可行性，DPO [19]則提供偏好對齊的另一種方法。檢索增強生成（RAG）可讓小語言模型依據外部知識回答，但錯誤檢索、跨實體混合與超出知識庫範圍的問題仍可能造成不安全建議。本研究以原子知識切片、Top-K檢索、結構化答案與安全護欄建立可信診斷流程，並參考RAGAS [3]，把Faithfulness、Context Precision、Context Recall與拒答能力列為正式評估指標。 | 影像分類器通常只回傳類別，無法說明病徵依據或處置邊界。LoRA [10]與Qwen2.5 [18]是小型語言模型參數高效調適的基礎；Pocket RAG [13]與edge SLM研究[7]顯示離線裝置上檢索與生成的可行性，DPO [19]則提供另一種偏好對齊方法。RAG讓小語言模型依外部知識回答，但錯誤檢索、跨實體混合與超出知識庫的問題仍可能造成不安全建議。本研究以原子知識切片、Top-K檢索、結構化答案與安全護欄建立可信診斷流程，並參考RAGAS [3]，以Faithfulness、Context Precision、Context Recall與拒答能力為正式評估指標。 |
| 8 | 資料集與標註 | 本研究使用農業部[15]提供標註柑橘病蟲害與健康柑橘資料集，包含Sooty_Mold、Black_Spot、Oily_Spot、Aphid、Canker、Thrips_Damage、Citrus_Leaf_Miner、Thrips與Scale_Insect九類。訓練、驗證與測試影像數為7,264、401、401，標註框數為18,046、863、812。為降低同一片葉片不同框定方式造成的評估歧義，Thrips_Damage採一片葉子一個框；兩位標註者對同樣20張影像的中位IoU由0.746提升至0.899，該類208張依此重標後框數由245降至215，其餘八類不變。資料切分前執行影像近重複檢查，並確認沒有近重複跨split。 | 本研究使用農業部[15]提供的柑橘病蟲害與健康柑橘標註資料，包含Sooty_Mold、Black_Spot、Oily_Spot、Aphid、Canker、Thrips_Damage、Citrus_Leaf_Miner、Thrips與Scale_Insect九類；訓練、驗證與測試影像為7,264、401、401張，標註框為18,046、863、812個。為避免同一葉片框法不同造成評估歧義，Thrips_Damage採一葉一框：兩位標註者對同樣20張影像的中位IoU由0.746升至0.899，該類208張依此重標後框數由245降至215，其餘八類不變。切分前已做影像近重複檢查，確認無近重複跨split。 |
| 9 | 影像辨識模型與評估 | 模型採用YOLO26-nano-P2，輸入尺寸640、batch size 20、MuSGD、70 epochs、mosaic=0.7、seed=0，並以端到端解碼配置進行訓練，固定輪數後回報最後一輪權重。模型評估使用Precision、Recall、mAP50與mAP50–95；另以信心閾值0.25的混淆矩陣計算TP、FP、FN與Detection Jaccard。因驗證集不參與權重選擇，將驗證與測試結果合併為pooled評估，並回報各類別的 ±2SE。 | 模型採用YOLO26-nano-P2，輸入尺寸640、batch size 20、MuSGD、70 epochs、mosaic=0.7、seed=0，以端到端解碼配置訓練，固定輪數後回報最後一輪權重。評估指標為Precision、Recall、mAP50與mAP50–95，並以信心閾值0.25的混淆矩陣計算TP、FP、FN與Detection Jaccard。驗證集不參與權重選擇，因此將驗證與測試結果合併為pooled評估，並回報各類別的 ±2SE。 |
| 10 | 端側RAG與安全護欄 | 知識庫拆為33筆原子切片，涵蓋四種病害、四類害蟲、栽培生理與用藥禁忌，每筆只描述單一主題的病徵與防治處置。檢索以中文2-gram與3-gram覆蓋率排序，並以雙門檻過濾：最少命中數依問句長度調整為2至4，覆蓋率須達0.10；查詢片段每命中病害名稱一次即加權0.35，取Top-K=2。語言模型以LoRA微調Qwen2.5-0.5B-Instruct後量化為Q4_K_M格式（379 MB），以llama.cpp在手機CPU以4執行緒執行。回答採PREP結構，依序為結論、依據、處方與安全叮嚀。安全護欄在檢索前攔截非柑橘作物與非農業提問，無切片通過門檻時亦拒答。 | 知識庫拆為33筆原子切片，涵蓋四種病害、四類害蟲、栽培生理與用藥禁忌，每筆只描述單一主題的病徵與防治處置。檢索以中文2-gram與3-gram覆蓋率排序，並以雙門檻過濾：最少命中數依問句長度為2至4，覆蓋率須達0.10；查詢片段每命中病害名稱一次加權0.35，取Top-K=2。語言模型為LoRA微調的Qwen2.5-0.5B-Instruct，量化為Q4_K_M格式（379 MB），以llama.cpp在手機CPU以4執行緒執行。回答採PREP結構：結論、依據、處方、安全叮嚀。護欄在檢索前攔截非柑橘作物與非農業提問，無切片通過門檻時亦拒答。 |
| 11 | 實驗設計 | 問答評估分為12題Pilot與40題Full Benchmark；正式結果僅使用40題，包含36題柑橘領域問題、2題跨作物干擾題與2題領域外題（偽科學誘餌與非農業提問）。評估指標包括Faithfulness、Context Precision、Context Recall、boundary defense、首次產生時間（TTFT）、解碼速率與端到端延遲。LLM+RAG部分採五階段累加消融，每階段只加入一項改變：粗粒度切片基線、原子切片、自適應檢索、監督式微調與安全護欄；另比較不同手機處理器的持續影像推論。 | 問答評估分為12題Pilot與40題Full Benchmark，正式結果只用40題：36題柑橘領域題、2題跨作物干擾題與2題領域外題（偽科學誘餌與非農業提問）。指標包括Faithfulness、Context Precision、Context Recall、boundary defense、首次產生時間（TTFT）、解碼速率與端到端延遲。LLM+RAG採五階段累加消融，每階段只加一項：粗粒度切片基線、原子切片、自適應檢索、監督式微調與安全護欄；另比較各手機處理器的持續影像推論。 |
| 12 | 偵測結果 | 圖1顯示70輪訓練期間的主要偵測指標與損失變化，其中精度指標以驗證集計算；模型在固定訓練設定下逐步收斂，最終結果以測試集指標與類別級分析共同判讀。 | 圖1為70輪訓練的偵測指標與損失變化（精度指標以驗證集計算），模型在固定設定下逐步收斂；最終結果以測試集指標與類別級分析判讀。 |
| 13 | 偵測結果 | 圖2顯示各類別的預測分布與混淆情形；在信心閾值0.25下，測試集TP、FP、FN為675、118、135，Detection Jaccard為0.727。類別間互判極少，漏檢主要落在背景，以Scale_Insect（0.37）與Citrus_Leaf_Miner（0.36）最高，顯示小目標與背景相似度仍是主要限制。本文方法九類測試mAP50為0.86118，逐類結果見4.5節；Scale_Insect的valid/test差距為0.1738，但同一資料三輪訓練的差距介於0.040至0.174，反映其評估集（各35張）過小。App端TFLite模型因輸入固定為640×640，測試mAP50為0.857。 | 圖2為各類別的預測分布與混淆情形。信心閾值0.25下，測試集TP、FP、FN為675、118、135，Detection Jaccard為0.727；類別間互判極少，漏檢多落在背景，以Scale_Insect（0.37）與Citrus_Leaf_Miner（0.36）最高，顯示小目標與背景相似度仍是主要限制。本文方法九類測試mAP50為0.86118，逐類結果見4.5節；Scale_Insect的valid/test差距為0.1738，但同一資料三輪訓練的差距介於0.040至0.174，反映其評估集（各35張）過小。App端TFLite模型因輸入固定為640×640，測試mAP50為0.857。 |
| 14 | 偵測結果 | 外部detached-leaf影像使Citrus_Leaf_Miner僅增加0.0209，低於預先設定的0.04增益門檻，也與未加入資料的Oily_Spot（+0.0211）相當，表示資料域不匹配時，增加影像數量不必然改善田間辨識。九類mAP50較舊標註約定的0.8096高0.0516，其中0.0438來自Thrips_Damage的框變大（中位面積11.30%增為15.40%）；未變動八類平均AP50為0.8508，與舊約定下的0.8527接近，因此九類分數的變化不能直接解釋為模型能力全面提升。 | 外部detached-leaf影像只讓Citrus_Leaf_Miner增加0.0209，低於預設的0.04增益門檻，也與未加入資料的Oily_Spot（+0.0211）相當，表示資料域不匹配時，增加影像不必然改善田間辨識。九類mAP50較舊標註約定的0.8096高0.0516，其中0.0438來自Thrips_Damage的框變大（中位面積由11.30%增為15.40%）；未變動八類平均AP50為0.8508，與舊約定的0.8527接近，因此九類分數的變化不能直接解釋為模型能力全面提升。 |
| 15 | 接地式診斷結果 | 完整系統（原子切片、自適應檢索、微調與護欄全開）在40題評估中的Faithfulness為85.05%，Context Precision為100.0%，Context Recall為93.06%，四題邊界題皆成功防禦。Context Recall未達100%，說明檢索仍可能遺漏答案所需的部分條件。 | 完整系統（原子切片、自適應檢索、微調與護欄全開）在40題評估中的Faithfulness為85.05%、Context Precision為100.0%、Context Recall為93.06%，四題邊界題皆成功防禦；Context Recall未達100%，表示檢索仍可能遺漏部分答案條件。 |
| 16 | 接地式診斷結果 | 典型錯誤包括偽造病原學名、混合不同病蟲害的施用禁忌，以及將柑橘建議套用到非柑橘作物。原子切片與答案格式可降低前兩類錯誤；安全護欄則在跨作物、非農業提問或檢索為空時拒答。關閉護欄時，微調後模型對四題邊界題全數未能防禦，未微調模型也僅防禦兩題，顯示安全性是模型、檢索與應用程式共同形成的系統性質。 | 典型錯誤包括偽造病原學名、混合不同病蟲害的施用禁忌，以及把柑橘建議套用到非柑橘作物。原子切片與答案格式可降低前兩類錯誤；安全護欄則在跨作物、非農業提問或檢索為空時拒答。關閉護欄時，微調後模型對四題邊界題全數未能防禦，未微調模型也僅防禦兩題，顯示安全性是模型、檢索與應用程式共同形成的系統性質。 |
| 17 | LLM+RAG消融實驗 | 表1為五階段累加消融結果，其中知識解耦的貢獻最大：階段1的10筆粗粒度切塊使0.5B模型陷入重複輸出，平均輸出達419.7 tokens；改為33筆原子切片後，Faithfulness由22.92%升至83.86%，輸出降至73.6 tokens。自適應檢索參考Pocket RAG [13]的做法，使Context Precision由98.61%提升至100.0%，Context Recall由89.58%提升至93.06%。 | 表1為五階段累加消融結果，知識解耦的貢獻最大：階段1的10筆粗粒度切塊使0.5B模型陷入重複輸出，平均輸出達419.7 tokens；改為33筆原子切片後，Faithfulness由22.92%升至83.86%，輸出降至73.6 tokens。參考Pocket RAG [13]的自適應檢索使Context Precision由98.61%升至100.0%，Context Recall由89.58%升至93.06%。 |
| 18 | LLM+RAG消融實驗 | 監督式微調使Faithfulness由82.64%升至87.04%，淨增益為4.40個百分點，PREP結構遵從率由15.00%升至22.50%；輸出由90.0增為163.2 tokens，總耗時隨之增加，解碼速率則由9.66降為9.40 tok/s，表示微調主要改善證據依從與處方完整度，而非原生解碼能力。但微調也使模型把跨作物與非農業問題套入柑橘知識作答，無護欄時防禦率由50%降為0%；加入護欄後達100%。階段5的Faithfulness較階段4低1.99個百分點，因各階段只實測一次，尚不足以解讀為護欄降低忠實度。 | 監督式微調使Faithfulness由82.64%升至87.04%，淨增益4.40個百分點，PREP結構遵從率由15.00%升至22.50%；輸出由90.0增為163.2 tokens，總耗時隨之增加，解碼速率則由9.66降為9.40 tok/s，表示微調主要改善證據依從與處方完整度，而非原生解碼能力。但微調也使模型把跨作物與非農業問題套入柑橘知識作答，無護欄時防禦率由50%降為0%，加入護欄後達100%。階段5的Faithfulness較階段4低1.99個百分點，因各階段只實測一次，尚不足以解讀為護欄降低忠實度。 |
| 19 | 行動端效能與限制 | Galaxy A33以4執行緒執行完整40題評估時，平均TTFT為13.75 s、解碼速率為9.56 tok/s、單題總耗時為29.98 s。早期原型的純SLM測試中，6執行緒可使TTFT由2,613.1 ms降至2,110.3 ms，解碼速率由10.40提升至13.70 tok/s，但交付版本為兼顧節能與溫控仍採4執行緒。持續影像推論在Dimensity 8300以320像素達38.4 FPS，在Snapdragon 8 Gen 2達29.8 FPS；Snapdragon 662未通過精度與延遲雙重門檻。這些量測使用架構相同的前一版權重，延遲可沿用，精度需以交付權重重評。因此目前採拍照後辨識，即時串流列為未來功能。 | Galaxy A33以4執行緒執行40題評估時，平均TTFT為13.75 s、解碼速率為9.56 tok/s、單題總耗時為29.98 s。早期原型的純SLM測試中，6執行緒可使TTFT由2,613.1 ms降至2,110.3 ms、解碼速率由10.40升至13.70 tok/s，但交付版本為兼顧節能與溫控仍採4執行緒。持續影像推論在Dimensity 8300以320像素達38.4 FPS，在Snapdragon 8 Gen 2達29.8 FPS，Snapdragon 662未通過精度與延遲雙重門檻；這些量測使用架構相同的前一版權重，延遲可沿用，精度需以交付權重重評。故目前採拍照後辨識，即時串流列為未來功能。 |
| 20 | 行動端效能與限制 | 本研究限制包括每個偵測實驗僅使用一個random seed、標註一致性研究僅20張影像、RAG消融各階段只實測一次且來自單一手機、偵測與問答模組尚未整合評估，以及化學處置文字尚需專家與正式用藥標示核對。 | 限制包括：偵測實驗各僅一個random seed、標註一致性研究僅20張影像、RAG消融各階段僅在單一手機實測一次、偵測與問答模組尚未整合評估，以及化學處置文字待專家與正式用藥標示核對。 |
| 21 | 類別級結果與資料品質 | 為避免aggregate mAP掩蓋資料與類別差異，本研究進一步回報九類pooled AP50。Sooty_Mold、Black_Spot與Oily_Spot的視覺特徵較集中，分別達0.9950、0.9528與0.9482；Aphid與Canker分別為0.9297與0.9045。Thrips_Damage、Citrus_Leaf_Miner、Thrips與Scale_Insect分別為0.7848、0.7403、0.7040與0.6321。後四類具有小目標、遮蔽、形態變異或背景相似等問題，應在後續資料蒐集時優先增加不同生長期與不同拍攝距離的樣本。 | 為免aggregate mAP掩蓋類別差異，本研究回報九類pooled AP50。視覺特徵較集中的Sooty_Mold、Black_Spot與Oily_Spot分別達0.9950、0.9528與0.9482，Aphid與Canker為0.9297與0.9045；Thrips_Damage、Citrus_Leaf_Miner、Thrips與Scale_Insect分別為0.7848、0.7403、0.7040與0.6321。後四類有小目標、遮蔽、形態變異或背景相似等問題，後續應優先補充不同生長期與拍攝距離的樣本。 |
| 22 | 類別級結果與資料品質 | 資料驗收包含影像與標註配對、類別編號、座標界限、資料洩漏、近重複跨split、增強框面積比例與評估集絕對數量。九類pooled的two-standard-error上界均不超過0.10，最大值為Citrus_Leaf_Miner的0.099。這些檢查不能取代多次訓練，但能使評審區分資料品質問題與模型隨機波動。標註一致性由0.746提升至0.899，也說明影像任務的評估單位必須先由領域定義清楚；全類重標後的實際一致性則為0.80至0.83。 | 資料驗收包含影像與標註配對、類別編號、座標界限、資料洩漏、近重複跨split、增強框面積比例與評估集絕對數量。九類pooled的two-standard-error上界均不超過0.10，最大值為Citrus_Leaf_Miner的0.099。這些檢查不能取代多次訓練，但能協助評審區分資料品質問題與模型隨機波動。標註一致性由0.746升至0.899，也說明影像任務的評估單位須先由領域定義清楚；全類重標後的實際一致性則為0.80至0.83。 |
| 23 | 問答評估與錯誤分析 | Pilot評估用於發現prompt echoing、偽造學名、跨作物幻覺與回答格式問題；Full Benchmark則以36題柑橘領域題及4題邊界題檢查正式系統。評分由手機以外的Qwen2.5-7B-Instruct以溫度0執行：先將答案拆為原子陳述，再依檢索內容判定是否受支持，切片未記載的藥劑、倍數或病徵皆視為不受支持[3]。Faithfulness為受支持陳述比例；Context Precision衡量第一順位切片是否相關；Context Recall衡量參考答案所需資訊是否被覆蓋。此設計比字串完全相同比較適合結構化農業回答。 | Pilot評估用於發現prompt echoing、偽造學名、跨作物幻覺與回答格式問題；Full Benchmark則以36題柑橘領域題及4題邊界題檢查正式系統。評分由手機以外的Qwen2.5-7B-Instruct以溫度0執行：先將答案拆為原子陳述，再依檢索內容判定是否受支持，切片未記載的藥劑、倍數或病徵皆視為不受支持[3]。Faithfulness為受支持陳述比例，Context Precision衡量第一順位切片是否相關，Context Recall衡量參考答案所需資訊是否被覆蓋；此設計比字串完全比對更適合結構化農業回答。 |
| 24 | 問答評估與錯誤分析 | 錯誤分析顯示，偵測器正確並不代表診斷文字安全。若病原、藥劑與作物名稱共用相似詞，短context可能讓模型錯誤合併兩個實體；若使用者只提供「葉子變黃」等低資訊問題，模型也可能產生超過證據範圍的處置建議。因此回答流程必須同時顯示辨識結果、檢索依據與未驗證狀態，並保留人工覆核入口。化學用藥部分不可由模型自由推論，應轉介正式標籤或農業專家。 | 錯誤分析顯示，偵測正確不代表診斷文字安全。病原、藥劑與作物名稱相似時，短context可能讓模型錯誤合併兩個實體；使用者只提供「葉子變黃」等低資訊問題時，模型也可能給出超出證據的處置建議。因此回答須同時顯示辨識結果、檢索依據與未驗證狀態，並保留人工覆核入口；化學用藥不可由模型自由推論，應轉介正式標籤或農業專家。 |
| 25 | 端側處理流程與工程取捨 | 系統流程分為影像輸入、候選偵測、使用者追問、安全檢查、知識檢索與答案生成六步。影像及問答資料在手機內處理，知識庫（約30 KB）以App內建資產載入，379 MB的模型權重則置於應用程式沙盒並以mmap載入，以降低記憶體壓力。檢索平均約10.18 ms，僅占單題總耗時的0.03%，因此最佳化重點應放在模型載入、prompt prefill、context長度與答案快取。 | 系統流程分為影像輸入、候選偵測、使用者追問、安全檢查、知識檢索與答案生成六步，影像及問答資料皆在手機內處理。知識庫（約30 KB）以App內建資產載入，379 MB的模型權重則置於應用程式沙盒並以mmap載入，以降低記憶體壓力。檢索平均約10.18 ms，僅占單題總耗時的0.03%，因此最佳化重點應放在模型載入、prompt prefill、context長度與答案快取。 |
| 26 | 端側處理流程與工程取捨 | 在Galaxy A33上，TTFT約占單題總耗時的46%，prompt prefill是主要瓶頸；早期原型以30至250字短提示量測的2,110.3 ms與此協定不同，兩種時間不可混為單一產品延遲。對低階裝置，拍照後辨識比持續串流更符合實際資源；對高階裝置，也應以持續負載而非單次峰值FPS作為部署依據。 | 在Galaxy A33上，TTFT約占單題總耗時的46%，prompt prefill是主要瓶頸；早期原型以30至250字短提示量測的2,110.3 ms屬於不同協定，兩者不可混為單一產品延遲。低階裝置較適合拍照後辨識而非持續串流；高階裝置也應以持續負載而非單次峰值FPS作為部署依據。 |
| 27 | 實驗控制與結果解讀 | 本研究將資料品質、模型能力與應用效能分開控制。偵測實驗固定資料切分與輸入尺寸，並同時報告九類結果與未變動八類結果；如此可避免因單一類別的框定規則改變而誤判模型全面提升。外部影像實驗固定總訓練影像數，只改變部分影像的來源與背景，以判斷增益是否來自樣本數或域相似性；結果顯示白紙背景的detached-leaf影像不能直接替代果園影像。 | 本研究將資料品質、模型能力與應用效能分開控制。偵測實驗固定資料切分與輸入尺寸，並同時報告九類與未變動八類結果，避免因單一類別的框定規則改變而誤判模型全面提升。外部影像實驗固定總訓練影像數，只改變部分影像的來源與背景，以判斷增益來自樣本數或域相似性；結果顯示白紙背景的detached-leaf影像不能直接替代果園影像。 |
| 28 | 實驗控制與結果解讀 | 偵測指標之間也必須保持定義差異。mAP50反映IoU=0.5下的類別平均精度，mAP50–95對定位更嚴格；Precision關心誤報，Recall關心漏報，混淆矩陣的Jaccard則以固定信心閾值計算。這些量不應在同一表格中被解釋為相同意義。對農業使用者而言，低Recall可能漏掉小型害蟲，低Precision則可能造成不必要的人工檢查，因此部署時應依使用情境調整閾值，而非追求單一最高分。 | 各偵測指標的定義也須區分：mAP50反映IoU=0.5下的類別平均精度，mAP50–95對定位更嚴格；Precision關心誤報，Recall關心漏報，混淆矩陣的Jaccard則以固定信心閾值計算，不應在同一表格中被解釋為相同意義。對農業使用者而言，低Recall可能漏掉小型害蟲，低Precision則可能造成不必要的人工檢查，因此部署時應依使用情境調整閾值，而非追求單一最高分。 |
| 29 | 實驗控制與結果解讀 | 問答評估也採取分層解讀：Faithfulness、Context Precision與Context Recall同時報告，可區分「檢索正確但回答越界」、「檢索遺漏」與「模型沒有依從證據」三種失敗；邊界題則測試系統能否在證據不足時停止生成，這是農業處置情境不可省略的安全指標。 | 問答評估亦分層解讀：同時報告Faithfulness、Context Precision與Context Recall，可區分「檢索正確但回答越界」、「檢索遺漏」與「模型未依從證據」三種失敗；邊界題測試系統能否在證據不足時停止生成，是農業處置情境不可省略的安全指標。 |
| 30 | 使用情境與風險管理 | 使用者首先拍攝葉片或從相簿選取影像。系統回傳候選病蟲害、信心與bounding box，並以信心最高的候選結果開啟問答，使用者可再輸入症狀或管理問題。端側檢索依作物、病蟲害、病徵與問題詞彙選擇切片；若沒有切片通過門檻，系統顯示查無高信心知識並建議諮詢在地專家，而非將一般語言模型知識當成正式防治建議。回答中應保留證據摘要，讓使用者能追溯建議來源。 | 使用者拍攝葉片或從相簿選取影像後，系統回傳候選病蟲害、信心與bounding box，並以信心最高的候選結果開啟問答，使用者可再輸入症狀或管理問題。端側檢索依作物、病蟲害、病徵與問題詞彙選擇切片；若沒有切片通過門檻，系統顯示查無高信心知識並建議諮詢在地專家，而非將一般語言模型知識當成正式防治建議。回答中應保留證據摘要，讓使用者能追溯建議來源。 |
| 31 | 使用情境與風險管理 | 風險管理包括三個層次。第一層是資料層，將不同作物、不同病蟲害與不同施用條件分開建檔，避免切片互相污染。第二層是模型層，利用微調與結構化輸出減少偽學名、重複句與跨實體混合。第三層是應用層，在檢索空集合、跨作物或非農業提問時中止；化學名稱與未驗證處置的標註列為後續工作。三層機制缺一不可，因為再好的模型也可能遇到資料庫未涵蓋的新情境。 | 風險管理分為三層：資料層將不同作物、病蟲害與施用條件分開建檔，避免切片互相污染；模型層利用微調與結構化輸出減少偽學名、重複句與跨實體混合；應用層在檢索空集合、跨作物或非農業提問時中止，化學名稱與未驗證處置的標註則列為後續工作。三層機制缺一不可，因為再好的模型也可能遇到資料庫未涵蓋的新情境。 |
| 32 | 使用情境與風險管理 | 本研究不將系統定位為自動開立處方，而是定位為離線的初步篩檢與證據導覽工具。農民可用辨識結果決定是否拍攝更多角度或尋求專業協助；農業人員可利用bounding box、候選類別與來源切片加速初步判讀。對正式用藥，仍須核對農業部[15]公告、產品標籤、作物與病蟲害適用範圍，以及施用濃度與安全採收期。 | 本系統定位為離線的初步篩檢與證據導覽工具，而非自動開立處方。農民可用辨識結果決定是否拍攝更多角度或尋求專業協助；農業人員可利用bounding box、候選類別與來源切片加速初步判讀。正式用藥仍須核對農業部[15]公告、產品標籤、作物與病蟲害適用範圍，以及施用濃度與安全採收期。 |
| 33 | 可重現性與後續研究 | 為確保研究可重現性，本研究記錄資料集切分、影像與標註數量、標註規則、近重複檢查方法、模型訓練設定、信心閾值、知識切片版本、題庫內容、評測裁判規則、裝置型號與執行緒數。每次更新資料或知識庫後，應重新執行漏洩檢查、類別級評估、邊界題與長時間負載測試。若只更新模型權重而不重新驗證知識庫，無法保證問答安全性；反之只更新知識庫也可能改變答案分布與延遲。 | 為確保可重現性，本研究記錄資料集切分、影像與標註數量、標註規則、近重複檢查方法、模型訓練設定、信心閾值、知識切片版本、題庫內容、評測裁判規則、裝置型號與執行緒數。每次更新資料或知識庫後，應重新執行漏洩檢查、類別級評估、邊界題與長時間負載測試；只更新模型權重而不重新驗證知識庫，無法保證問答安全性，只更新知識庫也可能改變答案分布與延遲。 |
| 34 | 可重現性與後續研究 | 後續研究可從四個方向延伸。第一，偵測與RAG實驗皆重複至少三次並擴及多種手機與作物，報告平均值與bootstrap信賴區間。第二，擴大標註一致性研究到九類、不同拍攝條件與不同病徵嚴重度。第三，蒐集與訓練資料同域的果園影像，並以farm-level split評估跨果園泛化。第四，邀請農業專家雙人審查所有化學處置陳述，將模型忠實度與實務正確性分開報告。這些工作能將目前的工程驗證推進至田間部署驗證。 | 後續研究有四個方向：（1）偵測與RAG實驗皆重複至少三次並擴及多種手機與作物，報告平均值與bootstrap信賴區間；（2）將標註一致性研究擴大到九類、不同拍攝條件與病徵嚴重度；（3）蒐集與訓練資料同域的果園影像，以farm-level split評估跨果園泛化；（4）由農業專家雙人審查所有化學處置陳述，將模型忠實度與實務正確性分開報告。這些工作能把工程驗證推進至田間部署驗證。 |
| 35 | 結論 | 本研究提出一套完全在地端執行的柑橘病蟲害辨識與接地式診斷方法。影像模型在九類測試集達mAP50=0.861、mAP50–95=0.641；端側RAG在40題評估中達Faithfulness=85.05%、Context Precision=100.0%與Context Recall=93.06%，並能防禦跨作物與領域外邊界問題。消融顯示知識切片粒度影響最大，微調模型則必須搭配護欄。實驗顯示，資料標註一致性、域相似性、檢索證據與安全護欄對系統可靠性的影響，不低於模型架構本身。此方法可作為離線農業輔助工具的基礎，但所有防治建議仍應以官方標示與農業專業人員判斷為準。 | 本研究提出完全在地端執行的柑橘病蟲害辨識與接地式診斷方法。影像模型在九類測試集達mAP50=0.861、mAP50–95=0.641；端側RAG在40題評估中達Faithfulness=85.05%、Context Precision=100.0%與Context Recall=93.06%，並能防禦跨作物與領域外邊界問題。消融顯示知識切片粒度影響最大，微調模型則必須搭配護欄。實驗顯示，資料標註一致性、域相似性、檢索證據與安全護欄對系統可靠性的影響不低於模型架構本身。此方法可作為離線農業輔助工具的基礎，但所有防治建議仍應以官方標示與農業專業人員判斷為準。 |

</details>

### 11.3 文字潤飾

<details>
<summary>表 11-3：文字潤飾前後的逐段對照（40 段，含英文摘要、圖說與表說；引用編號為當時的姓氏排序編號）</summary>

| # | 位置 | 潤飾前 | 潤飾後 |
| ---: | --- | --- | --- |
| 1 | 摘要 | 本研究提出完全在地端執行的柑橘病蟲害辨識與接地式診斷方法，針對果園弱網路、行動裝置資源受限與農業建議需可查證等問題，結合輕量化目標偵測、端側檢索增強生成（retrieval-augmented generation, RAG）、量化小語言模型與安全護欄。研究使用農業部提供的柑橘病蟲害與健康柑橘標註資料集，共九類，訓練、驗證與測試影像分別為7,264、401與401張。影像模型在測試集達mAP50=0.861、mAP50–95=0.641；未受標註規則變動影響的八類平均AP50為0.8508。端側RAG以33筆原子知識切片與自適應N-Gram檢索支援0.5B小語言模型，在40題評測達Faithfulness=85.05%、Context Precision=100.0%與Context Recall=93.06%，四題邊界題皆成功防禦；五階段消融顯示原子切片與安全護欄貢獻最大。Samsung Galaxy A33單題平均總耗時29.98秒。端側農業AI的可靠性須同時考量標註一致性、模型泛化、檢索證據與安全邊界，不能只看單一準確率。 | 本研究提出完全於端側執行的柑橘病蟲害辨識與接地式診斷方法，針對果園網路不穩、行動裝置資源受限與農業建議須可查證等問題，結合輕量化目標偵測、端側檢索增強生成（retrieval-augmented generation, RAG）、量化小語言模型與安全護欄。研究使用農業部提供的柑橘病蟲害與健康柑橘標註資料集，含九類病蟲害，訓練、驗證與測試影像分別為7,264、401與401張。偵測模型於測試集的mAP50為0.861、mAP50–95為0.641；未受標註規則變動影響的八類平均AP50為0.8508。端側RAG以33筆原子知識切片與自適應N-Gram檢索支援0.5B小語言模型，於40題評測達Faithfulness 85.05%、Context Precision 100.0%與Context Recall 93.06%，四題邊界題均成功防禦；五階段消融顯示原子切片與安全護欄貢獻最大。Samsung Galaxy A33單題平均總耗時為29.98秒。端側農業AI的可靠性取決於標註一致性、模型泛化、檢索證據與安全邊界，而非單一準確率。 |
| 2 | Abstract | This study presents a fully on-device method for citrus pest and disease recognition and grounded diagnosis. For weak orchard connectivity, limited mobile resources, and verifiable advice, it combines lightweight object detection, on-device retrieval-augmented generation (RAG), a quantized small language model, and safety guardrails. The Ministry of Agriculture's annotated dataset of citrus pests, diseases, and healthy citrus has nine classes and 7,264/401/401 training/validation/test images. The detector reaches mAP50 = 0.861 and mAP50–95 = 0.641 on the test set; the eight classes unaffected by the annotation-rule change average 0.8508 AP50. With 33 atomic knowledge slices and adaptive N-gram retrieval, the on-device RAG lets a 0.5B model reach Faithfulness = 85.05%, Context Precision = 100.0%, and Context Recall = 93.06% on a 40-question benchmark and defend all four boundary questions; a five-stage ablation shows that atomic slicing and the guardrail contribute most. The average time per question on a Samsung Galaxy A33 is 29.98 s. Reliable on-device agricultural AI must jointly consider annotation consistency, generalization, retrieval evidence, and safety boundaries rather than a single accuracy score. | This study presents a fully on-device method for citrus pest and disease recognition and grounded diagnosis. To address unreliable orchard connectivity, limited mobile resources, and the need for verifiable advice, it combines lightweight object detection, on-device retrieval-augmented generation (RAG), a quantized small language model, and safety guardrails. The Ministry of Agriculture's annotated dataset of citrus pests, diseases, and healthy citrus covers nine classes, with 7,264/401/401 training/validation/test images. On the test set, the detector achieves an mAP50 of 0.861 and an mAP50–95 of 0.641; the eight classes unaffected by the annotation-rule change average 0.8508 AP50. With 33 atomic knowledge chunks and adaptive N-gram retrieval, the on-device RAG enables a 0.5B model to reach 85.05% Faithfulness, 100.0% Context Precision, and 93.06% Context Recall on a 40-question benchmark and to defend all four boundary questions. A five-stage ablation shows that atomic chunking and the guardrail contribute the most. The average latency per question on a Samsung Galaxy A33 is 29.98 s. Reliability in on-device agricultural AI thus hinges on annotation consistency, generalization, retrieval evidence, and safety boundaries, not a single accuracy score. |
| 3 | 緒論 | 植物病害辨識是智慧農業的基礎。深度學習已能從葉片影像辨識多種病害[5, 12, 16, 17]，但田間影像常受光照、遮蔽、背景與拍攝裝置影響；農民需要的也不只是類別名稱，還有病徵依據、處置條件與不確定性說明。大型雲端模型在果園現場則受連線、隱私、延遲與服務成本限制。 | 植物病害辨識是智慧農業的重要基礎。深度學習已能由葉片影像辨識多種病害[5, 12, 16, 17]，但田間影像易受光照、遮蔽、背景與拍攝裝置影響；且農民所需不僅是類別名稱，亦包括病徵依據、處置條件與不確定性說明。大型雲端模型於果園現場則受限於連線、隱私、延遲與服務成本。 |
| 4 | 緒論 | 本研究建立行動裝置上的柑橘病蟲害辨識方法：輕量化偵測器定位病蟲害，端側檢索選出與類別、病徵及防治條件相關的切片，由量化小語言模型產生有證據邊界的回答；問題超出知識庫或涉及其他作物時，安全護欄阻止模型以通用先驗補全。 | 本研究提出行動裝置上的柑橘病蟲害辨識方法：輕量化偵測器定位病蟲害，端側檢索選取與類別、病徵及防治條件相關的切片，再由量化小語言模型產生具證據邊界的回答；問題超出知識庫或涉及其他作物時，護欄阻止模型以通用先驗補全。 |
| 5 | 緒論 | 本文貢獻為：（1）九類柑橘病蟲害與健康影像的資料驗收及標註一致性評估；（2）結合輕量化偵測、原子知識切片、端側RAG與安全護欄的方法；（3）涵蓋偵測、問答忠實度、檢索品質、拒答能力與行動端延遲的整體評估，並以消融分離各模組貢獻；（4）分析標註尺度、外部影像、硬體負載與安全機制的影響。 | 本文貢獻如下：（1）九類柑橘病蟲害與健康影像的資料驗收及標註一致性評估；（2）結合輕量化偵測、原子知識切片、端側RAG與安全護欄的方法；（3）涵蓋偵測、問答忠實度、檢索品質、拒答能力與行動端延遲的整體評估，並以消融實驗分離各模組貢獻；（4）標註尺度、外部影像、硬體負載與安全機制的影響分析。 |
| 6 | 植物病害影像辨識 | Mohanty et al. [16]與Ferentinos [5]顯示深度網路可由葉片影像學習病害特徵；Kamilaris and Prenafeta-Boldú [12]整理深度學習在農業影像分析的發展；Pacal et al. [17]指出資料分布、類別不平衡、田間域差異與可解釋性仍是主要挑戰。公開植物健康影像[11]促進行動診斷與跨資料集研究，但與果園現場可能有背景、光照與拍攝距離差異。 | Mohanty et al. [16]與Ferentinos [5]證實深度網路可由葉片影像學習病害特徵；Kamilaris與Prenafeta-Boldú [12]回顧深度學習於農業影像分析的發展；Pacal et al. [17]指出資料分布、類別不平衡、田間領域差異與可解釋性仍是主要挑戰。公開植物健康影像[11]促進行動診斷與跨資料集研究，但與果園現場可能存在背景、光照與拍攝距離差異。 |
| 7 | 輕量化偵測與資料增強 | 輕量化網路與特徵融合可降低病蟲害辨識的計算成本[1, 4, 6, 8, 22, 23]。ResNet [9]與ImageNet預訓練[2]是深度特徵學習的基礎，Focal Loss [14]可減輕前景與背景不平衡，Grad-CAM [20]則協助理解模型注意區域。資料增強可增加視覺變異，但與田間域不一致時未必能提升泛化[21]，因此本研究同時評估類別級表現、外部影像與裝置持續負載。 | 輕量化網路與特徵融合可降低病蟲害辨識的計算成本[1, 4, 6, 8, 22, 23]。ResNet [9]與ImageNet預訓練[2]奠定深度特徵學習基礎，Focal Loss [14]可緩解前景與背景不平衡，Grad-CAM [20]可視覺化模型關注區域。資料增強雖可增加視覺變異，但與田間領域不一致時未必提升泛化[21]，故本研究同時評估類別級表現、外部影像與裝置持續負載。 |
| 8 | 端側生成與可信診斷 | 影像分類器通常只回傳類別，無法說明病徵依據或處置邊界。LoRA [10]與Qwen2.5 [18]是小型語言模型參數高效調適的基礎；Pocket RAG [13]與edge SLM研究[7]顯示離線裝置上檢索與生成的可行性，DPO [19]則提供另一種偏好對齊方法。RAG讓小語言模型依外部知識回答，但錯誤檢索、跨實體混合與超出知識庫的問題仍可能造成不安全建議。本研究以原子知識切片、Top-K檢索、結構化答案與安全護欄建立可信診斷流程，並參考RAGAS [3]，以Faithfulness、Context Precision、Context Recall與拒答能力為正式評估指標。 | 影像分類器通常只輸出類別，無法說明病徵依據或處置邊界。LoRA [10]為參數高效微調方法，Qwen2.5 [18]提供小型語言模型；Pocket RAG [13]與邊緣裝置小語言模型研究[7]證實離線檢索與生成的可行性，DPO [19]則為另一種偏好對齊方法。RAG使小語言模型能依外部知識回答，但錯誤檢索、跨實體混淆與超出知識庫的問題仍可能導致不安全的建議。本研究以原子知識切片、Top-K檢索、結構化答案與安全護欄建立可信診斷流程，並參考RAGAS [3]，以Faithfulness、Context Precision、Context Recall與拒答能力為正式評估指標。 |
| 9 | 資料集與標註 | 本研究使用農業部[15]提供的柑橘病蟲害與健康柑橘標註資料，包含Sooty_Mold、Black_Spot、Oily_Spot、Aphid、Canker、Thrips_Damage、Citrus_Leaf_Miner、Thrips與Scale_Insect九類；訓練、驗證與測試影像為7,264、401、401張，標註框為18,046、863、812個。為避免同一葉片框法不同造成評估歧義，Thrips_Damage採一葉一框：兩位標註者對同樣20張影像的中位IoU由0.746升至0.899，該類208張依此重標後框數由245降至215，其餘八類不變。切分前已做影像近重複檢查，確認無近重複跨split。 | 本研究使用農業部[15]提供的柑橘病蟲害與健康柑橘標註資料，涵蓋Sooty_Mold、Black_Spot、Oily_Spot、Aphid、Canker、Thrips_Damage、Citrus_Leaf_Miner、Thrips與Scale_Insect九類；訓練、驗證與測試影像為7,264、401、401張，標註框為18,046、863、812個。為避免同一葉片因框選方式不同造成評估歧義，Thrips_Damage改採一葉一框：兩位標註者對同組20張影像的中位IoU由0.746升至0.899，該類208張依此重標後框數由245減為215，其餘八類不變。切分前已進行近重複影像檢查，確認各子集間無近重複影像。 |
| 10 | 影像辨識模型與評估 | 模型採用YOLO26-nano-P2，輸入尺寸640、batch size 20、MuSGD、70 epochs、mosaic=0.7、seed=0，以端到端解碼配置訓練，固定輪數後回報最後一輪權重。評估指標為Precision、Recall、mAP50與mAP50–95，並以信心閾值0.25的混淆矩陣計算TP、FP、FN與Detection Jaccard。驗證集不參與權重選擇，因此將驗證與測試結果合併為pooled評估，並回報各類別的 ±2SE。 | 模型採用YOLO26-nano-P2，輸入尺寸640、batch size 20、MuSGD、70 epochs、mosaic=0.7、seed=0，以端到端解碼配置與固定輪數訓練，回報最後一輪權重。評估指標為Precision、Recall、mAP50與mAP50–95，並以信心閾值0.25的混淆矩陣計算TP、FP、FN與Detection Jaccard。因驗證集未參與權重選擇，故將驗證與測試結果合併為pooled評估，並回報各類別 ±2SE。 |
| 11 | 端側RAG與安全護欄 | 知識庫拆為33筆原子切片，涵蓋四種病害、四類害蟲、栽培生理與用藥禁忌，每筆只描述單一主題的病徵與防治處置。檢索以中文2-gram與3-gram覆蓋率排序，並以雙門檻過濾：最少命中數依問句長度為2至4，覆蓋率須達0.10；查詢片段每命中病害名稱一次加權0.35，取Top-K=2。語言模型為LoRA微調的Qwen2.5-0.5B-Instruct，量化為Q4_K_M格式（379 MB），以llama.cpp在手機CPU以4執行緒執行。回答採PREP結構：結論、依據、處方、安全叮嚀。護欄在檢索前攔截非柑橘作物與非農業提問，無切片通過門檻時亦拒答。 | 知識庫拆為33筆原子切片，涵蓋四種病害、四類害蟲、栽培生理與用藥禁忌，每筆僅描述單一主題的病徵與防治處置。檢索以中文2-gram與3-gram覆蓋率排序，並以雙門檻過濾：最少命中數依問句長度設為2至4，覆蓋率須達0.10；查詢片段每命中一次病害名稱加權0.35，取Top-K=2。語言模型為LoRA微調的Qwen2.5-0.5B-Instruct，量化為Q4_K_M格式（379 MB），由llama.cpp於手機CPU以4執行緒執行。回答採PREP結構：結論、依據、處方、安全叮嚀。護欄於檢索前攔截非柑橘作物與非農業提問，無切片通過門檻時亦拒答。 |
| 12 | 實驗設計 | 問答評估分為12題Pilot與40題Full Benchmark，正式結果只用40題：36題柑橘領域題、2題跨作物干擾題與2題領域外題（偽科學誘餌與非農業提問）。指標包括Faithfulness、Context Precision、Context Recall、boundary defense、首次產生時間（TTFT）、解碼速率與端到端延遲。LLM+RAG採五階段累加消融，每階段只加一項：粗粒度切片基線、原子切片、自適應檢索、監督式微調與安全護欄；另比較各手機處理器的持續影像推論。 | 問答評估分為12題Pilot與40題Full Benchmark，正式結果僅採40題：36題柑橘領域題、2題跨作物干擾題與2題領域外題（偽科學誘餌與非農業提問）。指標包括Faithfulness、Context Precision、Context Recall、邊界防禦率、首個token延遲（TTFT）、解碼速率與端到端延遲。LLM+RAG採五階段累加式消融，每階段僅加入一項：粗粒度切片基線、原子切片、自適應檢索、監督式微調與安全護欄；另比較不同手機處理器的持續影像推論。 |
| 13 | 偵測結果 | 圖1為70輪訓練的偵測指標與損失變化（精度指標以驗證集計算），模型在固定設定下逐步收斂；最終結果以測試集指標與類別級分析判讀。 | 圖1為70輪訓練的偵測指標與損失變化（準確度指標以驗證集計算），模型在固定設定下逐步收斂；最終結果以測試集指標與類別級分析判讀。 |
| 14 | 圖說 | 柑橘病蟲害偵測模型訓練指標 | 柑橘病蟲害偵測模型之訓練指標 |
| 15 | 偵測結果 | 圖2為各類別的預測分布與混淆情形。信心閾值0.25下，測試集TP、FP、FN為675、118、135，Detection Jaccard為0.727；類別間互判極少，漏檢多落在背景，以Scale_Insect（0.37）與Citrus_Leaf_Miner（0.36）最高，顯示小目標與背景相似度仍是主要限制。本文方法九類測試mAP50為0.86118，逐類結果見4.5節；Scale_Insect的valid/test差距為0.1738，但同一資料三輪訓練的差距介於0.040至0.174，反映其評估集（各35張）過小。App端TFLite模型因輸入固定為640×640，測試mAP50為0.857。 | 圖2為各類別的預測分布與混淆情形。在信心閾值0.25下，測試集TP、FP、FN為675、118、135，Detection Jaccard為0.727；類別間誤判極少，漏檢多屬背景，以Scale_Insect（0.37）與Citrus_Leaf_Miner（0.36）最高，顯示小目標與背景相似性仍是主要限制。本文方法九類測試mAP50為0.86118，逐類結果見4.5節；Scale_Insect的valid/test差距為0.1738，但相同資料三次訓練的差距介於0.040至0.174，反映其評估集（各35張）過小。App端TFLite模型因輸入固定為640×640，測試mAP50為0.857。 |
| 16 | 圖說 | 測試集標準化混淆矩陣（信心閾值0.25） | 測試集正規化混淆矩陣（信心閾值0.25） |
| 17 | 偵測結果 | 外部detached-leaf影像只讓Citrus_Leaf_Miner增加0.0209，低於預設的0.04增益門檻，也與未加入資料的Oily_Spot（+0.0211）相當，表示資料域不匹配時，增加影像不必然改善田間辨識。九類mAP50較舊標註約定的0.8096高0.0516，其中0.0438來自Thrips_Damage的框變大（中位面積由11.30%增為15.40%）；未變動八類平均AP50為0.8508，與舊約定的0.8527接近，因此九類分數的變化不能直接解釋為模型能力全面提升。 | 外部detached-leaf影像僅使Citrus_Leaf_Miner的AP50提升0.0209，低於預設的0.04增益門檻，且與未加入資料的Oily_Spot（+0.0211）相當，表示資料領域不一致時，增加影像未必能改善田間辨識。九類mAP50較舊標註約定的0.8096高0.0516，其中0.0438源自Thrips_Damage標註框變大（中位面積由11.30%增為15.40%）；未變動八類平均AP50為0.8508，與舊約定的0.8527相近，故九類分數的變化不能直接解讀為模型能力全面提升。 |
| 18 | 接地式診斷結果 | 完整系統（原子切片、自適應檢索、微調與護欄全開）在40題評估中的Faithfulness為85.05%、Context Precision為100.0%、Context Recall為93.06%，四題邊界題皆成功防禦；Context Recall未達100%，表示檢索仍可能遺漏部分答案條件。 | 完整系統（原子切片、自適應檢索、微調與護欄皆啟用）在40題評估的Faithfulness為85.05%、Context Precision為100.0%、Context Recall為93.06%，四題邊界題均成功防禦；Context Recall未達100%，表示檢索仍可能遺漏部分答案條件。 |
| 19 | 接地式診斷結果 | 典型錯誤包括偽造病原學名、混合不同病蟲害的施用禁忌，以及把柑橘建議套用到非柑橘作物。原子切片與答案格式可降低前兩類錯誤；安全護欄則在跨作物、非農業提問或檢索為空時拒答。關閉護欄時，微調後模型對四題邊界題全數未能防禦，未微調模型也僅防禦兩題，顯示安全性是模型、檢索與應用程式共同形成的系統性質。 | 典型錯誤包括偽造病原學名、混淆不同病蟲害的施用禁忌，以及將柑橘建議套用於非柑橘作物。原子切片與答案格式可減少前兩類錯誤；安全護欄則在跨作物、非農業提問或檢索為空時拒答。關閉護欄時，微調後模型對四題邊界題皆未能防禦，未微調模型亦僅防禦兩題，顯示安全性是模型、檢索與應用程式共同構成的系統性質。 |
| 20 | LLM+RAG消融實驗 | 表1為五階段累加消融結果，知識解耦的貢獻最大：階段1的10筆粗粒度切塊使0.5B模型陷入重複輸出，平均輸出達419.7 tokens；改為33筆原子切片後，Faithfulness由22.92%升至83.86%，輸出降至73.6 tokens。參考Pocket RAG [13]的自適應檢索使Context Precision由98.61%升至100.0%，Context Recall由89.58%升至93.06%。 | 表1為五階段累加式消融結果，其中知識解耦貢獻最大：階段1的10筆粗粒度切塊使0.5B模型陷入重複輸出，平均輸出達419.7 tokens；改用33筆原子切片後，Faithfulness由22.92%升至83.86%，輸出降至73.6 tokens。參考Pocket RAG [13]的自適應檢索使Context Precision由98.61%升至100.0%，Context Recall由89.58%升至93.06%。 |
| 21 | 表說 | 端側RAG五階段累加消融結果（Galaxy A33，40題；總耗時單位為秒，其餘為%） | 端側RAG五階段累加式消融結果（Galaxy A33，40題；總耗時單位為秒，其餘為%） |
| 22 | LLM+RAG消融實驗 | 監督式微調使Faithfulness由82.64%升至87.04%，淨增益4.40個百分點，PREP結構遵從率由15.00%升至22.50%；輸出由90.0增為163.2 tokens，總耗時隨之增加，解碼速率則由9.66降為9.40 tok/s，表示微調主要改善證據依從與處方完整度，而非原生解碼能力。但微調也使模型把跨作物與非農業問題套入柑橘知識作答，無護欄時防禦率由50%降為0%，加入護欄後達100%。階段5的Faithfulness較階段4低1.99個百分點，因各階段只實測一次，尚不足以解讀為護欄降低忠實度。 | 監督式微調使Faithfulness由82.64%升至87.04%，淨增益4.40個百分點，PREP結構遵從率由15.00%升至22.50%；輸出由90.0增為163.2 tokens，總耗時隨之增加，解碼速率則由9.66降為9.40 tok/s，顯示微調主要改善證據依從與處方完整度，而非原生解碼能力。然而，微調也使模型以柑橘知識回答跨作物與非農業問題，無護欄時防禦率由50%降為0%，加入護欄後達100%。階段5的Faithfulness較階段4低1.99個百分點；因各階段僅實測一次，尚不足以推論護欄會降低忠實度。 |
| 23 | 行動端效能與限制 | Galaxy A33以4執行緒執行40題評估時，平均TTFT為13.75 s、解碼速率為9.56 tok/s、單題總耗時為29.98 s。早期原型的純SLM測試中，6執行緒可使TTFT由2,613.1 ms降至2,110.3 ms、解碼速率由10.40升至13.70 tok/s，但交付版本為兼顧節能與溫控仍採4執行緒。持續影像推論在Dimensity 8300以320像素達38.4 FPS，在Snapdragon 8 Gen 2達29.8 FPS，Snapdragon 662未通過精度與延遲雙重門檻；這些量測使用架構相同的前一版權重，延遲可沿用，精度需以交付權重重評。故目前採拍照後辨識，即時串流列為未來功能。 | Galaxy A33以4執行緒執行40題評估時，平均TTFT為13.75 s，解碼速率9.56 tok/s，單題總耗時29.98 s。早期原型的純SLM測試中，6執行緒可使TTFT由2,613.1 ms降至2,110.3 ms、解碼速率由10.40升至13.70 tok/s，但交付版本為兼顧功耗與溫控仍採4執行緒。持續影像推論在Dimensity 8300以320像素達38.4 FPS，在Snapdragon 8 Gen 2達29.8 FPS，Snapdragon 662未通過準確度與延遲雙重門檻；這些量測使用架構相同的前一版權重，延遲可沿用，準確度須以交付權重重新評估。故目前採拍照後辨識，即時串流列為未來功能。 |
| 24 | 行動端效能與限制 | 限制包括：偵測實驗各僅一個random seed、標註一致性研究僅20張影像、RAG消融各階段僅在單一手機實測一次、偵測與問答模組尚未整合評估，以及化學處置文字待專家與正式用藥標示核對。 | 限制包括：偵測實驗各僅一個random seed、標註一致性研究僅20張影像、RAG消融各階段僅於單一手機實測一次、偵測與問答模組尚未整合評估，以及化學處置文字待專家與正式用藥標示核對。 |
| 25 | 類別級結果與資料品質 | 為免aggregate mAP掩蓋類別差異，本研究回報九類pooled AP50。視覺特徵較集中的Sooty_Mold、Black_Spot與Oily_Spot分別達0.9950、0.9528與0.9482，Aphid與Canker為0.9297與0.9045；Thrips_Damage、Citrus_Leaf_Miner、Thrips與Scale_Insect分別為0.7848、0.7403、0.7040與0.6321。後四類有小目標、遮蔽、形態變異或背景相似等問題，後續應優先補充不同生長期與拍攝距離的樣本。 | 為避免整體mAP掩蓋類別差異，本研究回報九類pooled AP50。視覺特徵較集中的Sooty_Mold、Black_Spot與Oily_Spot分別達0.9950、0.9528與0.9482，Aphid與Canker為0.9297與0.9045；Thrips_Damage、Citrus_Leaf_Miner、Thrips與Scale_Insect分別為0.7848、0.7403、0.7040與0.6321。後四類存在小目標、遮蔽、形態變異或背景相似等問題，後續應優先補充不同生長期與拍攝距離的樣本。 |
| 26 | 類別級結果與資料品質 | 資料驗收包含影像與標註配對、類別編號、座標界限、資料洩漏、近重複跨split、增強框面積比例與評估集絕對數量。九類pooled的two-standard-error上界均不超過0.10，最大值為Citrus_Leaf_Miner的0.099。這些檢查不能取代多次訓練，但能協助評審區分資料品質問題與模型隨機波動。標註一致性由0.746升至0.899，也說明影像任務的評估單位須先由領域定義清楚；全類重標後的實際一致性則為0.80至0.83。 | 資料驗收涵蓋影像與標註配對、類別編號、座標界限、資料洩漏、近重複影像跨子集、增強框面積比例與評估集絕對數量。九類pooled的two-standard-error上界均不超過0.10，最大值為Citrus_Leaf_Miner的0.099。這些檢查雖不能取代多次訓練，但有助於區分資料品質問題與模型隨機波動。標註一致性由0.746升至0.899，亦說明影像任務的評估單位須先由領域知識定義清楚；全類重標後的實際一致性則為0.80至0.83。 |
| 27 | 問答評估與錯誤分析 | Pilot評估用於發現prompt echoing、偽造學名、跨作物幻覺與回答格式問題；Full Benchmark則以36題柑橘領域題及4題邊界題檢查正式系統。評分由手機以外的Qwen2.5-7B-Instruct以溫度0執行：先將答案拆為原子陳述，再依檢索內容判定是否受支持，切片未記載的藥劑、倍數或病徵皆視為不受支持[3]。Faithfulness為受支持陳述比例，Context Precision衡量第一順位切片是否相關，Context Recall衡量參考答案所需資訊是否被覆蓋；此設計比字串完全比對更適合結構化農業回答。 | Pilot評估用於發現prompt echoing、偽造學名、跨作物幻覺與回答格式問題；Full Benchmark則以36題柑橘領域題及4題邊界題檢驗正式系統。評分以手機外的Qwen2.5-7B-Instruct為裁判（溫度0）：先將答案拆為原子陳述，再依檢索內容判定是否受支持，切片未記載的藥劑、倍數或病徵皆視為不受支持[3]。Faithfulness為受支持陳述比例，Context Precision衡量第一順位切片是否相關，Context Recall衡量參考答案所需資訊是否被涵蓋；此設計比字串完全比對更適合結構化農業回答。 |
| 28 | 問答評估與錯誤分析 | 錯誤分析顯示，偵測正確不代表診斷文字安全。病原、藥劑與作物名稱相似時，短context可能讓模型錯誤合併兩個實體；使用者只提供「葉子變黃」等低資訊問題時，模型也可能給出超出證據的處置建議。因此回答須同時顯示辨識結果、檢索依據與未驗證狀態，並保留人工覆核入口；化學用藥不可由模型自由推論，應轉介正式標籤或農業專家。 | 錯誤分析顯示，偵測正確不代表診斷文字安全。病原、藥劑與作物名稱相近時，短context可能使模型錯誤合併兩個實體；使用者僅提供「葉子變黃」等低資訊問題時，模型也可能給出超出證據的處置建議。因此回答須同時呈現辨識結果、檢索依據與未驗證狀態，並保留人工覆核機制；化學用藥不應由模型自行推論，應轉介正式標示或農業專家。 |
| 29 | 端側處理流程與工程取捨 | 系統流程分為影像輸入、候選偵測、使用者追問、安全檢查、知識檢索與答案生成六步，影像及問答資料皆在手機內處理。知識庫（約30 KB）以App內建資產載入，379 MB的模型權重則置於應用程式沙盒並以mmap載入，以降低記憶體壓力。檢索平均約10.18 ms，僅占單題總耗時的0.03%，因此最佳化重點應放在模型載入、prompt prefill、context長度與答案快取。 | 系統流程分為影像輸入、候選偵測、使用者追問、安全檢查、知識檢索與答案生成六個步驟，影像與問答資料皆於手機內處理。知識庫（約30 KB）以App內建資產載入，379 MB的模型權重則置於應用程式沙盒並以mmap載入，以降低記憶體壓力。檢索平均約10.18 ms，僅占單題總耗時的0.03%，因此最佳化重點應為模型載入、prompt prefill、context長度與答案快取。 |
| 30 | 端側處理流程與工程取捨 | 在Galaxy A33上，TTFT約占單題總耗時的46%，prompt prefill是主要瓶頸；早期原型以30至250字短提示量測的2,110.3 ms屬於不同協定，兩者不可混為單一產品延遲。低階裝置較適合拍照後辨識而非持續串流；高階裝置也應以持續負載而非單次峰值FPS作為部署依據。 | 在Galaxy A33上，TTFT約占單題總耗時的46%，prompt prefill為主要瓶頸；早期原型以30至250字短提示量測的2,110.3 ms屬於不同協定，兩者不應混為單一產品延遲。低階裝置較適合拍照後辨識而非持續串流；高階裝置亦應以持續負載而非單次峰值FPS作為部署依據。 |
| 31 | 實驗控制與結果解讀 | 本研究將資料品質、模型能力與應用效能分開控制。偵測實驗固定資料切分與輸入尺寸，並同時報告九類與未變動八類結果，避免因單一類別的框定規則改變而誤判模型全面提升。外部影像實驗固定總訓練影像數，只改變部分影像的來源與背景，以判斷增益來自樣本數或域相似性；結果顯示白紙背景的detached-leaf影像不能直接替代果園影像。 | 本研究將資料品質、模型能力與應用效能分開控制。偵測實驗固定資料切分與輸入尺寸，並同時報告九類與未變動八類結果，避免因單一類別的框選規則改變而誤判模型全面提升。外部影像實驗固定訓練影像總數，僅改變部分影像來源與背景，以判斷增益來自樣本數或領域相似性；結果顯示白紙背景的detached-leaf影像無法直接取代果園影像。 |
| 32 | 實驗控制與結果解讀 | 各偵測指標的定義也須區分：mAP50反映IoU=0.5下的類別平均精度，mAP50–95對定位更嚴格；Precision關心誤報，Recall關心漏報，混淆矩陣的Jaccard則以固定信心閾值計算，不應在同一表格中被解釋為相同意義。對農業使用者而言，低Recall可能漏掉小型害蟲，低Precision則可能造成不必要的人工檢查，因此部署時應依使用情境調整閾值，而非追求單一最高分。 | 各偵測指標的定義亦須區分：mAP50為IoU=0.5下的平均精確度均值，mAP50–95對定位更嚴格；Precision反映誤報，Recall反映漏報，混淆矩陣的Jaccard則以固定信心閾值計算，不應在同一表格中視為同義。對農業使用者而言，低Recall可能遺漏小型害蟲，低Precision則可能造成不必要的人工檢查，因此部署時應依使用情境調整閾值，而非追求單一最高分。 |
| 33 | 實驗控制與結果解讀 | 問答評估亦分層解讀：同時報告Faithfulness、Context Precision與Context Recall，可區分「檢索正確但回答越界」、「檢索遺漏」與「模型未依從證據」三種失敗；邊界題測試系統能否在證據不足時停止生成，是農業處置情境不可省略的安全指標。 | 問答評估亦分層解讀：同時報告Faithfulness、Context Precision與Context Recall，可區分「檢索正確但回答越界」、「檢索遺漏」與「模型未依從證據」三類失效；邊界題檢驗系統能否在證據不足時停止生成，為農業處置情境不可省略的安全指標。 |
| 34 | 使用情境與風險管理 | 使用者拍攝葉片或從相簿選取影像後，系統回傳候選病蟲害、信心與bounding box，並以信心最高的候選結果開啟問答，使用者可再輸入症狀或管理問題。端側檢索依作物、病蟲害、病徵與問題詞彙選擇切片；若沒有切片通過門檻，系統顯示查無高信心知識並建議諮詢在地專家，而非將一般語言模型知識當成正式防治建議。回答中應保留證據摘要，讓使用者能追溯建議來源。 | 使用者拍攝葉片或自相簿選取影像後，系統回傳候選病蟲害、信心分數與bounding box，並以信心最高的候選結果開啟問答，使用者可再輸入症狀或管理問題。端側檢索依作物、病蟲害、病徵與問題詞彙選擇切片；若無切片通過門檻，系統顯示查無高信心知識並建議諮詢在地專家，而非以一般語言模型知識作為正式防治建議。回答中應保留證據摘要，以利使用者追溯建議來源。 |
| 35 | 使用情境與風險管理 | 風險管理分為三層：資料層將不同作物、病蟲害與施用條件分開建檔，避免切片互相污染；模型層利用微調與結構化輸出減少偽學名、重複句與跨實體混合；應用層在檢索空集合、跨作物或非農業提問時中止，化學名稱與未驗證處置的標註則列為後續工作。三層機制缺一不可，因為再好的模型也可能遇到資料庫未涵蓋的新情境。 | 風險管理分為三層：資料層將不同作物、病蟲害與施用條件分開建檔，以免切片互相污染；模型層以微調與結構化輸出減少偽學名、重複語句與跨實體混淆；應用層在檢索結果為空、跨作物或非農業提問時中止，化學名稱與未驗證處置的標註則列為後續工作。三層機制缺一不可，因為再完善的模型仍可能遭遇資料庫未涵蓋的新情境。 |
| 36 | 使用情境與風險管理 | 本系統定位為離線的初步篩檢與證據導覽工具，而非自動開立處方。農民可用辨識結果決定是否拍攝更多角度或尋求專業協助；農業人員可利用bounding box、候選類別與來源切片加速初步判讀。正式用藥仍須核對農業部[15]公告、產品標籤、作物與病蟲害適用範圍，以及施用濃度與安全採收期。 | 本系統定位為離線的初步篩檢與證據導覽工具，而非自動開立處方。農民可依辨識結果決定是否補拍其他角度或尋求專業協助；農業人員可利用bounding box、候選類別與來源切片加速初步判讀。正式用藥仍須核對農業部[15]公告、產品標示、適用作物與病蟲害範圍，以及施用濃度與安全採收期。 |
| 37 | 可重現性與後續研究 | 為確保可重現性，本研究記錄資料集切分、影像與標註數量、標註規則、近重複檢查方法、模型訓練設定、信心閾值、知識切片版本、題庫內容、評測裁判規則、裝置型號與執行緒數。每次更新資料或知識庫後，應重新執行漏洩檢查、類別級評估、邊界題與長時間負載測試；只更新模型權重而不重新驗證知識庫，無法保證問答安全性，只更新知識庫也可能改變答案分布與延遲。 | 為確保可重現性，本研究記錄資料集切分、影像與標註數量、標註規則、近重複檢查方法、模型訓練設定、信心閾值、知識切片版本、題庫內容、評分裁判規則、裝置型號與執行緒數。每次更新資料或知識庫後，應重新執行洩漏檢查、類別級評估、邊界題與長時間負載測試；若僅更新模型權重而未重新驗證知識庫，無法確保問答安全性，僅更新知識庫也可能改變答案分布與延遲。 |
| 38 | 可重現性與後續研究 | 後續研究有四個方向：（1）偵測與RAG實驗皆重複至少三次並擴及多種手機與作物，報告平均值與bootstrap信賴區間；（2）將標註一致性研究擴大到九類、不同拍攝條件與病徵嚴重度；（3）蒐集與訓練資料同域的果園影像，以farm-level split評估跨果園泛化；（4）由農業專家雙人審查所有化學處置陳述，將模型忠實度與實務正確性分開報告。這些工作能把工程驗證推進至田間部署驗證。 | 後續研究有四個方向：（1）偵測與RAG實驗皆重複至少三次並擴及多種手機與作物，報告平均值與bootstrap信賴區間；（2）將標註一致性研究擴大至九類、不同拍攝條件與病徵嚴重度；（3）蒐集與訓練資料同領域的果園影像，以farm-level split評估跨果園泛化；（4）由兩位農業專家審查所有化學處置陳述，分別報告模型忠實度與實務正確性。這些工作可將工程驗證推進至田間部署驗證。 |
| 39 | 結論 | 本研究提出完全在地端執行的柑橘病蟲害辨識與接地式診斷方法。影像模型在九類測試集達mAP50=0.861、mAP50–95=0.641；端側RAG在40題評估中達Faithfulness=85.05%、Context Precision=100.0%與Context Recall=93.06%，並能防禦跨作物與領域外邊界問題。消融顯示知識切片粒度影響最大，微調模型則必須搭配護欄。實驗顯示，資料標註一致性、域相似性、檢索證據與安全護欄對系統可靠性的影響不低於模型架構本身。此方法可作為離線農業輔助工具的基礎，但所有防治建議仍應以官方標示與農業專業人員判斷為準。 | 本研究提出完全於端側執行的柑橘病蟲害辨識與接地式診斷方法。偵測模型於九類測試集的mAP50為0.861、mAP50–95為0.641；端側RAG於40題評估達Faithfulness 85.05%、Context Precision 100.0%與Context Recall 93.06%，並能防禦跨作物與領域外邊界問題。消融實驗顯示知識切片粒度影響最大，且微調模型須搭配護欄。整體結果顯示，資料標註一致性、領域相似性、檢索證據與安全護欄對系統可靠性的影響不亞於模型架構。此方法可作為離線農業輔助工具的基礎，但防治建議仍應以官方標示與農業專業人員判斷為準。 |
| 40 | 誌謝 | 本研究部分受國科會計畫115-2221-E-025-006支持，謹此致謝。 | 本研究部分經費由國家科學及技術委員會補助（NSTC 115-2221-E-025-006），謹此致謝。 |

</details>

## 12. 英文版論文

2026-09-26 依使用者指示製作英文版：Word 版 [taai2026-domestic-full-paper-en.docx](taai2026-domestic-full-paper-en.docx) 與 LaTeX 版 [taai2026-domestic-full-paper-en.tex](taai2026-domestic-full-paper-en.tex)，兩者文字相同。舊英文版（§7.3）的內容不再沿用。

### 12.1 翻譯原則

以中文修訂稿逐段翻譯，章節、段落、圖表與參考文獻一一對應，數字、引用編號與 23 筆參考文獻都與中文版相同。另有下列處理：

- **題目**：沿用作者群原英文版的題目 *An Offline On-Device Method for Citrus Pest and Disease Recognition with Grounded Diagnosis*
- **作者與單位**：英文姓名沿用原英文版；地址依中文版譯為「No. 129, Sec. 3, Sanmin Rd., North Dist., Taichung City 404336, Taiwan」
- **摘要**：範本規定 100–150 字，由中文版英文摘要的約 190 字精簡為 146 字；刪去開頭的動機說明，數字不變
- **數據疑義**：D1–D5 依決定維持原句，英文照譯（例如「about 30 KB」「top-ranked chunk」「two-standard-error upper bounds」）

#### 表 12-1：主要用語

| 中文 | 英文 |
| --- | --- |
| 端側 | on-device |
| 接地式診斷 | grounded diagnosis |
| 原子知識切片 | atomic knowledge chunks |
| 安全護欄 | safety guardrail |
| 邊界題、邊界防禦率 | boundary questions, boundary defense rate |
| 自適應檢索 | adaptive retrieval |
| 監督式微調 | supervised fine-tuning (SFT) |
| 知識解耦 | knowledge decoupling |
| 未變動八類 | eight unchanged classes |
| 偽科學誘餌 | pseudoscience bait |

### 12.2 格式

規定取自官方的[英文完整論文範本](https://taai2026.github.io/assets/downloads/template/taai2026-domestic-full-paper-template-en.docx)。Word 版直接以該範本的樣式與分節建立。

#### 表 12-2：英文範本的規定與做法

| 項目 | 範本規定 | 做法 |
| --- | --- | --- |
| 版面 | A4；雙欄、左右對齊；不加頁碼 | 沿用範本檔的分節：首頁上 35 mm、下 30 mm、左右 19 mm；雙欄節右 22.9 mm、欄距 8 mm。說明文字的 175 × 226 mm 列印區與範本檔略有出入，以範本檔為準 |
| 字型 | Times，不小於 9 pt | 範本樣式混用 Liberation Serif、Times、Courier 與新細明體，統一為 Times New Roman；內文 10 pt |
| 題目 | 14 pt 粗體、置中、全大寫 | 範例題目關掉了大寫；依說明文字採全大寫 |
| 作者 | 大小寫混排，列出所屬機構 | 姓名斜體、以上標標示單位；單位、地址與 E-mail 12 pt 置中 |
| 摘要 | 左欄開頭；100–150 字；另列 Keywords | 「ABSTRACT」標題、範本的斜體摘要樣式；146 字 |
| 標題 | 第一層全大寫、粗體、置中，前後各空一行，編號後加句點；第二層粗體靠左 | 如「1. INTRODUCTION」「2.1. Plant Disease Image Recognition」 |
| 段落 | 各節第一段不縮排，其後縮排 | 依範本 |
| 圖表 | 圖說「Fig. 1.」在圖下、表說「Table 1.」在表上，置中 | 依範本；表 1 用範本的三線表，9 pt |
| 誌謝與文獻 | 國科會計畫須註明編號；誌謝在參考文獻之前；文獻依字母或引用順序編號 | 依引用順序、IEEE 格式，9 pt、懸掛縮排 |
| 最後一頁 | 兩欄盡量等高 | 參考文獻後加連續分節，使兩欄平衡 |

### 12.3 驗證

#### 表 12-3：英文版的驗證

| # | 檢查 | 結果 |
| --- | --- | --- |
| 1 | 頁數 | Microsoft Word 16 排版 6 頁，第 6 頁兩欄平衡後仍有餘裕 |
| 2 | 數字與引用 | 38 段（含圖說、表說與誌謝）與中文版逐段比對，199 個數字與每段的引用編號都相同；摘要的數字與中文摘要相同 |
| 3 | 參考文獻 | 23 筆與中文版逐字相同；[1]–[23] 在正文皆有引用 |
| 4 | Word 版與 LaTeX 版 | 35 段正文逐段比對，186 個數字與 30 處引用一致；表 1 的五列與中文版相同 |
| 5 | docx 內容 | 摘要、正文與 23 筆文獻都逐字出現在 docx 中；文件屬性的標題為論文題目，作者欄空白 |
| 6 | 字型 | 匯出 PDF 的文字只使用 Times New Roman（一般、粗體、斜體、粗斜體） |
| 7 | LaTeX 版的編譯 | 本環境沒有 XeLaTeX，未編譯；各小節的數據來源註解沿用中文版 |

### 12.4 需要作者群確認

- 翻譯的用語與敘述：依 `AGENTS.md`，研究內容的敘述須經人類核准
- 英文題目是否與 OpenReview 登記的一致
- 英文地址的寫法
- 投稿用哪一個語言版本（§2.4 第 12 項）

## 13. 重現方式

投稿版為 Word 版 `taai2026-domestic-full-paper.docx`（英文版為 `taai2026-domestic-full-paper-en.docx`），以官方範本建立；以 Microsoft Word 開啟後另存為 PDF，即得投稿用的 PDF。LaTeX 版的文字與 Word 版相同，版面比照範本，但分頁未必一致，編譯方式如下：

```bash
# 需 XeLaTeX（中文版另需 xeCJK）；執行兩次以解析引用
xelatex taai2026-domestic-full-paper.tex
xelatex taai2026-domestic-full-paper.tex
```

圖 1、圖 2 的資料為 detection 庫的 `runs/detect/v5.7_v11_5/results.csv` 與 `eval/v5.7_v11_5/confusion_matrix.csv`，依 ultralytics 8.4 的樣式繪製。繪圖腳本與 Word 版的產生腳本依使用者指示不納入本庫。

## 14. 結論與限制

1. 原稿的端側 RAG 數字、兩張偵測圖與多處方法描述不是交付版本；第一輪已逐項更正，並新增 LLM+RAG 五階段消融
2. 第二輪依官方範本修正格式、依作者群指定調整作者排序，並潤飾文法與學術用語，Word 排版仍為 6 頁
3. 參考文獻依原版的引用順序與 IEEE 格式恢復，23 篇逐筆查核，更正 3 處書目錯誤
4. 五項數據疑義依指示只記錄；待辦與待決定事項集中在 §2.3、§2.4
5. 範本樣式的字型統一為標楷體＋Times New Roman；待辦 7–9 已查明，論文不需修改，但消融實測的原始資料未推送
6. 英文版依中文修訂稿重新翻譯，套用官方英文範本，Word 排版 6 頁，數字、引用與參考文獻與中文版相同

限制：

- 兩個 `.tex` 在本環境都無法編譯，分頁未必與 Word 相同
- Word 版在其他電腦上的分頁可能不同，上傳前須再確認
- 國科會計畫編號、通訊作者 E-mail 與聯絡地址無法由本庫驗證

本報告未涵蓋：

- **論文 PDF**：本庫 `.gitignore` 排除 PDF，產生與編譯方式見 §13
- **繪圖與轉檔腳本**：依使用者指示不納入本庫
- **實測數據本身**：依章節職責界線，數據留在〈系統測試與評估〉〈病蟲害辨識模型〉〈資料集分析〉各篇與 detection 庫，本章只引用
