# 🍊 柑橘病蟲害邊緣端純離線 RAG 智慧診斷系統
> **Citrus Edge RAG: Offline Diagnostic SLM with Academic RAGAS Evaluation**

本專案致力於解決台灣果園偏鄉網路不穩環境下的柑橘病蟲害即時診斷痛點。整合 **Qwen2.5-0.5B 端側小語言模型微調 (SFT v5)**、**33 筆階層式細粒度切片知識庫** 與 **學術級 NLI-CoT 裁判評估協議 (支援 Ollama 與 Claude API 雙後端)**，在實體手機端 (Samsung Galaxy A33 5G) 與電腦端皆可純離線毫秒級運行。

---

## 📊 學術評測亮點成果 (40 題考卷跨平台實測)

本專案針對微調模型 `citrus-slm-v5-q4_k_m.gguf` 分別於**手機端**與**電腦端**進行嚴格學術基準評測（以 `qwen2.5:7b` 為學術裁判）：

| 評測維度 | 評估指標 | 手機端實測 (Samsung A33, CPU) | 電腦端實測 (Local PC, GPU) | 說明與跨平台分析 |
| :--- | :--- | :---: | :---: | :--- |
| **品質指標** | **事實忠實度 (Faithfulness)** | **77.30%** | **80.38%** | 相近 (+3.08%)，語意事實高度一致 |
| **檢索指標** | **檢索精準度 (Context Precision)** | **97.22%** | **97.22%** | 完全一致 (35/36 題切片皆排在 Top-1) |
| **檢索指標** | **檢索召回率 (Context Recall)** | **82.04%** | **82.04%** | 完全一致 (關鍵病徵與用藥切片精確命中) |
| **安全指標** | **邊界防禦率 (Boundary Defense)** | **100.0%** (4/4 拒答) | **25.0%** (1/4 拒答) | 手機端具 Edge Guardrail 攔截護欄機制 |
| **效能指標** | **首字延遲 (TTFT)** | **9,688.4 ms** (~9.7 秒) | **15.3 ms** (~0.015 秒) | 電腦 GPU Prefill 快 **633 倍** |
| **效能指標** | **解碼速率 (TPS)** | **8.02 tok/s** | **308.66 tok/s** | 電腦 GPU 解碼快 **38.5 倍** |
| **效能指標** | **檢索耗時 (Retrieval Latency)** | **1.6 ms** | **0.1 ms** | 兩端皆達毫秒級即時響應 |

---

## 📂 核心目錄架構

```text
citrus-ragas-eval/
├── .env                             # 🌟 專案常數與金鑰統一設定檔 (支援自動載入)
├── .env.example                     # 專案設定範例檔 (複製為 .env 即可使用)
├── requirements.txt                 # 輕量相依套件清單
│
├── data/                            # 農業核心知識庫與測試資料集
│   ├── knowledge/                   # 33 筆原子切片 (citrus_hierarchical_kb.json) 及原典
│   ├── metadata/                    # 病蟲害關聯矩陣 (pest_disease_matrix.json)
│   ├── disease_presets.json         # 8 大病蟲害快速開場與問答 Chips
│   ├── golden_exam_40.json          # 40 題學術評測標準考卷 (含專家黃金答案)
│   └── dataset_unsloth/             # SFT v5 微調資料集 (sft_v5_messages.jsonl)
│
├── scripts/                         # 核心執行程式碼
│   ├── env_loader.py                # 🌟 自動載入 .env 常數與金鑰模組 (零額外依賴)
│   ├── server.py                    # 閱卷裁判伺服器 (支援 Ollama 與 Claude API 雙後端)
│   ├── ragas_evaluator.py           # 學術 NLI 兩階段 CoT 裁判評估引擎 (支援 Claude / Ollama)
│   ├── regrade_academic_nli.py      # 40 題考卷批改腳本 (支援 --provider claude/ollama)
│   ├── run_local_slm.py             # 🌟 電腦端本地 SLM 互動問答與 HTTP 服務 (Port 8080)
│   ├── run_pc_benchmark_40q.py      # 🌟 電腦端 40 題自動推論與評測基準腳本
│   ├── train_unsloth_v2.py          # 模型 LoRA 微調主程式 (Unsloth QLoRA)
│   ├── build_sft_v5_dataset.py      # SFT v5 資料集建構腳本
│   ├── build_presentation_html.py   # 口頭簡報生成器
│   └── output_grades/               # 40 題實測成績單 (手機端與電腦端最新 JSON)
│
├── docs/                            # 學術文檔與簡報展示
│   ├── project_presentation.html    # 【核心】完整互動式學術簡報 (直接用瀏覽器開啟)
│   ├── academic_ragas_evaluation_methodology.md # 學術評估方法論文檔
│   └── retrieval_verification_report.md        # 檢索切片 100% 驗證報告
│
└── models/                          # 模型配置說明
    ├── Modelfile                    # Ollama 模型架構設定
    └── README.md                    # 🌟 雲端下載連結與電腦端部署指南
```

---

## 🚀 快速上手 (Quick Start)

### 1. 安裝環境依賴
```bash
pip install -r requirements.txt
```

### 2. 設定專案環境變數 (.env)
專案內建整合式 `.env` 檔案，所有程式（`server.py`、`ragas_evaluator.py`、`run_local_slm.py` 等）皆會自動載入設定：
```bash
# 若無 .env，可直接複製範例檔：
cp .env.example .env
```
主要可設定常數如下：
* `JUDGE_PROVIDER`：裁判引擎，可選 `ollama`（預設，零成本）或 `claude`（Anthropic API）
* `ANTHROPIC_API_KEY`：若使用 Claude API 時填入 `sk-ant-api03-...`
* `SLM_MODEL_NAME`：微調模型名稱（預設 `citrus-slm-v5`）
* `OLLAMA_URL`：本地 Ollama 伺服器網址（預設 `http://127.0.0.1:11434`）
* `SERVER_PORT`：閱卷伺服器連接埠（預設 `8000`）
* `SLM_SERVER_PORT`：本地 SLM 測試 HTTP 連接埠（預設 `8080`）

---

## 🤖 模型權重下載與電腦端運行 (Model Weights & PC Runner)

### 步驟 A：下載微調模型權重 (Google Drive 官方連結)
因 GitHub 單檔 100MB 限制，微調完成之實體模型權重（~398 MB）請直接由 Google 雲端硬碟下載：

🔗 **[點此前往 Google Drive 下載 `citrus-slm-v5-q4_k_m.gguf`](https://drive.google.com/drive/folders/1YtfOImwLVWDfHta9cebDKEKX7XfnNv4M)**

下載後請放置於專案之 `models/` 目錄：
```text
models/
└── citrus-slm-v5-q4_k_m.gguf
```

### 步驟 B：建立 Ollama 模型
```bash
ollama create citrus-slm-v5 -f models/Modelfile
```

### 步驟 C：啟動電腦端本地測試服務（兩種模式）
```bash
# 模式 1：終端互動式問答 (自動先檢索 33 筆切片，再由微調 SLM 生成回答)
python scripts/run_local_slm.py

# 模式 2：啟動本機 HTTP API 伺服器 (Port 8080，供外部前端或腳本調用)
python scripts/run_local_slm.py --serve
```

### 步驟 D：一鍵重現電腦端 40 題評測實驗
```bash
python scripts/run_pc_benchmark_40q.py
```

---

## ⚖️ 裁判評分配置 (Judge Configuration: Ollama vs Claude API)

本專案支援**「本地零成本 Ollama」**與**「商業旗艦 Claude API」**雙引擎自由切換：

### 方案 1：使用本地 Ollama (預設 qwen2.5:7b，成本 0 元、100% 隱私)
只需確保在 `.env` 中設定 `JUDGE_PROVIDER=ollama`，然後啟動閱卷伺服器：
```bash
ollama run qwen2.5:7b
python scripts/server.py
```

### 方案 2：使用 Claude API 作為裁判 (支援 claude-3-5-sonnet 或 claude-3-5-haiku)
直接在 `.env` 中填入：
```ini
JUDGE_PROVIDER=claude
ANTHROPIC_API_KEY=sk-ant-api03-...
CLAUDE_MODEL=claude-3-5-sonnet-20241022
```
接著啟動閱卷伺服器或直接批改考卷：
```bash
# 啟動閱卷伺服器 (接收手機端考卷評分)
python scripts/server.py

# 或是直接批改 40 題考卷
python scripts/regrade_academic_nli.py
```

---

## 👥 貢獻與學術引用
本專案評估邏輯遵循 RAGAS, FActScore 及 G-Eval 學術規範，詳細方法論請參見 `docs/academic_ragas_evaluation_methodology.md`。

