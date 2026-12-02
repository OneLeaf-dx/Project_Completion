# OneLeaf App 模組拆分與正式簽章

> **報告日期**：2026-10-18
> **涵蓋範圍**：App 0.10.0 的程式結構（`lib/`）、技術債清理、Android 正式簽章與發布檢查
> **資料來源**：APP 庫 commit `6aad14b`（tag `app-v0.10.0`）；`README.md`「架構」「目錄結構」「建置與執行」
> **撰寫人**：Claude Code

## 1. 摘要

- main.dart 由 1,626 行拆成 10 個檔案
- 功能不變：prompt 與偵測結果逐項相同
- 移除 5 個未用依賴與 24 MB 未打包資產
- 改用正式簽章金鑰，舊版需解除安裝一次
- 發布腳本會檢查簽章、套件與架構

## 2. 拆分前後的程式結構

### 2.1 拆分原因

App 0.2 到 0.9 的功能大多直接加在 `lib/main.dart`：首頁、照片解碼、YOLO 前處理、TFLite 引擎、結果頁、問答流程與繪框都在同一個檔案，0.9.5 時已有 1,626 行。

設定頁、歷史紀錄等較晚加入的頁面放在 `lib/views/`，但它們反過來 import `main.dart` 取用偵測引擎與類別名稱，形成循環依賴。

接下來的兩項功能——從歷史紀錄續問、平板雙欄——都要重用結果頁的照片、偵測框與問答區塊，所以先拆分，而且拆分這一版不改任何功能。

### 2.2 拆分後的檔案

#### 表 2-1：原 `main.dart` 的內容與新位置（行數含 import）

| 內容 | 新位置 | 行數 |
| --- | --- | ---: |
| App 進入點、啟動後預熱 | `lib/main.dart` | 49 |
| `CitrusGuardApp`（主題） | `lib/app.dart` | 29 |
| 類別名稱 `labelTranslations`、偵測框 `RecognitionResult` | `lib/detection/labels.dart` | 29 |
| 照片解碼 `decodePhoto` | `lib/detection/photo.dart` | 48 |
| letterbox 前處理 | `lib/detection/preprocess.dart` | 94 |
| TFLite 引擎 `DetectionEngine`、XNNPACK delegate | `lib/detection/engine.dart` | 245 |
| 開發者模式測試數據與 `result.json` | `lib/result_metrics.dart` | 135 |
| 首頁 `HomePage` | `lib/views/home_page.dart` | 118 |
| 結果頁 `InferenceResultPage` | `lib/views/result_page.dart` | 825 |
| 偵測框繪製 | `lib/views/box_painter.dart` | 67 |

結果頁仍是最大的檔案，偵測、自動建議、追問、歷史寫入都在同一個 State 裡；這一版只做搬移，沒有再拆。

搬移以外只改了兩處：
- 繪框類別由 `BoxPainter` 改名為 `DetectionBoxPainter`。原本和 Flutter 內建的 `BoxPainter` 同名，只是因為兩者在同一個檔案裡才沒有衝突。
- `views/` 改為直接引用 `detection/`，不再 import `main.dart`，循環依賴因此消失。

### 2.3 共用元件

#### 表 2-2：合併的重複程式

| 共用元件 | 位置 | 原本重複處 |
| --- | --- | --- |
| 照片加偵測框 `PhotoWithBoxes` | `lib/views/widgets/photo_with_boxes.dart` | 結果頁、歷史詳細頁 |
| 複製到剪貼簿並提示 `copyWithSnackBar` | `lib/views/widgets/common.dart` | 結果頁、歷史詳細頁、設定頁 |
| 刪除確認 `confirmDelete` | 同上 | 歷史列表、歷史詳細頁 |
| 用藥提醒文字 `pesticideNotice` | 同上 | 結果頁兩處、歷史詳細頁 |
| 時間格式 `pad2`、`compactTimestamp` | `lib/format.dart` | 匯出、歷史紀錄 id、測試數據開頭、歷史列表 |

## 3. 技術債清理

### 表 3-1：移除的項目

| 類別 | 項目 | 說明 |
| --- | --- | --- |
| 依賴 | `llama_cpp_dart`、`provider`、`google_fonts`、`animated_text_kit`、`cupertino_icons` | 全專案沒有引用；`image` 在歷史紀錄有用到，保留 |
| 資產 | `bge-small-zh-v1.5.onnx`（24 MB）、`leaf_scan.db` | 0.8 起就不打包，也沒有讀取程式 |
| 程式 | `lib/yolo_box_painter.dart`、3 個 0 byte 的預留頁面檔 | 沒有被引用 |
| 方法 | `HistoryStore.photoFile`／`thumbFile`、`LlmEngine.label` | 沒有呼叫端 |

刻意保留的項目：
- **fllama 引擎**：開發者模式仍拿它和 llama.cpp 對照。它使用的 Kotlin Gradle Plugin 在未來的 Flutter 版本會無法建置，已記在 README 已知問題。
- **續問帶入上一輪的程式路徑**（`withHistory`）：下一版要拿來比較兩種追問記憶。

## 4. 正式簽章

### 4.1 金鑰與設定

| 項目 | 內容 |
| --- | --- |
| 金鑰格式 | PKCS12、RSA 4096、alias `oneleaf` |
| 憑證主體 | CN=OneLeaf, O=OneLeaf-dx, C=TW |
| 有效期間 | 2026-10-18 至 2054-03-05 |
| 憑證 SHA-256 | `01d9663584c10656e0208f041dc816f2b43fa20b302e67bea91d7c40e8db4c64`（公開，記在 APP 庫 `tools/release/release_cert.sha256`） |
| 金鑰檔與密碼 | 放在 repo 外；`android/key.properties` 指向金鑰檔，兩者都不進版控，由專題負責人備份 |

Gradle 的行為：
- 有 `android/key.properties` 時，release 版以正式金鑰簽章。
- 沒有這個檔案時，退回 debug 金鑰並警告。這樣沒有金鑰的組員仍能自己建置測試，但建出來的 APK 不能發布。

### 4.2 發布檢查

`tools/release/build_apks.py` 一次建出兩個 APK（不含模型、內含預設模型），建完會檢查：

1. 模型檔：不含模型版沒有任何 GGUF；內含模型版只有預設模型、未壓縮，而且 SHA-256 相符。
2. 簽章：用 `apksigner` 確認兩個 APK 的憑證 SHA-256 等於 `release_cert.sha256`。
3. 套件與版本：用 `aapt2` 確認套件名稱是 `tw.oneleaf.app`，版本號與 `pubspec.yaml` 一致。
4. 原生函式庫：只有 arm64-v8a。

沒有金鑰時要加 `--allow-debug-signing`，此時會略過第 2 項，輸出的檔名加上 `-debugsigned`。

### 4.3 對使用者的影響

Android 只允許同一把金鑰簽的 APK 互相覆蓋。0.9.x 以前用的是 debug 金鑰，所以從 0.9.x 換到 0.10.0 必須先解除安裝。

解除安裝時，手機上的歷史紀錄與匯入的模型會一起刪除：不含模型版要重新匯入一次，內含模型版會自動再複製。之後的版本都可以直接覆蓋安裝。

在天璣 8300 平板上確認過以下兩點：
- 0.10.0 覆蓋 0.9.5 時，被拒絕並顯示簽章不符。
- 同為 0.10.0、但以 debug 金鑰建置的 APK 覆蓋正式版時，同樣被拒絕。

## 5. 功能不變的確認

拆分與清理不應改變任何行為，以下列方式確認：

1. 122 項單元測試全部通過，與拆分前相同。
2. 以 `tools/sft/dump_prompts_test.dart` 用 App 的程式產生 162 題的問句、檢索結果與 prompt，拆分前後兩份輸出逐字相同。
3. 平板上以 11 張固定測試圖執行 0.10.0，並與 0.9.4 的匯出比對：
   - 偵測框的類別、數量與信心度完全相同。
   - 送給模型的 prompt 11/11 相同。
   - 有 3 則回答的字句略有不同，原因是生成時溫度 0.3 的隨機取樣，內容一致。

數字細節依章節分工不在本文重寫；0.9.4 基準的偵測結果見〈系統測試與評估〉的〈OneLeaf App 內含 Qwen2.5-0.5B SFT v6.1 Q8_0 之 APK 安裝與首次啟動複製實機測試報告〉。

## 6. 結論與限制

1. `main.dart` 拆分完成，循環依賴消失，共用元件可以直接用在續問與平板雙欄。
2. 發布用的 APK 改用正式金鑰簽章，並由腳本自動檢查。

限制：

- 結果頁仍有 825 行，狀態仍有一部分用全域 ValueNotifier 管理，沒有完全照需求分析的「表現／狀態／服務／原生」四層拆開。
- 金鑰只有一把，遺失就無法再發布可以覆蓋安裝的更新；備份由專題負責人保管，本文不記錄位置與密碼。

本報告未涵蓋：

- **實測數據**：依章節職責界線見〈系統測試與評估〉
- **iOS 的簽章與建置**：本專題的 iOS 版尚未開始
