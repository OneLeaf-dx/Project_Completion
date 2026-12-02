<a id="english"></a>

**English** | [中文](#zh-tw)

# 🤖 Model weights download and PC running guide

This project uses a small language model (SLM) fine-tuned for agriculture, focused on accurate diagnosis and pesticide advice for citrus pests and diseases in Taiwan (Ponkan and Murcott).

---

### 1. Model specifications
* **Base SLM**: Qwen/Qwen2.5-0.5B-Instruct
* **SFT target**: `citrus-slm-v5-q4_k_m.gguf` (~398 MB)
* **Quantization**: GGUF 4-bit (Q4_K_M), balancing low memory use and inference accuracy.
* **Hardware**: any ordinary computer with 4 GB RAM or more (Windows / Mac / Linux / CPU / GPU) reaches 300+ tok/s.

---

### 2. Downloading the weights (Google Drive link)
The fine-tuned GGUF weight file is hosted on the team's shared Google Drive:

🔗 **[Google Drive weights download](https://drive.google.com/drive/folders/1YtfOImwLVWDfHta9cebDKEKX7XfnNv4M)**

> **Where to put it**:
> after downloading, place `citrus-slm-v5-q4_k_m.gguf` directly in this project's `models/` directory:
> ```bash
> models/
> ├── Modelfile
> ├── README.md
> └── citrus-slm-v5-q4_k_m.gguf    <-- put it here
> ```

---

### 3. Running the fine-tuned model on a PC

The project offers two ways to run it on a computer:

#### Option 1: register and run with Ollama (recommended ⭐⭐⭐)
1. Install [Ollama](https://ollama.com/) (Windows / Mac / Linux)
2. Make sure `models/citrus-slm-v5-q4_k_m.gguf` is in place
3. Run the create command in the project root (reads `models/Modelfile`):
   ```bash
   ollama create citrus-slm-v5 -f models/Modelfile
   ```
4. Talk to the citrus plant doctor in the terminal:
   ```bash
   ollama run citrus-slm-v5
   ```

#### Option 2: the project's own local Python RAG tool (stays in the terminal ⭐⭐⭐)
The project includes `scripts/run_local_slm.py`, which mimics the phone: **it retrieves from the 33 local pest and disease chunks and feeds them to the fine-tuned model for generation**:
```bash
# 1. Interactive question-and-answer mode in the terminal
python scripts/run_local_slm.py

# 2. Or start a local HTTP API service (port 8080) for other programs
python scripts/run_local_slm.py --serve
```

---

### 4. Other sharing and release channels
For later demonstrations, also consider:
* **Hugging Face Hub**: create a model repository (e.g. `username/citrus-slm-v5-gguf`).
* **GitHub Releases**: upload directly on the repository's release page (GitHub Releases accept files up to 2 GB).

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# 🤖 模型權重下載與電腦端運行指南 (Model Weights & PC Running Guide)

本專案使用經過專屬農業微調的小型語言模型（SLM），專注於台灣柑橘（椪柑、茂谷柑）病蟲害之精準診斷與用藥建議。

---

### 1. 模型基本規格
* **基底模型 (Base SLM)**: Qwen/Qwen2.5-0.5B-Instruct
* **微調版本 (SFT Target)**: `citrus-slm-v5-q4_k_m.gguf` (~398 MB)
* **量化格式**: GGUF 4-bit (Q4_K_M)，平衡低記憶體佔用與高推論精準度。
* **硬體需求**: 任何配備 4GB 以上 RAM 的一般電腦 (Windows / Mac / Linux / CPU / GPU) 皆可達到 300+ tok/s 毫秒級推論。

---

### 2. 權重下載方式 (Google Drive 官方連結)
微調完成的實體 GGUF 權重檔案已託管於小組共用 Google 雲端硬碟：

🔗 **[Google Drive 雲端權重下載連結](https://drive.google.com/drive/folders/1YtfOImwLVWDfHta9cebDKEKX7XfnNv4M)**

> **放置路徑說明**：
> 下載後請將 `citrus-slm-v5-q4_k_m.gguf` 檔案直接放置於本專案的 `models/` 目錄下：
> ```bash
> models/
> ├── Modelfile
> ├── README.md
> └── citrus-slm-v5-q4_k_m.gguf    <-- 放置於此
> ```

---

### 3. 電腦端如何運行此微調模型？

專案提供兩種電腦端運行方式，組員可自由選擇：

#### 方式一：使用 Ollama 註冊與運行（推薦 ⭐⭐⭐）
1. 電腦安裝 [Ollama](https://ollama.com/) (Windows / Mac / Linux 皆支援)
2. 確認 `models/citrus-slm-v5-q4_k_m.gguf` 已放置就緒
3. 在專案根目錄執行建立指令（讀取 `models/Modelfile`）：
   ```bash
   ollama create citrus-slm-v5 -f models/Modelfile
   ```
4. 在終端直接與柑橘植物醫生交談：
   ```bash
   ollama run citrus-slm-v5
   ```

#### 方式二：使用專案專屬 Python 本地 RAG 工具（免跳出終端 ⭐⭐⭐）
專案內建了 `scripts/run_local_slm.py`，模擬手機端：**自動檢索本地 33 筆病蟲害切片 ＋ 送入微調大腦推理生成**：
```bash
# 1. 終端互動式問答模式
python scripts/run_local_slm.py

# 2. 或是啟動本機 HTTP API 服務模式 (Port 8080) 供其他程式呼叫
python scripts/run_local_slm.py --serve
```

---

### 4. 更多分享與發行管道
若後續有其他展示需求，亦可考慮：
* **HuggingFace Hub**：建立 Model Repository（例如 `username/citrus-slm-v5-gguf`）。
* **GitHub Releases**：在 GitHub 倉庫 Release 頁面直接上傳（GitHub Release 支援單檔 2GB 附件）。
