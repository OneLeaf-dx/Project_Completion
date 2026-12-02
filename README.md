# 一葉知病 OneLeaf：柑橘病蟲害離線辨識與防治諮詢

國立臺中科技大學資訊工程系 115 級實務專題（專題編號 E34）。Android App 以手機拍攝柑橘葉片，在裝置上離線完成病蟲害辨識，再由本地小型語言模型（LLM）依農業機關資料檢索並整理防治建議，全程不需網路。

> 本儲存庫是專題結案時的**快照**（2026-12），不含開發歷程的 git 紀錄。文件中連到 `github.com/OneLeaf-dx/...` 的連結指向開發期間的非公開儲存庫，外部無法開啟。
>
> 防治建議由小型 LLM 產生，可能出錯；實際用藥請以農業部動植物防疫檢疫署農藥資訊服務網的最新登記與藥劑標示為準。

## 系統組成

| 模組 | 內容 | 位置 |
| --- | --- | --- |
| 影像辨識 | YOLO26-nano-P2，9 類病蟲害；訓練、評估、匯出與手機 TFLite 量測 | [`detection/`](detection/) |
| 資料集 | 農業部提供之標註資料，v5.7（train 7,264／valid 401／test 401 張） | 限制存取，見 [`DATA.md`](DATA.md) |
| 語言模型 | Qwen2.5-0.5B-Instruct ＋ LoRA 微調，量化為 GGUF Q8_0 | 訓練流程 [`app/tools/sft/`](app/tools/sft/)，索引 [`llm/`](llm/)；模型檔見 [`MODELS.md`](MODELS.md) |
| 知識庫與檢索 | 34 筆原子切片知識庫、N-gram 檢索、評測 | [`rag/knowledge-base-eval/`](rag/knowledge-base-eval/)、App 內 `app/assets/` 與 `app/lib/` |
| 端側 RAG 原型 | 整合進 App 前的端側 RAG 獨立版本（Flutter） | [`rag/mobile-prototype/`](rag/mobile-prototype/) |
| App | Flutter（Android），TFLite 偵測＋llama.cpp 生成，版本 1.0.0 | [`app/`](app/) |
| 工具 | 偵測模型管理、資料集分析與驗證評估工具（網頁介面） | [`tools/result-viewer/`](tools/result-viewer/) |
| 文件 | 成果報告書、研究紀錄 | [`docs/report/`](docs/report/)、[`docs/research/`](docs/research/) |

## 主要結果

數據與測試條件詳見[成果報告書](docs/report/OneLeaf_final_report_v1.pdf)第 3、9 節。

| 項目 | 數值 |
| --- | --- |
| 偵測 test mAP50／mAP50–95（v13，401 張） | 0.861／0.641 |
| App 使用的 TFLite fp32@640 test mAP50 | 0.857 |
| 檢索 Hit Rate@2（88 題中有相關切片的 76 題） | 88.2%（67／76） |
| 回答忠實度 Faithfulness（88 題，三位 LLM 裁判平均） | 80.7% |
| Galaxy A33 端到端延遲（中位數，總時間／首字） | 29.9 秒／9.8 秒 |

## 取得與執行

- **安裝 App**：從本儲存庫 Releases 的 `v1.0.0` 下載 `OneLeaf-1.0.0-with-model.apk`（內含模型，約 600 MB）或 `OneLeaf-1.0.0.apk`（不含模型，約 69 MB，需另外匯入模型檔）。說明見 [`app/README.md`](app/README.md)。
- **自行建置 App**：需 Flutter SDK（Dart `^3.12.2`）、Android SDK 與 NDK；`cd app && flutter build apk --release`；未提供正式簽章金鑰時以 debug 金鑰簽章。
- **模型與資料**：見 [`MODELS.md`](MODELS.md)、[`DATA.md`](DATA.md)。

各子資料夾保留原本的 README，說明各自的環境與指令。

## 團隊

- 指導老師：Huan-Yu Chen
- 組員：Cheng-Yan Cai、You-Jia Huang、Chen-En Chien、Yuan-Chin Tu

分工見成果報告書第 13 節。

## 授權

【待定】
