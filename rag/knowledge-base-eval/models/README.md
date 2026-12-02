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
