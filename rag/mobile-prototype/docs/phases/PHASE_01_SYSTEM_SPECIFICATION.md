# 柑橘病蟲害邊緣端多模態 RAG 系統 (citrus_rag_mobile)
## Phase 1 系統規格說明書 (System Specification)

> **階段名稱**：Phase 1 — 專案基底骨架、雙模架構與 Chrome 模擬器驗證  
> **專案路徑**：C:\Users\user\Documents\GitHub\citrus_rag_mobile  
> **完成時間**：2026-09-13  
> **軟硬體環境**：Flutter 3.44.5 / Dart 3.12.2 / Android API 36 / Chrome 153  
> **版本標籤**：1.0.0-phase1 (Git Commit: 57322f4)  

---

### 1. 階段目標達成檢核 (Phase Goals Checklist)

| 目標項目 | 規劃內容 | 實作結果 | 驗證方式 |
| :--- | :--- | :---: | :--- |
| **Clean Architecture 架構** | 分離 core/, presentation/, 模組化規格目錄 | ✅ 達成 | 目錄結構符合規範，依賴解耦 |
| **雙模式架構 (Scheme A)** | 編譯期旗標條件編譯 (Tree-shaking) | ✅ 達成 | --dart-define=ENABLE_BENCHMARK_MODULE=false |
| **雙模式架構 (Scheme B)** | 運行期「果農純淨」vs「5連點專家 HUD」切換 | ✅ 達成 | 650ms 內連續 5 點解鎖，單元測試 100% 通過 |
| **Chrome 模擬手機外框** | 412×860 dp 擬真 Galaxy A33 機身、居中陰影與相機孔 | ✅ 達成 | Web 構建通過 (lutter build web)，支援縮放與滿版切換 |
| **YOLOv8 接口預留** | 模擬點擊病徵帶入與相機按鈕接口 | ✅ 達成 | 4 大常見病徵快捷卡片，相機預留回調 |
| **跨平台構建驗證** | Web (Chrome) 與 Android Debug APK | ✅ 達成 | Web (34.4s) 與 APK (58.5s) 雙平台 0 錯誤構建 |

---

### 2. 架構藍圖與目錄規格 (Directory Blueprint)

`
citrus_rag_mobile/
├── lib/
│   ├── main.dart                                // 應用程式進入點與 MultiProvider 注入
│   ├── core/
│   │   ├── config/
│   │   │   ├── app_config.dart                  // 編譯期常數 (ENABLE_BENCHMARK_MODULE, IS_FARMER_PRODUCTION)
│   │   │   └── app_theme.dart                   // 柑橘農產綠 (0xFF2E7D32) + 科技 HUD 雙色調主題
│   │   ├── mode/
│   │   │   └── app_mode_manager.dart            // 雙模式狀態機 (ChangeNotifier, 5-Tap 邏輯)
│   │   └── widgets/
│   │       └── web_frame_wrapper.dart           // 響應式手機模擬器 (412x860, 縮放/滿版切換)
│   └── presentation/
│       ├── farmer/
│       │   ├── screens/
│       │   │   └── farmer_home_screen.dart       // 果農極簡介面 (離線狀態條、快速病害輪播、對話模擬)
│       │   └── widgets/
│       │       └── farmer_app_bar.dart           // 暗藏 5-Tap 解鎖觸發器的極簡 AppBar
│       └── benchmark/
│           └── widgets/
│               └── telemetry_hud_panel.dart      // 專家模式 HUD 遙測數據卡片群 (TTFT, TPS, Precision)
└── test/
    ├── app_mode_test.dart                       // 雙模式與連點狀態切換單元測試 (6 個測試案例全過)
    └── widget_test.dart                         // UI 元件裝載驗證 (1 個測試案例全過)
`

---

### 3. 核心設計機制詳解 (Detailed Design Mechanisms)

#### 3.1 方案 A + 方案 B 雙模防護機制
- **方案 A（編譯期物理隔離 - Compile-Time Tree Shaking）**：
  在生產環境打包給一般果農時，透過編譯參數指令：
  `ash
  flutter build apk --release --dart-define=ENABLE_BENCHMARK_MODULE=false --dart-define=IS_FARMER_PRODUCTION=true
  `
  編譯器之死代碼消除（DCE）將確保任何 Benchmark、考卷測試、HUD 遙測代碼完全不會被打包至最終安裝檔中，包體極致精簡且零安全洩漏風險。

- **方案 B（動態體驗兼顧 - Runtime Secret 5-Tap Trigger）**：
  在通用評估版中，預設維持極簡的「果農純淨模式」。當研發者在頂部 AppBar 標題區於 650ms 內連續輕觸 5 次，即觸發浮動 SnackBar 提示並切換至「研發專家模式」，展開頂部即時 Telemetry HUD 遙測數據面板；在專家模式下可隨時點擊「返回果農模式」或「關閉 HUD」復原純淨介面。

#### 3.2 Chrome 模擬手機外框 (Web Frame Simulator)
- 透過 kIsWeb || screenWidth > 600 條件判斷，在電腦瀏覽器運行時自動包覆居中之擬真手機外框（412 × 860 dp，對齊 Galaxy A33/A54 實機比例）。
- 附帶頂部快捷功能：
  - 一鍵切換 100% 原始尺寸 / 92% 螢幕適配比例
  - 一鍵切換滿版無框展示模式
- 實體 Android 手機執行時完全透傳，零性能損耗。

---

### 4. 驗證與測試數據 (Verification Records)

#### 4.1 自動化單元測試
執行指令：
`ash
flutter test
`
結果：
`
00:01 +7: All tests passed!
- AppModeManager 雙模式切換與 5-Tap 邏輯測試 預設應為果農純淨模式 (Farmer Mode) ... PASS
- AppModeManager 雙模式切換與 5-Tap 邏輯測試 點擊少於 5 次時不應切換至研發專家模式 ... PASS
- AppModeManager 雙模式切換與 5-Tap 邏輯測試 連續點擊第 5 次時應成功解鎖並切換至專家模式 ... PASS
- AppModeManager 雙模式切換與 5-Tap 邏輯測試 再次連續點擊 5 次應切回果農純淨模式 ... PASS
- AppModeManager 雙模式切換與 5-Tap 邏輯測試 呼叫 switchToFarmerMode() 應立即返回果農模式 ... PASS
- AppModeManager 雙模式切換與 5-Tap 邏輯測試 若點擊間隔超過 650ms，計數器應重設為 1 ... PASS
- 柑橘病蟲害智能小幫手 UI 載入與迎賓字樣測試 ... PASS
`

#### 4.2 雙平台編譯驗證
- **Web (Chrome)**: lutter build web 耗時 34.4s，輸出 uild/web 成功。
- **Android**: lutter build apk --debug 耗時 58.5s，輸出 pp-debug.apk 成功。

---

### 5. 人工測試評估指引 (Manual Evaluation Guide)

使用者可透過以下指令在不同環境進行人工檢驗：

#### 步驟 1：在電腦 Chrome 瀏覽器運行（手機視窗比例體驗）
`ash
cd C:\Users\user\Documents\GitHub\citrus_rag_mobile
flutter run -d chrome
`
* **驗證重點**：
  1. 檢視中央是否呈現 Galaxy A33 擬真手機外框與鏡頭挖孔。
  2. 嘗試點選「常見病徵快速診斷」按鈕（例如潰瘍病、紅蜘蛛），確認問答對話泡泡正常產生。
  3. 連續快速點擊頂部「柑橘病蟲害智能小幫手」標題 5 次，確認觸發 SnackBar 並展開「BENCHMARK TELEMETRY HUD」遙測面板。
  4. 點擊右上角「果農模式」或「關閉 HUD」，確認平滑返回果農純淨模式。

#### 步驟 2：在實體手機（Samsung Galaxy A33）直接運行
`ash
flutter run -d RFCW11MRGTP
`
* **驗證重點**：確認實機以滿版全螢幕啟動，無任何黑邊或外框；手機端連點 5 次同樣能無延遲切換雙模式。

---

### 6. Phase 2 準備就緒清單 (Transition to Phase 2)

當您完成本階段的人工評估並確認滿意後，我們即可進入 **Phase 2 — 本地向量檢索與階層切片模組**：
- [ ] 導入 33 筆原子切片資產 (citrus_hierarchical_kb.json)
- [ ] 移植純端側 TF-IDF / 輕量向量餘弦相似度檢索演算法
- [ ] 移植端側安全護欄（Edge Guardrail, 0-Hit 攔截）
- [ ] 撰寫檢索精度測試（驗證 Context Precision 達到 97.22%）
