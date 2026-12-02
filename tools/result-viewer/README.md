<a id="english"></a>

**English** | [中文](#zh-tw)

# Citrus Pest and Disease Tools (柑橘病蟲害工具包)

[![CI](https://github.com/DreamOver9183/Citrus_Pest_and_Disease_Tools/actions/workflows/ci.yml/badge.svg)](https://github.com/DreamOver9183/Citrus_Pest_and_Disease_Tools/actions/workflows/ci.yml)

A toolkit for model management, dataset analysis and format conversion for citrus pest and disease detection. The back end is FastAPI + PyTorch (dual YOLO / SSDLite architecture), the front end is a React + Vite single-page app; both are packaged into one Docker image, with a PostgreSQL container holding the weight registry. One command, `docker compose up --build`, starts everything.

## Features

- **Model and device management**: upload YOLO (`.pt` / ZIP training output) or SSDLite (`.pth`) weights; training parameters and metric summaries are parsed automatically; CPU / CUDA / MPS device switching.
- **Ablation metrics and accuracy analysis**: automatic cropping, training curves and normalized confusion matrices, side-by-side comparison of several models.
- **Live image diagnosis**: drag in images or a whole folder for batch inference, adjust the confidence threshold live, compare the original with the inference result, and choose the inference resolution (320 / 416 / 512 / 640) to reproduce the app's real-time recognition conditions.
- **Dataset analysis**: upload a dataset ZIP in YOLO / COCO / Pascal VOC format; the format is detected automatically and image count, annotation count, class distribution and health checks are computed — **without ever extracting it**, so even multi-GB datasets are analyzed within a second.
- **Model format export**: convert `best.pt` to ONNX in one click, or to TFLite (LiteRT) in the Docker environment, run as a background job with download.
- **Local folder scan**: put training outputs or datasets (**folders or ZIPs**) into `LocalLibrary/` in the project root and click "Scan" to list every weight and dataset found; tick the items to load and use them directly — **no upload needed**, and the system only reads that folder, never writes.
- **Validation evaluation**: the loaded model **actually runs** over the dataset's test / valid split and recomputes mAP, per-class AP and recall, the confusion matrix and PR curves — not the old values recorded during training. Running several models on the same test set gives a fair ablation comparison, with an "AP × annotated box size" scatter plot for small-object analysis and ultralytics' label / prediction mosaics.
- **Per-image review (visual acceptance)**: in the "Validation" tab the model runs image by image over a split and **overlays annotated and predicted boxes on the same image**, using colour, line style and labels to separate correct, missed, false-positive and wrong-class boxes; filter and sort by class and error type, drag the confidence threshold to re-match live (no re-inference), and compare 320 vs 640, or `.pt` vs `.tflite` (Docker only), side by side. A self-contained HTML can be exported for others according to the filters. The counts on screen are explicitly labelled "not evaluation metrics".
- **Results report**: package one or more evaluations into a single self-contained HTML (all charts embedded, readable offline); print from the browser to save as PDF.
- **Weight registry**: a long-term ledger keyed by the SHA-256 of the weight file content, automatically recording each weight's **full training hyperparameters** (the whole `args.yaml`, 116 items in practice) and every measured metric (mAP@50, mAP@50-95, Precision, Recall, F1, **Micro-Accuracy / Jaccard index**). It is decoupled from the lifetime of loaded sessions — deleting a model or restarting the system keeps the records, and weights can be sorted and compared across runs.

## Tech stack

| Layer | Technology |
|---|---|
| Back end | FastAPI, Python 3.12, Ultralytics YOLO, PyTorch / TorchVision (SSDLite), ONNX Runtime, LiteRT (Docker only) |
| Database | SQLAlchemy 2.x; PostgreSQL 16 in Docker, automatically falling back to an SQLite file for local development and CI (zero setup) |
| Front end | React 18, Vite 5, Tailwind CSS, Axios, Recharts, react-dropzone |
| Deployment | Multi-stage Docker build (one app container serving front and back end + one database container), GitHub Actions CI |

## Quick start

### Option 1: Docker (recommended)

Requires Docker Desktop / Docker Engine.

```bash
docker compose up --build
```

Then open `http://localhost:8000` for all features (including TFLite export). This command also starts the PostgreSQL container for the weight registry; data is stored in the named volume `citrus-db-data` and survives container rebuilds.

> The database is an **optional** dependency: even if it fails to start, model loading, inference, dataset analysis and validation all work; only the "Weight registry" tab shows offline.

### Option 2: local development

Requires Node.js 20+ and Python 3.12+.

Back end:

```powershell
cd ShowResultsWeb/backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

Front end (in another terminal):

```bash
cd ShowResultsWeb/frontend
npm install
npm run dev
```

The front-end dev server (`http://localhost:5173`) proxies `/api`, `/static` and `/samples` to the back end on port 8000.

> In local development TFLite export shows as unavailable (LiteRT supports only Linux x86 / macOS); only ONNX export works. Use Docker for full functionality.
>
> Local development does **not** need PostgreSQL: without `DATABASE_URL`, the weight registry uses `ShowResultsWeb/backend/extracted_runs/registry.db` (SQLite) automatically.

## Project structure

```
ShowResultsWeb/backend/          FastAPI back end
  app/routers/                   API routes (sessions / datasets / exports / local_library / evaluations / reviews / reports / registry / devices / inference / metrics)
  app/core/envelope.py           unified API response envelope and error contract
  app/db/                        weight registry tables and connection layer (SQLAlchemy)
  app/services/                  business logic (model management, dataset analysis, export/evaluation jobs, report generation, registry, device probing)
  app/utils/                     read-only access to ZIPs and directories, YOLO run index, image cropping
  tests/                         pytest unit tests
ShowResultsWeb/frontend/         Vite + React front end
  src/api/client.js              unified API client (unwraps envelopes, normalizes errors)
  src/components/                tab components (sub-modules for dataset-analyzer / live-demo / metric-dashboard / system-specs / registry)
  src/context/                   global state (Context + separate hooks)
LocalLibrary/                    target of the local folder scan (filled by the user, not version-controlled)
reports/                         results reports produced by validation (HTML, not version-controlled)
docs/architecture.md             system architecture (module responsibilities, key design decisions, known limitations)
e2e_tests/                       end-to-end tests (driven by real files in LocalLibrary/)
.github/workflows/ci.yml         CI (back-end pytest on SQLite and on PostgreSQL; front-end build)
```

For module responsibilities, design decisions and technical details of every feature, see [docs/architecture.md](docs/architecture.md); if you develop with an AI agent (such as Claude Code), read [CLAUDE.md](CLAUDE.md) first (not included in this snapshot).

## Tests

The back end has a pytest suite covering ZIP safety, dataset parsing, export flows and more:

```powershell
cd ShowResultsWeb/backend
pip install -r requirements-dev.txt
pytest -v
```

The front end currently uses `npm run build` as a compile check (no automated test framework yet); CI covers both.

End-to-end tests require the back end to be running and are driven by real files in `LocalLibrary/`, in 16 stages (API envelope contract, scan, tick-to-load, metrics, inference, dataset analysis, ONNX/TFLite export, validation, results report, per-image review, registry entry and hash matching, metric cross-check, ledger persistence, deletion safety):

```bash
python e2e_tests/e2e_local_library.py
```

When `LocalLibrary/` is empty the tests skip gracefully. Set `E2E_SKIP_TFLITE=1` to skip the TFLite export, which takes about 110 seconds.

## Known limitations

- **TFLite (LiteRT) export works only in Docker / Linux**: in local Windows development it shows as unavailable with the reason.
- **COCO / Pascal VOC dataset parsing has not been validated on real material**: every dataset this project actually used is in YOLO format; these two formats are implemented from the specification only.
- **SSDLite (`.pth`) models cannot be exported**: only the YOLO architecture converts to ONNX / TFLite.
- **Local folder scan results are not persisted**: models and datasets from LocalLibrary exist only in memory and must be rescanned after a back-end restart (normally uploaded content is kept).
- **Validation supports only the YOLO architecture**: `model.val()` is Ultralytics-specific; SSDLite would need a separate evaluation flow, so the UI shows it disabled with the reason.
- **Micro-Accuracy is a threshold-dependent metric**: it comes from Ultralytics' confusion matrix with that package's default matching thresholds conf = 0.25 / IoU = 0.45 (the metric definition document says IoU ≥ 0.5; this gap is stored with every record and labelled in the UI). It cannot be read side by side with mAP, which integrates over all thresholds.
- **The weight registry is never cleaned automatically**: deleting a model or an evaluation does not delete ledger content (that is its value); remove entries yourself from the "Weight registry" tab when needed.
- **Uploaded dataset ZIPs cannot be used for evaluation**: the analysis never extracts them, and image bytes are released when the request ends. Use a local folder instead.
- **No COCO-style size-bucket AP**: the relation between scale and performance is shown as "per-class AP × median box area" instead.
- **Per-image review counts are not evaluation metrics**: they come from per-image greedy matching (same class, IoU ≥ 0.5) to find problem images, and cannot be compared directly with mAP, Precision or Recall.
- **TFLite inference in per-image review works only in Docker**: an FP32 `.tflite` exported by this tool (end2end on) was verified side by side with the `.pt` and the boxes almost coincide; other export settings have not been tested.

For the full list of known limitations and the technical background of each, see [docs/architecture.md](docs/architecture.md#12-已知限制).

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# 柑橘病蟲害工具包 Citrus Pest and Disease Tools

[![CI](https://github.com/DreamOver9183/Citrus_Pest_and_Disease_Tools/actions/workflows/ci.yml/badge.svg)](https://github.com/DreamOver9183/Citrus_Pest_and_Disease_Tools/actions/workflows/ci.yml)

柑橘病蟲害偵測的模型管理、資料集分析與格式轉換工具包。後端為 FastAPI + PyTorch（YOLO / SSDLite 雙軌架構），前端為 React + Vite 單頁應用，前後端打包成單一 Docker 映像檔，搭配一個 PostgreSQL 容器保存權重登錄簿，`docker compose up --build` 一個指令即可啟動。

## 功能特色

- **模型與裝置管理**：上傳 YOLO（`.pt` / ZIP 訓練成果）或 SSDLite（`.pth`）權重，自動解析訓練參數與指標摘要；支援 CPU / CUDA / MPS 裝置切換。
- **消融指標與精度分析**：自動裁切、繪製訓練曲線與正規化混淆矩陣，多模型並排比較。
- **即時影像診斷**：拖放圖片或整個資料夾即可批次推論，支援信心閾值即時調整、原圖與推論結果對照，並可指定推論解析度（320／416／512／640），重現 App 端即時辨識的條件。
- **資料集分析**：上傳 YOLO / COCO / Pascal VOC 格式的資料集 ZIP，自動辨識格式並統計影像數、標註數、類別分佈與健檢結果——**全程不解壓縮**，數 GB 的資料集也能在一秒內完成分析。
- **模型格式匯出**：一鍵將 `best.pt` 轉換為 ONNX，或於 Docker 環境轉換為 TFLite（LiteRT），背景 job 執行並提供下載。
- **本機資料夾掃描**：把訓練成果或資料集（**資料夾或 ZIP 皆可**）放進專案根目錄的 `LocalLibrary/`，按一下「掃描」即可列出找到的所有權重與資料集，勾選要載入的項目直接使用——**不需上傳**，系統對該資料夾只讀不寫。
- **驗證評估**：讓載入的模型**實際跑過**資料集的 test / valid split，重新計算 mAP、逐類別 AP 與召回率、混淆矩陣與 PR 曲線——不是沿用訓練時記錄的舊數值。多個模型跑同一份測試集即可做公平的消融比較，並附「AP × 標註框尺寸」散點圖用於分析小物件表現，以及 ultralytics 的標註／預測縮圖拼接。
- **逐張檢視（看圖驗收）**：在「驗證評估」分頁讓模型逐張跑過 split，把**標註框與預測框疊在同一張圖上**，以顏色、線型與標籤區分正確、漏抓、誤報與類別錯；可依類別與錯誤類型篩選排序、拖動信心門檻即時重新配對（不重新推論），並把 320 與 640、或 `.pt` 與 `.tflite`（僅 Docker）的結果逐張並排。可依篩選條件匯出自足 HTML 給他人檢視。畫面上的計數明確標示為「非評估指標」。
- **成果報告**：把一或多份評估打包成單一自足的 HTML（圖表全部內嵌，離線可讀），瀏覽器列印即可另存 PDF。
- **權重登錄簿**：以權重檔內容的 SHA-256 為身分的長期帳本，自動記錄每顆權重的**完整訓練超參數**（整份 `args.yaml`，實測 116 項）與歷次實測指標（mAP@50、mAP@50-95、Precision、Recall、F1、**Micro-Accuracy / Jaccard index**）。與已載入的 Session 生命週期脫鉤——刪掉模型、重啟系統，紀錄都還在，可跨權重排序比較。

## 技術棧

| 層級 | 技術 |
|---|---|
| 後端 | FastAPI、Python 3.12、Ultralytics YOLO、PyTorch / TorchVision（SSDLite）、ONNX Runtime、LiteRT（僅 Docker） |
| 資料庫 | SQLAlchemy 2.x；Docker 用 PostgreSQL 16，本機開發與 CI 自動落回 SQLite 檔案（零設定） |
| 前端 | React 18、Vite 5、Tailwind CSS、Axios、Recharts、react-dropzone |
| 部署 | Docker 多階段建置（應用單一容器同時服務前後端 + 一個資料庫容器）、GitHub Actions CI |

## 快速開始

### 方式一：Docker（建議）

需求：Docker Desktop / Docker Engine。

```bash
docker compose up --build
```

啟動後開啟 `http://localhost:8000` 即可使用完整功能（含 TFLite 匯出）。此指令會一併啟動權重登錄簿的 PostgreSQL 容器，資料存在 named volume `citrus-db-data`，重建容器不會遺失。

> 資料庫是**可選**相依：即使它起不來，模型載入、推論、資料集分析與驗證評估都照常運作，只有「權重登錄簿」分頁會顯示離線。

### 方式二：本機開發

需求：Node.js 20+、Python 3.12+。

後端：

```powershell
cd ShowResultsWeb/backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

前端（另開一個終端機）：

```bash
cd ShowResultsWeb/frontend
npm install
npm run dev
```

前端開發伺服器（`http://localhost:5173`）會將 `/api`、`/static`、`/samples` 代理至後端的 8000 埠。

> 本機開發模式下 TFLite 匯出會顯示為不可用（LiteRT 僅支援 Linux x86 / macOS），僅 ONNX 匯出可用；完整功能請使用 Docker。
>
> 本機開發**不需要**安裝 PostgreSQL：未設定 `DATABASE_URL` 時，權重登錄簿會自動使用 `ShowResultsWeb/backend/extracted_runs/registry.db`（SQLite）。

## 專案結構

```
ShowResultsWeb/backend/          FastAPI 後端
  app/routers/                   API 路由（sessions / datasets / exports / local_library / evaluations / reviews / reports / registry / devices / inference / metrics）
  app/core/envelope.py           統一的 API 回應信封與錯誤契約
  app/db/                        權重登錄簿的資料表與連線層（SQLAlchemy）
  app/services/                  業務邏輯（模型管理、資料集分析、匯出/評估 job、報告產生、登錄簿、裝置探測）
  app/utils/                     ZIP 與目錄的唯讀讀取層、YOLO run 索引、圖片裁切
  tests/                         pytest 單元測試
ShowResultsWeb/frontend/         Vite + React 前端
  src/api/client.js              統一 API 客戶端（拆信封、錯誤正規化）
  src/components/                各分頁元件（依 dataset-analyzer / live-demo / metric-dashboard / system-specs / registry 拆分子模組）
  src/context/                   全域狀態（Context + 拆分後的獨立 hook）
LocalLibrary/                    本機資料夾掃描的目標（使用者自行放入，不進版控）
reports/                         驗證評估產生的成果報告（HTML，不進版控）
docs/architecture.md             系統架構文件（模組職責、關鍵設計決策、已知限制）
e2e_tests/                       端到端測試（以 LocalLibrary/ 的真實檔案驅動）
.github/workflows/ci.yml         CI（後端 pytest：SQLite 與 PostgreSQL 各一輪；前端建置）
```

完整的模組職責、設計決策與各項功能的技術細節，請參考 [docs/architecture.md](docs/architecture.md)；若使用 AI 代理（如 Claude Code）協作開發，請先閱讀 [CLAUDE.md](CLAUDE.md)。

## 測試

後端擁有涵蓋 ZIP 安全性、資料集解析、匯出流程等情境的 pytest 測試套件：

```powershell
cd ShowResultsWeb/backend
pip install -r requirements-dev.txt
pytest -v
```

前端目前以 `npm run build` 作為編譯檢查（尚無自動化測試框架），CI 已涵蓋兩者。

端到端測試需要後端已在執行，並以 `LocalLibrary/` 內的真實檔案驅動，共 16 個階段（API 信封契約、掃描、勾選載入、指標、推論、資料集分析、ONNX/TFLite 匯出、驗證評估、成果報告、逐張檢視、登錄簿入帳與雜湊對照、指標交叉驗算、帳本存活性、刪除安全性）：

```bash
python e2e_tests/e2e_local_library.py
```

`LocalLibrary/` 是空的時會優雅跳過。設 `E2E_SKIP_TFLITE=1` 可略過耗時約 110 秒的 TFLite 匯出。

## 已知限制

- **TFLite（LiteRT）匯出僅支援 Docker / Linux 環境**：本機 Windows 開發模式下會顯示為不可用並說明原因。
- **COCO / Pascal VOC 資料集解析未經真實素材驗證**：本專案實際使用的資料集皆為 YOLO 格式，這兩種格式僅依規格實作。
- **SSDLite（`.pth`）模型不支援格式匯出**：僅 YOLO 架構可轉換為 ONNX / TFLite。
- **本機資料夾掃描的結果不會持久化**：LocalLibrary 來源的模型與資料集只存在於記憶體，後端重啟後需重新掃描（一般上傳的內容仍照常保留）。
- **驗證評估僅支援 YOLO 架構**：`model.val()` 是 Ultralytics 專屬，SSDLite 需要另一套評估流程，UI 上會顯示但停用並說明原因。
- **Micro-Accuracy 是門檻相依的指標**：它取自 Ultralytics 的混淆矩陣，配對門檻為該套件的預設值 conf = 0.25 / IoU = 0.45（指標定義文件寫的是 IoU ≥ 0.5，這個落差已隨每筆紀錄存下並在介面標明）。與對所有門檻積分的 mAP 不可直接並列解讀。
- **權重登錄簿不會自動清理**：刪除模型或評估紀錄都不會連帶刪除帳本內容（那正是它的價值），需要時請從「權重登錄簿」分頁自行移除。
- **上傳的資料集 ZIP 無法用於評估**：分析階段完全不解壓縮，影像位元組在請求結束後即釋放。請改用本機資料夾。
- **評估未提供 COCO 式分桶 AP**：以「每類別 AP × 中位框面積」呈現尺度與表現的關係作為替代。
- **逐張檢視的計數不是評估指標**：它是逐張的貪婪配對（同類別 IoU ≥ 0.5），用來找出有問題的影像，不可與 mAP、Precision、Recall 直接比較。
- **逐張檢視的 TFLite 推論僅支援 Docker**：已用本工具匯出的 FP32 `.tflite`（end2end 開）與 `.pt` 並排驗證框幾乎重疊，其他匯出設定尚未實測。

更完整的已知限制清單與各項限制的技術背景，請參考 [docs/architecture.md](docs/architecture.md#12-已知限制)。
