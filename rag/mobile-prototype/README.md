<a id="english"></a>

**English** | [中文](#zh-tw)

# 🍊 On-device open-book Q&A system for citrus pests and diseases (Citrus Edge RAG Mobile)

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Platform-Android%207.0%2B%20(API%2024%2B)-3DDC84?logo=android&logoColor=white" alt="Android" />
  <img src="https://img.shields.io/badge/Architecture-Pure%20On--Device%20(ARM64%20CPU)-FF6F00" alt="Pure On-Device" />
  <img src="https://img.shields.io/badge/SLM-Qwen2.5--0.5B%20LoRA%20v5-blueviolet" alt="SLM" />
  <img src="https://img.shields.io/badge/APK%20Size-55.5%20MB-success" alt="APK Size" />
  <img src="https://img.shields.io/badge/Faithfulness-84.63%25-brightgreen" alt="Academic Faithfulness" />
  <img src="https://img.shields.io/badge/License-MIT-blue" alt="License" />
</p>

(This is the stand-alone on-device RAG prototype built before integration into the app; the delivered app is in [`app/`](../../app/).)

---

## 📖 Overview

Taiwanese orchards often sit in **mountain dead zones with weak or no signal**, so growers on their rounds cannot reach cloud large language models (such as ChatGPT or Claude) for pest and disease advice.

**Citrus Edge RAG Mobile** is a **fully on-device, offline agricultural expert system** built for mobile edge devices. It integrates a **domain fine-tuned small language model (SFT SLM)**, **local two-stage retrieval-augmented generation (on-device RAG)** and **a very lightweight release package**, and performs accurate open-book pest and disease diagnosis on an affordable consumer Android phone (Samsung Galaxy A33 5G) using **only the ARM64 CPU, with no cloud connection and no API cost**.

---

## ✨ Key highlights

### 1. 🌾 Fully local offline inference (100% offline, no API dependency)
- Uses the native C++ `llama.cpp` engine through JNI; inference never needs the internet, which solves the orchard dead-zone problem.
- Strictly private and offline; no telemetry leaves the device.

### 2. 🧠 Domain fine-tuned model (Citrus SLM v5)
- Five rounds of LoRA citrus-domain distillation on `Qwen2.5-0.5B-Instruct`, producing the compact 4-bit model `citrus-slm-q4_k_m.gguf` (only 379 MB).
- Under strict judging on the PC with Ollama (`qwen2.5:7b`, T=0.0), **chunk faithfulness on the full 40-question golden set reaches 84.63%** (well above the 72.06% of the un-tuned base model).

### 3. ⚡ Millisecond two-stage local RAG (Two-Stage Hybrid Retriever)
- Built-in **33 atomic knowledge chunks** distilled from authoritative Taiwanese agricultural sources.
- 2-gram / 3-gram phrase inverted index with a core-disease boost; **retrieval latency < 3 ms**, injecting the Top-3 relevant chunks.
- Adaptive thresholds for short questions and tolerance of Zhuyin homophone typos (e.g. 「黑點並」 is corrected to 「黑點病」).

### 4. 📦 Lightweight release with dynamic model loading (decoupled provisioning)
- Avoids an oversized install package from the large SLM weights: the release **`app-release.apk` is only 55.5 MB** (within Google Play's 150 MB limit and GitHub's 100 MB file limit).
- On first launch `ModelProvisioningService` checks for the local model; if missing, a guide dialog streams it from restricted cloud storage and mounts it seamlessly.
- Dedicated ProGuard / R8 rules protect the JNI reflection interface so release builds run at native speed without crashes.

### 5. 👨‍🌾 Grower-friendly two-mode interface (zero-overflow UX)
- **Farmer mode**: the default view, with large type, high contrast, quick cards for common YOLO symptoms and streamed word-by-word output.
- **Researcher HUD**: opened by tapping the top AppBar five times; shows live TTFT, decoding rate (TPS) and guardrail status, and includes an **on-device benchmark suite** with one-tap CSV export.

---

## 🏗️ System architecture

```mermaid
graph TD
    subgraph Client ["Android on-device release (Samsung Galaxy A33 5G)"]
        UI["Flutter two-mode UI (farmer / researcher HUD)"]
        MPS["ModelProvisioningService<br/>(model detection and download)"]
        RETRIEVER["Two-Stage Hybrid Retriever<br/>(BM25 + semantic inverted index, < 3ms)"]
        SLM["llama.cpp JNI Native Engine<br/>(citrus-slm-q4_k_m 379MB)"]
        BENCH["On-device Benchmark Suite<br/>(automatic 40-question inference and scoreboard)"]
    end

    subgraph Storage ["On-device sandbox and external storage"]
        DIR["Android/data/.../files/models/"]
        CSV["/sdcard/Download/citrus_eval_*.csv"]
    end

    subgraph Cloud ["Restricted cloud storage (Google Drive)"]
        GDRIVE["Restricted private cloud space (dedicated key / specified accounts)"]
    end

    UI -->|launch check| MPS
    MPS -->|model missing| GDRIVE
    GDRIVE -->|streamed download| DIR
    MPS -->|load local weights| SLM
    UI -->|user question| RETRIEVER
    RETRIEVER -->|inject Top-3 chunks| SLM
    SLM -->|streamed tokens| UI
    BENCH -->|automated evaluation loop| SLM
    BENCH -->|export evaluation report| CSV
```

---

## 📊 On-device inference performance (measured on Samsung Galaxy A33 5G)

Measured on a physical Android 14 device with full-load CPU inference on 4 threads:

| Telemetry | Value | Notes and engineering meaning |
| :--- | :---: | :--- |
| **Processor** | Samsung Exynos 1280 | 2x A78 @ 2.4GHz + 6x A55 @ 2.0GHz |
| **Compute unit** | **ARM64 CPU only (4 threads)** | No NPU/GPU dependency; works on most Android phones |
| **Release package size** | **55.5 MB** | Well under Google Play's 150 MB and GitHub's 100 MB limits |
| **On-device SLM size** | 379 MB (`citrus-slm-q4_k_m.gguf`) | Compact 4-bit quantization balancing accuracy and memory fit |
| **Inference memory (RSS)** | **~660 MB** | Stable, no leaks; over 70% headroom on a 6 GB RAM phone |
| **Mean chunk retrieval time** | **1.8 ~ 2.2 ms** | In-memory two-stage retrieval assembles the context in milliseconds |
| **Mean time to first token (TTFT)** | 10.3 s | Includes context prefill; steady on little-core architectures |
| **Mean decoding rate (TPS)** | **9.81 tok/s** | Smooth word-by-word reading experience |
| **Out-of-domain defense rate** | **100.0%** (4/4 questions) | No out-of-scope leakage; non-citrus and fake-disease questions correctly blocked |

---

## 📁 Directory structure

```text
citrus_rag_mobile/
├── android/                             # Android native configuration and ProGuard rules
│   ├── app/build.gradle.kts
│   └── app/proguard-rules.pro           # JNI reflection protection rules
├── assets/
│   ├── datasets/                        # evaluation question sets (golden_exam_40.json, golden_exam_12.json)
│   └── knowledge/                       # 33 atomic knowledge chunks (citrus_hierarchical_kb.json)
├── future_backlog/                      # backlog of proposed future features
│   ├── INDEX.md                         # proposal index
│   └── FEATURE_01_INTERACTIVE_DISEASE_KEYWORDS_AND_MODAL.md  # proposal: visual icon pop-ups for 8 diseases
├── lib/
│   ├── core/                            # core services
│   │   ├── config/                      # theme and constants
│   │   ├── mode/                        # two-mode manager (AppModeManager)
│   │   └── services/                    # retriever, SLM engine, guardrail, provisioning and evaluation services
│   ├── domain/models/                   # domain models: questions, results, knowledge chunks
│   └── presentation/                    # UI layer (farmer home, HUD dashboard, benchmark suite)
├── test/                                # full unit test suite (30/30 tests pass)
├── pubspec.yaml                         # dependencies
├── PHASE_05_SYSTEM_SPECIFICATION.md     # Phase 5 system architecture specification
└── FINAL_PROJECT_SUMMARY.md             # project development and results summary
```

---

## 🚀 Quick start

### 1. Requirements
* [Flutter SDK](https://flutter.dev/) (>= 3.24.0)
* Android SDK (API 34)
* A physical Android device connected (USB debugging enabled)

### 2. Install dependencies
```bash
flutter pub get
```

### 3. Model placement
Put the fine-tuned GGUF model in the app's external storage directory:
```text
/sdcard/Android/data/com.citrus.citrus_rag_mobile/files/models/citrus-slm-q4_k_m.gguf
```
*(If it is missing, the app shows a model download guide on launch)*

### 4. Run the unit tests
```bash
flutter test
```

### 5. Start a debug run
```bash
flutter run
```

---

## 📚 Related documents and specifications

* 📋 [Phase 5 system architecture specification (PHASE_05_SYSTEM_SPECIFICATION.md)](./PHASE_05_SYSTEM_SPECIFICATION.md)
* 📑 [Project development and results summary (FINAL_PROJECT_SUMMARY.md)](./FINAL_PROJECT_SUMMARY.md)
* 💡 [Backlog of future features (future_backlog/INDEX.md)](./future_backlog/INDEX.md)

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# 🍊 柑橘病蟲害端側智能開卷問答系統 (Citrus Edge RAG Mobile)

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Platform-Android%207.0%2B%20(API%2024%2B)-3DDC84?logo=android&logoColor=white" alt="Android" />
  <img src="https://img.shields.io/badge/Architecture-Pure%20On--Device%20(ARM64%20CPU)-FF6F00" alt="Pure On-Device" />
  <img src="https://img.shields.io/badge/SLM-Qwen2.5--0.5B%20LoRA%20v5-blueviolet" alt="SLM" />
  <img src="https://img.shields.io/badge/APK%20Size-55.5%20MB-success" alt="APK Size" />
  <img src="https://img.shields.io/badge/Faithfulness-84.63%25-brightgreen" alt="Academic Faithfulness" />
  <img src="https://img.shields.io/badge/License-MIT-blue" alt="License" />
</p>

---

## 📖 專案簡介 (Overview)

面對台灣果園常見之**山區通訊死角、微弱訊號或無網環境**，果農在巡園時難以即時連線雲端大型語言模型（如 ChatGPT、Claude）進行病蟲害諮詢。

**Citrus Edge RAG Mobile** 是一套專為邊緣行動裝置打造的**純端側離線智能農業專家系統**。本專案將「**領域微調小語言模型 (SFT SLM)**」、「**本地雙階段檢索增強生成 (On-Device RAG)**」與「**極致輕量化發行包裝**」深度整合，實現於平價消費級 Android 手機（Samsung Galaxy A33 5G）上，以**純 CPU ARM64 硬體、零雲端連線、零 API 費用**進行高精確度的病蟲害開卷診斷。

---

## ✨ 核心工程亮點 (Key Highlights)

### 1. 🌾 純本地離線推論 (100% Offline & Zero-API Dependency)
- 依靠端側 C++ `llama.cpp` JNI 底層引擎，推論過程完全不依賴外網，徹底解決果園通訊死角困境。
- 嚴格遵守隱私與離線高可用原則，無任何對外遙測外洩。

### 2. 🧠 專屬領域微調模型 (Citrus SLM v5)
- 基於 `Qwen2.5-0.5B-Instruct` 進行 5 輪 LoRA 柑橘領域知識蒸餾，產出 4-bit 緊湊量化模型 `citrus-slm-q4_k_m.gguf`（僅 379MB）。
- 經電腦端 Ollama (`qwen2.5:7b`，T=0.0) 嚴格學術裁判評測，40 題全量黃金題庫之**切片忠實度 (Faithfulness) 高達 84.63%**（大幅超越未微調 Base 原生模型的 72.06%）。

### 3. ⚡ 毫秒級雙階段本地 RAG (Two-Stage Hybrid Retriever)
- 內建台灣農業權威資料結構化提煉之 **33 筆原子知識切片**。
- 採用 2-gram / 3-gram 片語倒排索引與核心病害加乘演算法，**檢索延遲 < 3ms**，精準注入 Top-3 相關知識切片。
- 具備短問句自我調適門檻與注音同音錯字（如「黑點並」自動校正為「黑點病」）容錯防禦。

### 4. 📦 輕量化發行與動態模型裝載 (Decoupled Provisioning)
- 徹底解決大型 SLM 權重導致安裝包過大問題，正式發行版 **`app-release.apk` 僅 55.5 MB**（完全合規 Google Play 150MB 上限與 GitHub 100MB 單檔限制）。
- 首次啟動由 `ModelProvisioningService` 自動偵測本機模型，若缺失則彈出引導對話框自受限雲端空間串流下載並無縫掛載。
- 配置專屬 ProGuard / R8 混淆保護規則，防護 JNI 反射介面，確保 Release 模式以零崩潰 Native 速度運行。

### 5. 👨‍🌾 雙模式果農友善人機介面 (Zero-Overflow UX)
- **果農模式 (Farmer Mode)**：預設主視圖，大字體、高對比、YOLO 常見病徵快捷卡片、支援流式打字逐字輸出。
- **研究者模式 (Researcher HUD)**：透過頂部 AppBar 連續點擊 5 次隱藏手勢啟動，顯示即時 TTFT、解碼速率 (TPS)、安全防護狀態，並內嵌 **端側自動化評測套件 (Benchmark Suite)** 與一鍵 CSV 匯出功能。

---

## 🏗️ 系統架構圖 (System Architecture)

```mermaid
graph TD
    subgraph Client ["Android 端側發行版 (Samsung Galaxy A33 5G)"]
        UI["Flutter 雙模式介面 (果農模式 / HUD 研究者)"]
        MPS["ModelProvisioningService<br/>(動態模型偵測與下載)"]
        RETRIEVER["Two-Stage Hybrid Retriever<br/>(BM25 + 語意倒排索引, < 3ms)"]
        SLM["llama.cpp JNI Native Engine<br/>(citrus-slm-q4_k_m 379MB)"]
        BENCH["端側 Benchmark Suite<br/>(40 題全自動推論與跑分大盤)"]
    end

    subgraph Storage ["端側本機沙盒與外部儲存"]
        DIR["Android/data/.../files/models/"]
        CSV["/sdcard/Download/citrus_eval_*.csv"]
    end

    subgraph Cloud ["雲端受限儲存 (Google Drive)"]
        GDRIVE["受限私有雲空間 (專屬金鑰/指定帳號)"]
    end

    UI -->|啟動檢查| MPS
    MPS -->|模型缺失| GDRIVE
    GDRIVE -->|串流下載| DIR
    MPS -->|載入本地權重| SLM
    UI -->|使用者提問| RETRIEVER
    RETRIEVER -->|精準注入 Top-3 切片| SLM
    SLM -->|逐字流式打字| UI
    BENCH -->|自動化評測迴圈| SLM
    BENCH -->|匯出客觀評測報表| CSV
```

---

## 📊 實機硬體推論性能總表 (Samsung Galaxy A33 5G 實測)

本測試於 Android 14 實機環境下，以純 CPU 4-Thread 滿載推論測得：

| 遙測項目 (Telemetry) | 實測數值 | 備註與工程意義 |
| :--- | :---: | :--- |
| **受測硬體處理器** | Samsung Exynos 1280 | 2x A78 @ 2.4GHz + 6x A55 @ 2.0GHz |
| **推論計算單元** | **純 CPU ARM64 (4 執行緒)** | 零 NPU/GPU 依賴，相容絕大多數 Android 手機 |
| **發行版安裝包大小** | **55.5 MB** | 遠低於 Google Play 150MB 及 GitHub 100MB 限制 |
| **端側 SLM 模型大小** | 379 MB (`citrus-slm-q4_k_m.gguf`) | 4-bit 緊湊量化，兼顧精度與極致內存適配 |
| **推論記憶體佔用 (RSS)** | **~660 MB** | 運行穩定無洩漏，6GB RAM 手機餘裕超過 70% |
| **平均切片檢索耗時** | **1.8 ~ 2.2 ms** | 本機內存雙階段檢索，毫秒級完成上下文組裝 |
| **平均首字延遲 (TTFT)** | 10.3 秒 | 包含上下文 Prefill，小核架構下表現平穩 |
| **平均逐字解碼速率 (TPS)** | **9.81 tok/s** | 產生流暢自然的逐字閱讀體驗 |
| **跨領域安全防禦率** | **100.0%** (4/4 題) | 零越界外洩，100% 正確阻斷非柑橘與偽病害諮詢 |

---

## 📁 專案目錄結構 (Directory Structure)

```text
citrus_rag_mobile/
├── android/                             # Android 原生配置與 ProGuard 混淆規則
│   ├── app/build.gradle.kts
│   └── app/proguard-rules.pro           # JNI 反射防護規則
├── assets/
│   ├── datasets/                        # 評測題庫 (golden_exam_40.json, golden_exam_12.json)
│   └── knowledge/                       # 33 筆原子知識庫切片 (citrus_hierarchical_kb.json)
├── future_backlog/                      # 未來待開發功能提案儲備庫
│   ├── INDEX.md                         # 提案索引追蹤表
│   └── FEATURE_01_INTERACTIVE_DISEASE_KEYWORDS_AND_MODAL.md  # 8大病害視覺圖示彈窗提案
├── lib/
│   ├── core/                            # 核心服務層
│   │   ├── config/                      # 應用主題與常數配置
│   │   ├── mode/                        # 雙模式管理器 (AppModeManager)
│   │   └── services/                    # 檢索器、SLM 引擎、護欄、動態裝載與評測服務
│   ├── domain/models/                   # 題目、結果、知識切片等領域模型
│   └── presentation/                    # UI 視圖層 (果農首頁、HUD 儀表板、Benchmark 套件)
├── test/                                # 完整單元測試集 (30/30 測試全數通過)
├── pubspec.yaml                         # 專案依賴設定
├── PHASE_05_SYSTEM_SPECIFICATION.md     # Phase 5 系統架構規格書
└── FINAL_PROJECT_SUMMARY.md             # 全專案研發與成果總結報告
```

---

## 🚀 快速上手與本地運行 (Quick Start)

### 1. 環境前置要求
* [Flutter SDK](https://flutter.dev/) (>= 3.24.0)
* Android SDK (API 34)
* 連接一部實體 Android 裝置（需開啟 USB 調試模式）

### 2. 安裝依賴套件
```bash
flutter pub get
```

### 3. 模型放置路徑 (Model Placement)
請將微調後的 GGUF 模型檔放置於 Android 應用專屬外部儲存目錄：
```text
/sdcard/Android/data/com.citrus.citrus_rag_mobile/files/models/citrus-slm-q4_k_m.gguf
```
*(若未放置，App 啟動時將自動彈出模型下載引導對話框)*

### 4. 執行本機單元測試
```bash
flutter test
```

### 5. 啟動除錯執行
```bash
flutter run
```

---

## 📚 相關技術文件與規格書

* 📋 [Phase 5 系統架構規格書 (PHASE_05_SYSTEM_SPECIFICATION.md)](./PHASE_05_SYSTEM_SPECIFICATION.md)
* 📑 [全專案研發與成果總結報告 (FINAL_PROJECT_SUMMARY.md)](./FINAL_PROJECT_SUMMARY.md)
* 💡 [未來待開發功能儲備庫 (future_backlog/INDEX.md)](./future_backlog/INDEX.md)
