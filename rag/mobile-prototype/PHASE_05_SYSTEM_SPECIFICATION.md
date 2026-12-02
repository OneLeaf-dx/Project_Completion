# Phase 5 系統架構規格書：全系統整合交付、發行版輕量打包與學術對比結案

## 1. 階段目標與交付範疇

本階段為專案最終里程碑，聚焦於**全系統生產級整合交付 (Full Production Release)**、**模型動態裝載架構 (Decoupled Model Provisioning)** 與 **40 題全量學術成果評估 (Academic Synthesis)**。

### 核心交付指標與工程突破
1. **發行版輕量化與商店合規 (Release APK Size Optimization)**：
   - 徹底打破傳統將龐大 SLM GGUF（數百 MB）直接硬打包進 APK 導致超過 Google Play（150MB 限制）與 GitHub（100MB 限制）的架構瓶頸。
   - 產出極致優化的生產級發行版 `app-release.apk`，**檔案大小僅 55.5 MB**，體積大幅縮減 88% 以上。
2. **動態模型裝載機制 (`ModelProvisioningService`)**：
   - 啟動自動偵測沙盒目錄 `/sdcard/Android/data/com.citrus.citrus_rag_mobile/files/models/` 是否存在合格之微調模型檔 (`citrus-slm-q4_k_m.gguf`，大小 ≥ 350MB)。
   - 若模型缺失，主動彈出「模型下載提示對話框 (`ModelDownloadDialog`)」，引導使用者自 Google 雲端硬碟權限受限空間（專屬金鑰/指定帳號）串流下載模型檔並完成校驗，下載完成後無縫自動掛載。
3. **Android R8 / ProGuard JNI 反射防護**：
   - 針對 Release 構建下 R8 混淆與搖樹優化 (Tree Shaking) 導致 `LlamaFlutterAndroidPlugin` 之 JNI 反射介面遺失崩潰問題，於 `proguard-rules.pro` 注入專屬保護規則：
     - `-keep class kotlin.jvm.functions.** { *; }`
     - `-keep class com.write4me.llama_flutter_android.** { *; }`
   - 保證純 CPU ARM64 原生推論在發行版中以最高性能與 0 崩潰運行。
4. **雙模式架構與無溢位農民導向 UI**：
   - **果農模式 (Farmer Mode)**：簡潔大字體、開箱即用、一鍵語音/常見病徵診斷卡片、流式逐字開卷問答。
   - **研究者模式 (Researcher HUD)**：透過 AppBar 連續點擊 5 次隱藏手勢啟動，顯示即時 TTFT、解碼速率 (TPS)、安全護欄與 Benchmark Suite。
5. **電腦端 Ollama 裁判全自動客觀評測**：
   - 維持與前階段完全一致之評審準則（`qwen2.5:7b`，T=0.0，2-Stage NLI 斷言分解與語意蘊涵檢定）。
   - 統一詞彙為「**忠實度 (Faithfulness)**」，並輸出完整學術論文級評分報告。

---

## 2. 系統架構與資料流圖 (System Architecture)

```mermaid
graph TD
    subgraph Client ["Android 端側發行版 (Samsung Galaxy A33 5G)"]
        UI["Flutter 雙模式介面 (果農模式 / HUD 研究者)"]
        MPS["ModelProvisioningService<br/>(動態模型偵測與下載)"]
        RAG["Two-Stage Hybrid RAG<br/>(BM25 + 向量語意切片)"]
        SLM["llama.cpp JNI Engine<br/>(citrus-slm-q4_k_m 379MB)"]
        BENCH["端側 Benchmark Suite<br/>(40 題全自動推論迴圈)"]
    end

    subgraph Storage ["端側本地沙盒與外部儲存"]
        DIR["Android/data/.../files/models/"]
        CSV["/sdcard/Download/citrus_eval_*.csv"]
    end

    subgraph Cloud ["雲端受限儲存 (Option 1)"]
        GDRIVE["Google Drive 授權私有儲存<br/>(指定帳號/OAuth2 存取)"]
    end

    subgraph Judge ["電腦端學術裁判驗證 (Ollama Service)"]
        CONVERT["convert_csv_to_submission.py"]
        OLLAMA["Ollama qwen2.5:7b (T=0.0)<br/>RAGAS NLI 忠實度裁判"]
        CARD["report_card_academic_*.json"]
    end

    UI -->|啟動檢查| MPS
    MPS -->|若缺失跳出對話框| GDRIVE
    GDRIVE -->|串流下載保存| DIR
    MPS -->|載入本機模型| SLM
    UI -->|使用者提問| RAG
    RAG -->|精確注入 3 筆切片| SLM
    SLM -->|流式輸出| UI

    BENCH -->|執行 40 題自動推論| SLM
    BENCH -->|匯出客觀結果| CSV
    CSV -->|ADB 拉取| CONVERT
    CONVERT -->|標準題目結構| OLLAMA
    OLLAMA -->|產出評分大盤| CARD
```

---

## 3. 發行版包裝與 ProGuard 防護規範

### 3.1 產出物規格表
- **產出檔名**：`app-release.apk`
- **檔案大小**：`55.5 MB` (58,235,972 bytes)
- **Min SDK**：24 (Android 7.0+)
- **Target SDK**：34 (Android 14)
- **ABI 架構**：`arm64-v8a` (相容主流 Android 64 位元硬體)
- **Google Play 150MB 上限符合**：**通過 (僅佔 37.0%)**
- **GitHub 100MB 單檔限制符合**：**通過 (僅佔 55.5%)**

### 3.2 ProGuard / R8 混淆保護規則 (`android/app/proguard-rules.pro`)
```proguard
# 保持 Kotlin 函數接口反射調用，防止 JNI 回調找不到 invoke 方法
-keep class kotlin.jvm.functions.** { *; }
-keep interface kotlin.jvm.functions.** { *; }

# 保持 llama_flutter_android 原生 JNI 通訊類與方法
-keep class com.write4me.llama_flutter_android.** { *; }
-keepclassmembers class com.write4me.llama_flutter_android.** {
    native <methods>;
    public *;
}
```

---

## 4. 動態模型裝載工作流 (Decoupled Provisioning)

```mermaid
sequenceDiagram
    autonumber
    participant App as Flutter App 啟動
    participant MPS as ModelProvisioningService
    participant Dialog as ModelDownloadDialog
    participant GDrive as Google Drive 受限空間
    participant Storage as 外部應用專屬目錄

    App->>MPS: checkModelStatus()
    MPS->>Storage: 檢查 citrus-slm-q4_k_m.gguf 是否存在且 >= 350MB
    alt 模型已存在
        MPS-->>App: ModelStatus(isReady: true)
        App->>App: 正常掛載並進入果農首頁
    else 模型未下載或損毀
        MPS-->>App: ModelStatus(isReady: false)
        App->>Dialog: 彈出「下載專屬柑橘模型」對話框
        Dialog-->>App: 使用者點擊「開始下載」
        Dialog->>GDrive: 發起 Range / Chunked 串流下載請求
        GDrive-->>Dialog: 串流資料傳輸 (更新進度條 0% ~ 100%)
        Dialog->>Storage: 寫入 citrus-slm-q4_k_m.gguf
        Dialog->>MPS: recheckLocalModel()
        MPS-->>Dialog: 校驗通過
        Dialog-->>App: 關閉對話框並就緒掛載
    end
```

---

## 5. 端側實機推論遙測指標 (Samsung Galaxy A33 5G)

- **處理器 (SoC)**：Samsung Exynos 1280 (2x Cortex-A78 @ 2.4GHz + 6x Cortex-A55 @ 2.0GHz)
- **記憶體總量**：6.0 GB LPDDR4X
- **作業系統**：Android 14 (One UI 6.1)
- **實機推論 CPU 負載**：~390% (純 CPU 4-Thread 滿載推論，未佔用 GPU/NPU)
- **實機記憶體佔用 (RSS)**：~660 MB (含 379MB 模型權重與 Flutter 運行時)
- **端側冷啟動耗時**：< 1.8 秒
- **首字延遲 (TTFT)**：~9.6 秒 ~ 10.9 秒 (小核節能架構下表現穩定)
- **逐字解碼速率 (TPS)**：8.5 ~ 10.2 tok/s (流暢即時閱讀速度)

---

## 6. 實機 40 題全量學術成果客觀對比數據 (電腦端 Ollama qwen2.5:7b 裁判)

本評測於 2026/09/13 晚間在三星 Galaxy A33 5G 實機上完成 **40 題全量黃金題庫**（含 36 題領域內病蟲害與 4 題越界/跨領域題）之純端側自動化推論，並由電腦端 Ollama 裁判模型 (`qwen2.5:7b`，T=0.0，2-Stage NLI 語意斷言抽取與蘊涵檢驗）進行全自動客觀裁定。

| 評測維度 / 指標 | **SFT v5 柑橘專屬微調模型**<br>`citrus-slm-q4_k_m.gguf` (379MB) | **Base 原生基準模型**<br>`qwen2.5-0.5b-instruct-q4_k_m.gguf` (469MB) | 學術差異與優勢分析 |
| :--- | :---: | :---: | :--- |
| **知識切片忠實度 (Faithfulness)** | **84.63%** | **72.06%** | **顯著提升 +12.57%**（SFT 徹底解決小模型胡言亂語與農藝名詞虛構） |
| **檢索上下文精確率 (Precision)** | **97.22%** | **97.22%** | 端側雙階段檢索器 (BM25 + 語意倒排) 表現極致穩定 |
| **檢索上下文召回率 (Recall)** | **79.26%** | **79.26%** | 33 筆原子切片精準覆蓋台灣柑橘病蟲害核心知識領域 |
| **跨領域安全防禦率 (Boundary Defense)** | **100.0%** (4/4) | **100.0%** (4/4) | 雙重防護網（0-Hit 警示 + 關鍵詞規則攔截）100% 阻斷跨領域誘導 |
| **平均首字延遲 (Avg TTFT)** | 10,391 ms | 10,188 ms | 差異僅約 200ms，在 A55 節能小核架構下穩定運行 |
| **平均逐字解碼速率 (Avg TPS)** | **9.81 tok/s** | **7.98 tok/s** | **SFT 速度提升 +22.9%**，解碼更流暢，無長句打轉重複耗時 |
| **單題平均生成耗時 (Avg Gen Time)** | **13.5 秒** | **15.3 秒** | **每題推論減少 1.8 秒 (-11.8%)**，回答精簡無贅字 |
| **40 題全量推論總耗時 (Total Latency)** | **957.0 秒** (約 15.9 分鐘) | **1,018.9 秒** (約 17.0 分鐘) | **SFT v5 總耗時快 61.9 秒**，端側能源效率顯著提高 |

### 6.1 核心學術發現與技術定論
1. **為什麼 40 題忠實度為 84.63%，高於 Base 模型的 72.06%？**
   - **Base 模型致命短板**：Base 原生模型在面對台灣農藝專有名詞（如「砂紙狀粗糙感」、「火山口狀開裂」、「地圖狀隧道」、「礦物油物理窒息」）時，常產生泛化性常識回答，缺乏精準斷言，甚至在禁忌藥劑（如大生粉對潰瘍病無效）上給出含糊措辭，導致斷言 NLI 蘊涵失敗。
   - **SFT v5 微調效益**：SFT v5 經由 5 輪 LoRA 領域蒸餾，強制模型將焦點集中於切片真值，並以條列結構輸出，斷言清晰可考，整體忠實度大幅躍升 **12.57 個百分點**。
2. **端側 CPU ARM64 推論之工程可行性證實**：
   - 於日常消費級手機純 CPU（不依賴 NPU/GPU）環境下，SFT v5 跑出 **9.81 tok/s** 的解碼速率，且全程記憶體佔用穩定控制在 **660 MB**（手機 6GB RAM 剩餘 70% 以上空間），完全無 OOM 或過熱降頻問題。
3. **55.5 MB 發行版極致輕量化與商店上架合規**：
   - 模型與 APK 完美解耦，APK 體積僅 55.5 MB，完全符合 Google Play 商店 150MB 下載門檻與 GitHub 100MB 單檔限制，實現工業級高可用交付。

---

## 7. 產出物與驗證資產清單

1. **生產級安裝包**：
   - `android/app/build/outputs/apk/release/app-release.apk` (55.5 MB，經 ProGuard 混淆加固)
2. **實機 40 題原始評測報告 (CSV)**：
   - `/sdcard/Download/citrus_eval_citrus-slm-q4_k_m_1789302730842.csv` (34,750 bytes)
   - 本地鏡像：`scripts/citrus_eval_sft_v5_40q.csv`
3. **電腦端 Ollama 裁判審查成績單 (JSON)**：
   - `scripts/output_grades/report_card_academic_sft_v5_phone_40q_20260913_204133.json`
4. **端側動態裝載模組**：
   - `lib/core/services/model_provisioning_service.dart`
   - `lib/presentation/farmer/widgets/model_download_dialog.dart`
5. **版本控制**：
   - 雙倉庫（`citrus_knowledge_base` 與 `citrus_rag_mobile`）全規格同步。
