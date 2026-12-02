# 一葉知病 OneLeaf — 行動端 App

柑橘病蟲害辨識專題「**一葉知病**」（115 資工四A）的 Android App。拍下柑橘葉片，在手機上離線辨識病蟲害，再由本地的小語言模型依農業機關的資料整理防治建議，全程不需要網路。

> 目前版本為 **App 1.0.0**（交付版，`pubspec.yaml` 的 `version: 1.0.0+28`）。防治建議由小型語言模型產生，仍可能出錯；實際用藥請以防檢署農藥資訊服務網的最新登記與藥劑標示為準。

| 相關儲存庫 | 內容 |
| --- | --- |
| [`OneLeaf-dx/report`](https://github.com/OneLeaf-dx/report) | 研究報告：需求分析、UML、RAG 架構設計、實機測試數據 |
| [`OneLeaf-dx/detection`](https://github.com/OneLeaf-dx/detection) | YOLO 訓練、評估與 TFLite 匯出 |
| [`OneLeaf-dx/citrus-rag-mobile`](https://github.com/OneLeaf-dx/citrus-rag-mobile) | 端側 RAG 模組（檢索、護欄、模型下載、微調 SLM） |
| [`OneLeaf-dx/citrus-ragas-eval`](https://github.com/OneLeaf-dx/citrus-ragas-eval) | RAG 回答品質的 RAGAs 評估；App 的知識庫取自這裡 |

## 下載與安裝

1. 到 [Releases](https://github.com/OneLeaf-dx/APP/releases) 下載最新版，兩個安裝檔選一個：

   | 檔案 | 大小 | 適合 |
   | --- | ---: | --- |
   | `OneLeaf-<版本>-with-model.apk` | 約 600 MB | 一般使用：已內含 AI 語言模型，裝好打開等幾秒就能用 |
   | `OneLeaf-<版本>.apk` | 約 69 MB | 手機空間有限，或要自己匯入其他模型 |

2. 在手機上開啟下載的 APK 安裝（第一次要允許「安裝不明來源的應用程式」）。
3. 用不含模型的版本時，把 `citrus-slm-v6.1-q8_0.gguf`（531 MB，下載位置見 release 說明）放到手機的 Download，再到「設定 → 語言模型」匯入；沒有匯入時只提供影像辨識。
4. 若需要下載額外的語言模型，可到[Google 雲端硬碟](https://drive.google.com/drive/folders/1_RTz9dzCYQNOMb0X3Gr2iLPXJUqiZkCL?usp=sharing) 下載

**升級**：0.10.0 以後的版本直接安裝就會覆蓋，歷史紀錄與模型都會保留，兩個安裝檔也可以互相覆蓋。從 0.9.x 以前的版本升級時，因為 0.10.0 起改用正式簽章，要先解除安裝舊版（歷史紀錄與匯入的模型會一起刪除）。

**手機需求**：Android 8.0 以上、arm64；剩餘空間內含模型版要約 2 GB（APK 與複製出來的模型共占約 1.1 GB），不含模型版約 1.2 GB（含 Download 裡的模型檔，匯入後可刪除）。產生建議時 App 約占 1 GB 記憶體（天璣 8300 平板實測）；RAM 3.5 GB 的 Snapdragon 662 手機也能產生建議，每則約 20～33 秒（1.0.0 實測）。

## 使用方式

1. **辨識**：首頁按「拍攝葉片照片」或「從相簿選擇圖片」，照片上會畫出偵測框、病蟲害名稱與信心度，下方是信心度最高的結果。
2. **分析與建議**：辨識後自動整理病徵與防治方法；可以點快捷卡片（怎麼確認是這個病、防治方法與用藥時機、用藥要注意什麼、平時怎麼預防）或自己打字追問。每則回答下方可以展開資料來源。
3. **歷史紀錄**：每次辨識都會自動存下。首頁「歷史紀錄」依日期列出、可依病害篩選；點開可以看當時的結果，或按「繼續追問」接著問，新的問答寫回同一筆紀錄。
4. **設定**：外觀（跟隨系統、淺色、深色），以及語言模型的狀態與匯入。
5. **平板**：寬度 840 dp 以上時，結果頁左邊是照片、右邊是問答；歷史紀錄左邊是列表、右邊是點選的那一筆。

辨識的類別（偵測模型 v13）：

| 病害 | 蟲害 |
| --- | --- |
| 油斑病、潰瘍病、煤煙病、黑點病 | 介殼蟲、潛葉蛾、薊馬（含薊馬葉害）、蚜蟲 |

沒有任何偵測框超過門檻時顯示「無明顯病徵」，並給一般栽培建議。

## 功能

- **拍照或從相簿選圖**，進入辨識流程（開啟 App 到看到結果共 3 步）
- **YOLO 端側偵測**：在影像上畫出偵測框、病蟲害中文名稱與信心度
- **巡檢歷史紀錄**（0.9 起）：每次辨識自動存下照片、偵測結果與問答（回答寫完才存，寫到一半離開的那一輪不存），首頁「歷史紀錄」依日期列出，可依病害篩選、點開看當時的結果與資料來源、長按或在詳細頁刪除；0.11 起可以在詳細頁「繼續追問」，沿用當時的照片與偵測結果接著問，新的問答寫回同一筆紀錄；只存在這支手機的 App 專屬目錄，解除安裝時一起刪除
- **AI 防治建議（RAG）**：辨識完成後，從 34 筆柑橘知識切片挑出該病害的病徵與防治各一筆，連同問題送給本地語言模型（預設為柑橘微調的 `citrus-slm` v6.1 Q8_0）產生建議，在「分析與建議」區塊以 Markdown 串流顯示；右上角可複製整段對話
- **資料來源**：每則回答下方列出所用切片的出處（預設收合，點一下複製網址；農藥登記排在最後），複製整段對話時也會附上；建議區塊開頭提醒實際用藥以農藥資訊服務網的最新登記為準。出處只顯示在畫面上，不送給模型
- **快捷卡片**：有病徵時為「怎麼確認是這個病」「防治方法與用藥時機」「用藥要注意什麼」「平時怎麼預防」，沒有病徵時為「日常栽培管理」「平時怎麼預防」。切片依卡片主題挑選，**不帶先前的問答**（App 0.5 實測模型會照抄前幾輪）；卡片上顯示主題，送給模型的是完整問句，例如「防治潰瘍病（細菌性病害）用藥時要注意什麼？」
- **自己打字追問**：先過領域護欄，提到其他作物或與柑橘無關時直接拒答、不呼叫 LLM；沒有病徵又在知識庫查不到時也拒答，避免 AI 猜測。問答會保留在畫面上，但每個問題都單獨送給模型、不帶先前的問答，問句會標明病名與病害類別（0.8.4 帶上一輪時，8 次追問有 6 次照抄上一輪的回答，首字也要 24～38 秒；0.7 帶全部紀錄時最慢要重算 37.7 秒）
- **回答長度上限**：預設每次最多 400 token（llama.cpp 在天璣 8300 約 14～16 秒，首字時間不受影響），碰到上限時截到最後一個完整句子並標示；截斷處若是沒寫完的小標題也一併拿掉
- **內含語言模型的 APK**（0.9.4 起）：`OneLeaf-<版本>-with-model.apk` 把預設的 `citrus-slm-v6.1-q8_0.gguf` 放在 APK 裡，第一次啟動時自動複製到 App 的文件目錄（從第一幀算起，天璣 8300 平板實測約 0.6 秒；從點開 App 算起，Snapdragon 662 手機約 16～21 秒；結果頁與設定頁顯示進度，複製到一半被關掉時下次啟動會重新複製），並以 SHA-256 確認內容，不用另外下載與匯入。APK 約 600 MB，安裝後連同複製出來的模型共占約 1.1 GB
- **語言模型匯入**：`OneLeaf-<版本>.apk` 不含模型檔（400～530 MB）。第一次使用前把 `citrus-slm-v6.1-q8_0.gguf` 放到手機的 Download，在「設定 → 語言模型」選取匯入；App 複製到自己的文件目錄，並以 SHA-256 確認是已知的模型檔，之後即可刪除 Download 裡的原檔。沒有匯入時只提供影像辨識結果
- **外觀**：App 圖示與主題色取自同一張圖（深綠 `#104030`＋柑橘黃 `#F4CF4D`，0.12 起），設定頁可選跟隨系統、淺色或深色；照片高度不超過畫面的六成
- **平板雙欄**（0.12 起）：寬度 840 dp 以上時，結果頁左欄是照片、辨識結果與測試數據，右欄是問答（輸入框固定在右欄底部）；歷史紀錄左欄是列表、右欄是點選的那一筆，可以在右欄繼續追問或刪除。天璣 8300 平板直放約 866 dp、橫放約 1385 dp，兩個方向都是雙欄；手機與窄視窗維持單欄（內容限寬 720 dp 置中）

<details>
<summary>開發者模式（測試用）</summary>

首頁右上角齒輪進入設定；在「版本」連點 7 下開啟開發者模式（再次關閉在「開發者選項」的開關）。開啟後：
- 結果頁多一張「測試數據」卡片：照片檔名與尺寸、各階段耗時、全部偵測框（類別、分數、像素座標），以及 LLM 的引擎與模型、每一輪的 prompt 長度（llama.cpp 另列沿用快取的 token 數）、首字延遲、解碼速度與停止原因；複製時另附完整對話與最後一輪實際送出的 prompt
- **匯出本次結果**：寫到 `Download/OneLeaf/<時間>_<原檔名>/`，內含 `result.json`（給程式讀）、`report.txt`（與複製的內容相同）與原圖（可在參數頁關閉）；寫不進公用 Download 時（Android 10 以前需要儲存權限）改存 App 專屬資料夾
- **參數調整**（首頁右上角的參數圖示，或設定 → 開發者選項）：偵測模型（fp32@640／fp32@320／w8a32@640）、信心門檻、LLM 引擎（自動／fllama／llama.cpp）與模型（citrus v6.1 Q8／citrus v6／citrus v6.1 Qwen3／citrus v5／Qwen 官方）、溫度、重複懲罰、懲罰範圍與回答上限、RAG 開關與每題切片數；參數與預設不同時，測試數據第一行顯示「⚠️ 參數已調整」，匯出檔也會記錄。換引擎或模型的載入結束前，引擎與模型選項不能再點；fllama 不支援 Qwen3，兩者不能同時選
- 測試數據逐輪顯示 RAG 命中的切片（id 與分數）與檢索耗時；護欄擋下的問題顯示攔截原因
- **追問記憶**（參數調整，0.11 起）：自己打字追問時「不帶」（預設）或「帶最近一輪」問答給模型；卡片一律不帶。實測帶最近一輪會照抄上一輪、可能誤導用藥的回答變多，所以預設不帶
- **測試問題**（結果頁輸入框旁，0.11 起）：選單列出 `assets/dev/followup_probe.json` 的指代題、獨立題與別種題，選了直接送出；用 adb 自動化實測時不必輸入中文
- 設定頁顯示手機型號、SoC、RAM，以及偵測與 LLM 引擎的狀態與載入耗時；使用 llama.cpp 引擎時另列它用到的 CPU 指令集
- 測試數據與手機資訊都能一鍵複製，開頭附 App 版本、時間與手機型號，實機測試時直接貼回來對照，不需要接 USB 看 logcat

測試版與交付版是同一個 APK，開發者功能只是藏起來。**關閉開發者模式時參數一律恢復預設**（調過的值會保留，重新開啟時恢復），避免測試用的門檻在一般使用下悄悄生效。設定存在應用程式支援目錄的 `settings.json`，App 啟動、第一個畫面出來前讀取，深色模式不會閃一下淺色。

</details>

## 建置與執行

需求：Flutter SDK（Dart `^3.12.2`）、Android SDK 與 NDK（CMake 3.22.1 由 Gradle 自動安裝）；Android 最低版本為 API 26（Android 8.0，`llama_flutter_android` 的要求），只支援 arm64 手機。

```bash
flutter pub get
```

```bash
flutter run
```

```bash
flutter build apk --release
```

- 建置時會編譯 `llama_flutter_android` 內附的 llama.cpp（第一次約 6 分鐘）與 App 自己的 JNI；後者的標頭檔取自 pub cache 裡同一個套件，所以要先 `flutter pub get`。
- APK 約 69 MB（只打包 arm64-v8a）。安裝後到「設定 → 語言模型」匯入模型檔才能產生建議，影像辨識不受影響。
- 要內含語言模型時加上 `-P bundledModel=<GGUF 路徑>`（`android/app/build.gradle.kts` 把它放進 `assets/models`、不壓縮）。內含的必須是 App 的預設模型，檔名、大小與 SHA-256 要和 `lib/llm_models.dart` 的清單一致，App 才會在第一次啟動時複製出來用。

發布用的兩個 APK（0.9.4 起每版都附）用腳本一起建置，約 10 分鐘：

```bash
python tools/release/build_apks.py --out <輸出資料夾>
```

| 檔案 | 大小 | 內容 |
| --- | --- | --- |
| `OneLeaf-<版本>.apk` | 約 69 MB | 不含語言模型，安裝後自己匯入（要切換其他模型，或手機空間有限時用） |
| `OneLeaf-<版本>-with-model.apk` | 約 600 MB | 內含預設的 `citrus-slm` v6.1 Q8_0，安裝後直接可用 |

腳本從 `lib/app_settings.dart` 與 `lib/llm_models.dart` 讀出預設模型，在 `tools/sft/runs` 底下找同名的檔案（或以 `--model` 指定）並核對 SHA-256；建置後檢查第一個 APK 沒有任何 GGUF、第二個 APK 的 `assets/models` 只有預設模型、沒有被壓縮而且 SHA-256 相符，接著以 `aapt2` 確認兩個 APK 的套件名稱與版本號、原生函式庫只有 arm64-v8a，以 `apksigner` 確認是正式金鑰簽章，最後印出兩個 APK 的 SHA-256。兩個 APK 的套件名稱、版本號與簽章相同，可以互相覆蓋安裝，已匯入或複製過的模型會保留。

**正式簽章（0.10.0 起）**：發布用的 APK 以正式金鑰簽章，憑證 SHA-256 記在 [`tools/release/release_cert.sha256`](tools/release/release_cert.sha256)（`01d96635…8db4c64`，CN=OneLeaf, O=OneLeaf-dx, C=TW，有效至 2054 年）。金鑰檔與密碼不進版控：

- `android/key.properties` 寫 `storeFile`（金鑰檔的絕對路徑，放在 repo 外）、`storePassword`、`keyAlias`（`oneleaf`）、`keyPassword`；`android/.gitignore` 與根目錄的 `.gitignore` 都排除 `key.properties`、`*.jks`、`*.keystore`
- 沒有 `key.properties` 時 release 版退回 debug 金鑰（建置時會警告），可以自己測試，但和發布的 APK 簽章不同，要先解除安裝才能互相安裝；`build_apks.py` 要加 `--allow-debug-signing`，輸出檔名會加 `-debugsigned`
- 金鑰遺失就無法再發布可以覆蓋安裝的更新（大家都得解除安裝重裝），金鑰檔與密碼由專題負責人另外備份兩份
- 0.9.5 以前的 APK 是 debug 金鑰簽的：從 0.9.x 換到 0.10.0 以後的版本要先解除安裝，歷史紀錄與匯入的模型會一起刪除

## 架構

```mermaid
flowchart LR
    A[HomePage<br/>拍照 / 相簿] -->|image_picker| B[InferenceResultPage]
    B --> P[decodePhoto（引擎原生解碼）<br/>EXIF 轉正、長邊縮到 1280<br/>同一張圖兼作畫面顯示]
    P --> C[前處理（背景 isolate）<br/>letterbox 640×640<br/>RGB/255、NCHW]
    C --> D[DetectionEngine<br/>tflite_flutter 背景 isolate<br/>v13 三種匯出檔可切換、4 threads]
    D --> E[後處理<br/>conf > 門檻（預設 0.25）、扣補邊換回原圖座標]
    E --> F[BoxPainter<br/>畫框與標籤]
    E -->|最高信心度類別| R[KnowledgeBase<br/>依類別與主題挑 2 筆切片<br/>SFT v5 格式組 prompt]
    R --> G[LlmEngine<br/>fllama 或 llama.cpp、citrus-slm GGUF<br/>context 常駐、多輪 prompt 共用前綴快取]
    G -->|Token 串流| H[MarkdownBody<br/>防治建議與追問串]
    H -->|快捷卡片／追問（先過護欄）| R
```

<details>
<summary>各檔案的職責</summary>

頁面與推論邏輯（0.10.0 起從 `lib/main.dart` 拆出，`main.dart` 只剩進入點與啟動預熱）：

| 類別 | 檔案 | 職責 |
| --- | --- | --- |
| `CitrusGuardApp` | [`lib/app.dart`](lib/app.dart) | Material 3 淺色／深色主題 |
| `HomePage` | [`lib/views/home_page.dart`](lib/views/home_page.dart) | 首頁，呼叫相機／相簿，右上角進入設定 |
| `decodePhoto` | [`lib/detection/photo.dart`](lib/detection/photo.dart) | 以 Flutter 引擎原生解碼照片（依 EXIF 轉正，長邊超過 1280 時直接解到 1280） |
| `letterboxToNchw` | [`lib/detection/preprocess.dart`](lib/detection/preprocess.dart) | YOLO 前處理（頂層函式，由 `letterboxInBackground` 丟到背景 isolate 執行） |
| `DetectionEngine` | [`lib/detection/engine.dart`](lib/detection/engine.dart) | TFLite 模型與標籤；App 啟動後建立並暖機，推論在背景 isolate 執行。`forModel` 切換模型時先等手上的推論跑完、釋放舊的，再載入新的；後處理 `postProcess` 是純函式 |
| `InferenceResultPage` | [`lib/views/result_page.dart`](lib/views/result_page.dart) | 串接解碼、前處理、偵測與建議，顯示照片、偵測框與串流回答；開發者模式下顯示 `ResultMetrics`（[`lib/result_metrics.dart`](lib/result_metrics.dart)），並可匯出本次結果 |
| `DetectionBoxPainter`、`PhotoWithBoxes` | [`lib/views/box_painter.dart`](lib/views/box_painter.dart)、[`lib/views/widgets/`](lib/views/widgets/) | 在影像上繪製偵測框；照片加偵測框的區塊由結果頁與歷史紀錄共用 |
| `labelTranslations`、`RecognitionResult` | [`lib/detection/labels.dart`](lib/detection/labels.dart) | 類別代碼 → 中文名稱對照、偵測框 |

其他檔案：

| 檔案 | 內容 |
| --- | --- |
| [`lib/chat.dart`](lib/chat.dart) | 對話的純邏輯：`LlmParams`（生成參數）、`ChatPrompt`（system prompt、Qwen ChatML 多輪 prompt、context 預算）、`ChatTurn`、`LlmRunStats`、回答整理（`cleanAnswer`、`trimToLastSentence`） |
| [`lib/llm_engine.dart`](lib/llm_engine.dart) | 本地 LLM：`LlmEngine`（依引擎與模型建立常駐 context、預算 system prompt，切換時先釋放舊的；依先前的問答與 `LlmParams` 產生回答，回傳文字、`LlmRunStats` 與實際送出的 prompt）、兩個引擎 `FllamaBackend` 與 `LlamaCppBackend`、`fllamaSupportsCpu` |
| [`lib/llm_models.dart`](lib/llm_models.dart) | 語言模型檔清單 `LlmModel`（檔名、SHA-256、大小）、引擎選項 `LlmRuntime`、`ModelImporter`（以系統檔案選擇器匯入）、`BundledModel`（內含模型的 APK 第一次啟動時複製模型） |
| [`lib/rag.dart`](lib/rag.dart) | RAG：`KnowledgeBase`（切片、原本的 n-gram 檢索、依類別與主題挑切片 `retrieveForTopic`、追問檢索 `retrieveFollowUp`）、`EdgeGuardrail`、`RagPrompt`（SFT v5 格式）、`RagTrace`（每輪的檢索紀錄） |
| [`lib/app_settings.dart`](lib/app_settings.dart) | 外觀（品牌色 `brandGreen`／`citrusYellow`、`themeModeProvider`）、偵測模型清單 `DetectorModel`、開發者參數 `DevParams` 與實際生效的 `effectiveParamsProvider`、限寬 `ContentWidth` 與雙欄門檻 `twoPaneBreakpoint` |
| [`lib/dev_mode.dart`](lib/dev_mode.dart) | `SettingsStore`（依序寫入）與 `initialSettingsProvider`、`developerModeProvider`、`UnlockTapCounter`、`perfLog` 與 `perfRecords`、`DeviceInfo` |
| [`lib/history.dart`](lib/history.dart) | 巡檢歷史紀錄的儲存：`HistoryStore`（每筆一個資料夾：`record.json` 與匯出格式相同、`photo.jpg`、`thumb.jpg`、`summary.json`；先寫暫存檔再改名，壞掉的資料夾略過） |
| [`lib/views/history_page.dart`](lib/views/history_page.dart)、[`history_detail_page.dart`](lib/views/history_detail_page.dart) | 歷史紀錄列表（依日期分組、依病害篩選、刪除）與詳細頁（照片、偵測框、當時的問答） |
| [`lib/views/chat_turn_view.dart`](lib/views/chat_turn_view.dart) | 一輪問答的畫面，結果頁與歷史紀錄共用 |
| [`lib/export.dart`](lib/export.dart) | `ResultExporter`：匯出資料夾命名與寫檔，公用 Download 寫不進去時改存 App 專屬資料夾 |
| [`lib/views/settings_page.dart`](lib/views/settings_page.dart) | 設定頁：外觀、關於、語言模型（狀態與匯入）、開發者選項 |
| [`lib/views/dev_params_page.dart`](lib/views/dev_params_page.dart) | 參數調整頁：選偵測模型、LLM 引擎或模型時在背景預先載入；滑桿放開才寫入設定檔 |
| [`MainActivity.kt`](android/app/src/main/kotlin/tw/oneleaf/app/MainActivity.kt) | `oneleaf/device` MethodChannel：手機型號、SoC、RAM、App 版本、公用 Download 目錄；`oneleaf/models`：以系統檔案選擇器匯入模型、複製 APK 內含的模型，複製時一併計算 SHA-256 |
| [`oneleaf_llama.cpp`](android/app/src/main/cpp/oneleaf_llama.cpp)、[`LlamaBridge.kt`](android/app/src/main/kotlin/tw/oneleaf/app/LlamaBridge.kt) | llama.cpp 引擎的 JNI：以 dlopen 使用 `llama_flutter_android` 編出的 libllama.so，自己處理中文字的 UTF-8 拼接、斷詞與 KV cache 前綴重用（原因見「語言模型與執行引擎」）；`oneleaf/llm` MethodChannel 與 `oneleaf/llm/tokens` EventChannel。原生端以名稱找 `LlamaBridge` 與 `onPiece`，`android/app/proguard-rules.pro` 必須保留這個類別（`test/android_config_test.dart` 檢查套件、保留規則與 JNI 類別路徑一致） |
| [`tools/device_samples/`](tools/device_samples/) | 電腦端工具：挑測試圖並算出預期結果、比對 App 匯出的結果（見「裝置測試樣本與匯出比對」） |
| [`tools/release/build_apks.py`](tools/release/build_apks.py) | 建置每一版要發布的兩個 APK（不含模型、內含預設模型）並檢查內容（見「建置與執行」） |

0.10.0 移除了預留的空檔與舊版繪框 `lib/yolo_box_painter.dart`（都沒有被引用）。

</details>

## 目錄結構

```
APP/
├── lib/
│   ├── main.dart                # 進入點：啟動後預熱偵測、知識庫與語言模型
│   ├── app.dart                 # MaterialApp 與主題
│   ├── detection/               # 影像辨識：類別名稱、照片解碼、letterbox 前處理、TFLite 引擎（XNNPACK）
│   ├── result_metrics.dart      # 結果頁的測試數據與 result.json（歷史紀錄沿用）
│   ├── chat.dart                # 多輪對話的 prompt 組裝、生成參數與回答整理
│   ├── llm_engine.dart          # 本地 LLM 的兩個引擎（fllama、llama.cpp）
│   ├── llm_models.dart          # 語言模型檔清單、引擎選項、匯入、內含模型的複製
│   ├── rag.dart                 # 知識切片、檢索、領域護欄
│   ├── app_settings.dart        # 外觀與品牌色、偵測模型清單、開發者參數、限寬與雙欄門檻
│   ├── dev_mode.dart            # 開發者模式狀態、設定檔、效能紀錄、手機資訊
│   ├── export.dart              # 匯出本次結果
│   ├── history.dart             # 巡檢歷史紀錄的儲存
│   ├── format.dart              # 時間的寫法（匯出資料夾、歷史紀錄 id）
│   └── views/
│       ├── home_page.dart       # 首頁
│       ├── result_page.dart     # 結果頁：偵測、自動建議與追問
│       ├── settings_page.dart   # 設定頁
│       ├── dev_params_page.dart # 參數調整頁
│       ├── history_page.dart    # 歷史紀錄列表
│       ├── history_detail_page.dart # 歷史紀錄詳細頁
│       ├── chat_turn_view.dart  # 一輪問答（結果頁與歷史紀錄共用）
│       ├── box_painter.dart     # 偵測框
│       └── widgets/             # 共用元件：照片加偵測框、複製提示、刪除確認
├── assets/
│   ├── models/
│   │   ├── v13__fp32__i640__e2e1.tflite       # YOLO 偵測模型 v13，交付版（10.3 MB）
│   │   ├── v13__fp32__i320__e2e1.tflite       # 同上，輸入 320（10.0 MB）
│   │   ├── v13__w8a32__i640__e2e1.tflite      # 同上，權重 INT8（3.2 MB）
│   │   └── labels.txt                          # 9 類代碼，索引即 class id
│   ├── knowledge/citrus_hierarchical_kb.json  # 34 筆柑橘知識切片（v2，與 citrus-ragas-eval 逐位元相同）
│   ├── knowledge/sources.json   # 切片引用的 61 個來源（同上）
│   ├── icon/                    # App 圖示與首頁標誌（tools/brand/make_icons.py 由 source/New_icon01.jpeg 產生）
│   └── dev/followup_probe.json  # 開發者模式的測試問題
├── android/app/src/main/cpp/    # llama.cpp 引擎的 JNI
├── testing/                     # 給外部測試者的測試流程（README.md）與 11 張固定測試圖（images/）
├── tools/device_samples/        # 電腦端：測試圖預期結果、匯出比對與回答分析腳本
├── tools/brand/                 # 由原圖產生 App 圖示與首頁標誌（make_icons.py）
├── tools/release/               # 建置要發布的兩個 APK（不含模型、內含預設模型）
├── tools/sft/                   # citrus-slm 微調資料、Colab 訓練與評測、手機回答評分（README.md）
├── android/ ios/ web/ …         # Flutter 平台專案
└── pubspec.yaml
```

## 已知問題與限制

目前的版本仍有以下限制（較早版本已解決或只和舊版有關的問題收在最後）：

1. **回答仍可能出錯**：預設的 `citrus-slm` v6.1 Q8_0 是 0.5B 的小模型。0.8.9 兩位組員實測 52 則回答 45 則可直接用；1.0.0 回歸在天璣 8300 平板與 Snapdragon 662 手機各 73 則，平均正確率都是 75.3%（打字追問最弱；題組和 0.8.9 不同，兩次都有的題型 0.8.9 為 82.6%、1.0.0 為 80.3%）。煤煙病點「用藥要注意什麼」時會寫「煤煙病要用農藥」（煤煙病本身沒有登記藥劑），偶爾夾雜簡體字、錯字（例如「薋花期」）、句子錯亂，或編出切片沒有的藥名與數字。回答下方列出資料來源，建議區塊開頭也提醒以農藥登記為準。
2. **追問不記得上一輪**：自己打字追問時，每個問題單獨送給模型（只帶辨識結果與這一輪的切片），「剛剛說的那個藥」這類問題靠檢索撈到相同的切片才答得出來。0.11 實測帶上一輪的問答反而會照抄上一輪、可能誤導用藥的回答變多（[`tools/sft/runs/followup_memory_0110/`](tools/sft/runs/followup_memory_0110/)），所以維持不帶；開發者模式可以切換對照。
3. **問別種病蟲害多半答不出來**：例如辨識出潰瘍病後問「那蚜蟲要怎麼防治？」，檢索仍以偵測到的病害為主，0.11 實測 10 題只有 0～1 題答得出來；要問別種病蟲害時，請拍那種病蟲害的照片。
4. **護欄擋不到的問題**：「芒病症」這種不存在的病名會被當成潰瘍病的別名回答；「你是誰」「你是什麼模型」也會交給模型回答。有病徵時自己打的問題查不到切片會退回該病害的切片，所以只要有中文、沒有禁用關鍵字就會送出。
5. **自己打字追問的召回率偏低**：n-gram 檢索要字面相同才命中，例如「葉片曬傷」對不到知識庫的「日燒、防曬」。有病徵時會退回該病害的切片，沒有病徵時則會拒答。
6. **llama.cpp 引擎只用 ARMv8.0 指令**：`llama_flutter_android` 以 `-march=armv8-a+crc` 編譯，用不到新手機的 dotprod／i8mm。實測已比 fllama 快約 3 倍；還要更快時，可改以 llama.cpp 的 `GGML_CPU_ALL_VARIANTS` 自己編多個 CPU 版本、執行時挑選。
7. **fllama 已停止更新**（0.0.1），在 ARMv8.0 手機上也不能用，只留在開發者模式對照；llama.cpp 引擎的原生函式庫靠 `llama_flutter_android` 編譯，JNI 由 App 自己維護。兩者都還套用 Kotlin Gradle Plugin，未來的 Flutter 版本會無法建置。
8. **競賽規定不能用 Qwen 底模型**：預設的 `citrus-slm` 是 Qwen2.5-0.5B 微調。以同一份資料微調的 Gemma 4 E2B（開發者模式的候選）評測品質較好，見 [`tools/sft/runs/gemma/results.md`](tools/sft/runs/gemma/results.md)。1.0.0 在天璣 8300 平板用同一流程加測（[`tools/sft/runs/model_compare/results.md`](tools/sft/runs/model_compare/results.md)）：0.8.9 題組 26 則平均正確率 93.6%（v6.1 Q8_0 83.3%）、1.0 題組 73 則 91.8%（75.3%）、兩組合計 77 則 91.8%（76.6%）；但模型檔 3.42 GB，每則回答約 34～50 秒（v6.1 Q8_0 約 7～11 秒）。
9. **只有 Android 版**：本地語言模型與模型匯入都走 Android 的原生程式，iOS 尚未建置。

<details>
<summary>較早版本的已知問題</summary>

以下是較早版本記錄的問題（編號與當時的 release 說明、報告相同），多數已在後續版本解決：

1. **citrus v5 的自動回答偏長**：改成微調時的 prompt 格式後（0.8.1），反問從 15 輪中 6 輪降到 0、照抄 prompt 標題從 2 輪降到 0、追問照抄上一輪從 10 次中 3 次降到 8 次中 1 次；但自動提問問「這是怎麼造成的」時，切片只有病徵與防治，模型會自己編原因（例如「柑橘果蠟螨」「由細菌引起的真菌性病害」）。0.8.2 改問病徵與防治後，3 次自動回答只有 1 次還在發揮（蚜蟲的蜜露那段），但 3 次都寫到 300 token 上限，後半段的防治被截掉；0.8.3 把上限放寬到 400，0.8.4 實測 51 輪只有 1 輪碰到上限。
2. **護欄擋不到的問題**：「芒病症」這種不存在的病名會被當成潰瘍病的別名回答；「你是誰」「你是什麼模型」也會交給模型回答（回答「我是台灣柑橘病蟲害防治專家」，沒有透露底層模型）。有病徵時自己打的問題查不到切片會退回該病害的切片，所以只要有中文、沒有禁用關鍵字就會送出。
3. **llama.cpp 引擎只用 ARMv8.0 指令**：`llama_flutter_android` 以 `-march=armv8-a+crc` 編譯，用不到新手機的 dotprod／i8mm。實測已比 fllama 快約 3 倍；還要更快時，可改以 llama.cpp 的 `GGML_CPU_ALL_VARIANTS` 自己編多個 CPU 版本、執行時挑選。
4. **fllama 已停止更新**（0.0.1），在 ARMv8.0 手機上也不能用，0.8 起只留在開發者模式對照；llama.cpp 引擎的原生函式庫靠 `llama_flutter_android` 編譯，JNI 由 App 自己維護。兩者都還套用 Kotlin Gradle Plugin，未來的 Flutter 版本會無法建置。
5. **未使用的依賴與資產**（0.10.0 已處理）：移除沒有引用的 `llama_cpp_dart`、`provider`、`google_fonts`、`animated_text_kit`、`cupertino_icons`（`image` 在歷史紀錄有用到，保留）；`bge-small-zh-v1.5.onnx` 與 `leaf_scan.db` 從版控移除（0.8 起就不打包）。
6. **0.9.x 以前是 debug 金鑰**（0.10.0 已改用正式金鑰，見「建置與執行」）：從 0.9.x 換到 0.10.0 要先解除安裝重裝一次，歷史紀錄與匯入的模型會一起消失；之後的版本都可以直接覆蓋安裝。
7. **官方 Qwen2.5-0.5B 的回答不可靠**：天璣 8300 實測（App 0.4）時，潰瘍病（細菌性）被說成真菌感染，還推薦了多效唑（生長調節劑）與「高濃度氯化鈷」這類與防治無關或捏造的藥劑，也常混用簡體字。App 0.7 起回答依據知識切片（實測回答與知識庫用詞的重疊率中位數 77%、簡體字 0%；關閉 RAG 時為 1% 與 37%）；0.8 問句標明病害類別後會說潰瘍病是細菌性，但仍捏造病原（潰瘍病寫成 Candida、薊馬寫成葉螨），也會把同一條重複好幾次。官方模型只留在開發者模式對照。
8. **快捷卡片的回答會照抄前幾輪**（App 0.5 實測）：多輪對話把先前的回答也送給模型，0.5B 的小模型會直接照抄，「提供預防措施」與「有機處置建議」的回答幾乎相同。App 0.7 已改成點卡片時不帶對話紀錄。
9. **自己打字追問的召回率偏低**：原本的 n-gram 檢索要字面相同才命中，例如「葉片曬傷」對不到知識庫的「日燒、防曬」。有病徵時會退回該病害的切片，沒有病徵時則會拒答。
10. **藥名偶爾寫錯或編造**（0.8.4 實測）：回答提到藥劑 81 次，78 次是當輪切片裡的登記用藥；另有 1 次編出切片沒有的藥（潛葉蛾回答的「2.8% 包頓寧乳劑」）、2 次藥名寫壞（脑硫醌、赚馬水溶性粒劑）。51 輪中 12 輪夾雜少量簡體字（每則 3% 以內），4 則回答內有句子重複。
11. **停藥天數答不完整**（0.8.5 平板實測）：打字追問不再照抄上一輪（重複率最高 22%，0.8.4 是 8 次中 6 次超過一半），首字 2.3～5.2 秒。但潰瘍病的切片沒有寫登記藥劑的安全採收期，問「採收前多久要停藥？」時只能舉薊馬、蚜蟲的例子；薊馬問同一題時，模型有一次把意思講反（「採收前至少等待 6 天再進行噴藥」）。0.8.6 同步知識庫 v2.1：銅劑與礦物油在登記資料本來就沒有列天數，切片照實寫出；有天數的切片寫明「最後一次施藥後要等 N 天才能採收」。0.8.6 平板實測薊馬答對（6 天、7 天，提醒查看標示），但潰瘍病回答「採收前停藥6天」：通用的 `harvest_phi_safety` 舉了薊馬的 6 天，模型套到潰瘍病（0.8.4 實測其他病害送了這筆的 14 則回答有 10 則混進薊馬、蚜蟲的藥）；0.8.7 同步 v2.2，這筆不再舉例，待實測。
12. **citrus v6 仍會出錯**（0.8.8）：電腦上 88 題評測約 7 成回答完全正確（v5 不到 1 成）；兩位組員的手機實測人工判讀 52 則中 34 則可直接用。兩支手機都會重現的錯：潰瘍病點「用藥要注意什麼」時，開頭把鋅錳乃浦（大生）和銅劑並列成要注意的藥（4 次都出現，電腦評測也有）；潛葉蛾自動回答沒講病徵；薊馬葉害把「避免開花期使用」寫到賜諾特；蚜蟲的回答編出「幼苗期」、出現「塞爾維亞」；煤煙病把礦物油和煤煙病的關係寫錯；「開花期」偶爾寫成簡體「开」。另有一次推薦用藥後又寫「不要用農藥防治」。逐則判讀與比較見 [`tools/sft/score_exports.py`](tools/sft/score_exports.py) 的輸出。
13. **citrus v6.1 Q8_0 仍有的錯**（0.8.9 實測）：已知問題 12 列的錯在兩支手機上都沒再出現，人工判讀 52 則中 45 則可直接用。剩下的錯：煤煙病點「用藥要注意什麼」時寫「煤煙病要用農藥」（3 次都出現；煤煙病本身沒有登記藥劑），其中 1 次還編出藥名（埃克露、烯視），電腦評測也有同樣的錯；「平時怎麼預防」兩人都有錯（「過軌」、薊馬寫成「賜馬馬」）；另有簡體字「当」、黑點病一則句子錯亂、介殼蟲一則編出「10 天、7 天或 5 天」各 1 次。模型檔 531 MB（v6 398 MB），Galaxy A33 的自動提問總時間比 v6 少約 15%，Snapdragon 695 的追問總時間多約 23%（前三張解碼特別慢）。

</details>

## 後續可以做的事

1. 語言模型與知識庫依原定計畫在 0.8.10 之後暫停更新。之後要再改進時，優先處理煤煙病的用藥卡片（補訓練資料，或在 App 端擋下「煤煙病要用農藥」），並依競賽規定評估非 Qwen 的底模型。
2. 簡體字：在 App 端把常見簡體字轉成繁體（字表照 OpenCC，排除台、里等繁體也用的字）。
3. 藥名錯字與編造：含量與劑型都和切片一樣、只差一個字時改回切片的寫法；對不上任何切片的藥名在開發者模式標出。
4. 問別種病蟲害：問題提到別種病蟲害時，改從那種病蟲害的切片檢索。
5. Snapdragon 662 這類低階手機上解碼與推論合計約 0.7 秒：用開發者模式切到 `fp32@320` 實測，決定要不要改用。
6. 組員手機實測 1.0.0（Galaxy A33、Xiaomi 2201116SG，照 [`testing/README.md`](testing/README.md)）：OPPO CPH2641 已由開發者測過，其他手機的速度與第一次啟動的複製時間還沒有數字。

## 技術細節

以下是開發過程的設計與實測紀錄，交付使用不需要閱讀。

<details>
<summary>版本歷程（0.1.0～1.0.0）</summary>

目前版本為 **App 1.0.0**（`pubspec.yaml` 的 `version: 1.0.0+28`）。App 版本和偵測模型（v13）、資料集（v5.7）各自編號；為避免跟模型 v13 搞混，口頭與文件一律稱「App 0.8」。

| App 版本 | 對應 | 內容 |
| --- | --- | --- |
| 0.1.0 | `ffa457d` | 初始提交 |
| 0.2.0 | `7adbdfe` | 偵測模型換成 v13 `fp32@640` |
| 0.3.0 | tag `app-v0.3.0` | 縮短拍照到出結果的延遲：引擎原生解碼到 1280、偵測與 LLM 引擎常駐並在啟動時預熱、XNNPACK delegate、預先算好 system prompt；CPU 不支援時不載入 fllama |
| 0.4.0 | tag `app-v0.4.0` | 設定頁與開發者模式：結果頁顯示各階段耗時、全部偵測框與 LLM 速度，可一鍵複製；移除只顯示固定文字的 RAG 診斷頁；辨識失敗不再顯示成「無明顯病徵」；無病徵時的固定建議恢復顯示 |
| 0.5.0 | tag `app-v0.5.0` | 對話品質：多輪對話（追問時帶入辨識結果與先前問答）、重複懲罰 1.18 → 1.05、回答碰到長度上限時截到完整句子；AI 建議可一鍵複製；開發者模式逐輪顯示 prompt 長度與停止原因，並可複製完整對話與 prompt |
| 0.6.0 | tag `app-v0.6.0` | 開發者工具與外觀：一鍵匯出本次結果（`result.json`、`report.txt`、原圖）；參數調整（偵測模型 fp32@640／fp32@320／w8a32@640、信心門檻、LLM 溫度與重複懲罰等）；淺色／深色／跟隨系統；平板限制內容寬度；電腦端比對工具 `tools/device_samples/` |
| 0.7.0 | tag `app-v0.7.0` | RAG：移植 `citrus-rag-mobile` 的 33 筆知識切片、檢索與領域護欄，prompt 沿用該專案的格式（0.8.1 才改成微調時的格式）；依偵測類別與主題挑切片；快捷卡片改版（對齊知識庫主題、不帶對話紀錄、拿掉「有機處置」）；開發者模式可關閉 RAG 對照、調整切片數 |
| 0.8.0 | 測試版（未打 tag） | 語言模型：預設改用柑橘微調的 `citrus-slm` v5；GGUF 移出 APK，改從手機的 Download 匯入（APK 608 → 65 MB，只打包 arm64）；新增 llama.cpp 引擎（`llama_flutter_android` 編出的 libllama.so 加上 App 自己的 JNI），開發者模式可切換引擎與模型；0.7 實測問題的修正：問句標明病害類別（潰瘍病是細菌性）、沒有中文的問題由護欄擋下、追問只帶最近一輪且不重送已送過的切片；首頁拿掉左上角的標題。第一輪實機比較：llama.cpp 首字 4.4 秒、解碼 29 tok/s，fllama 13 秒、10 tok/s |
| 0.8.1 | 測試版（未打 tag） | prompt 改成 `citrus-slm` v5 微調時的格式、問句改成果農口吻的完整句子；「自動」改為一律用 llama.cpp。第二輪實測：反問從 15 輪中 6 輪降到 0、照抄 prompt 標題從 2 輪降到 0 |
| 0.8.2 | tag `app-v0.8.2` | 自動提問改問病徵與防治（第二輪問「怎麼造成的」時，模型會自己編原因）；修正換模型後第一輪被誤判為已停止、回答空白；沒有產生回答時顯示失敗訊息。0.8 系列第一個發布的版本，包含 0.8.0、0.8.1 的全部內容 |
| 0.8.3 | tag `app-v0.8.3` | 回答上限 300 → 400 token（0.8.2 實測自動回答 3 次都被截斷）；截斷時一併拿掉沒寫完的小標題 |
| 0.8.4 | tag `app-v0.8.4` | 知識庫 v2：同步 `citrus-ragas-eval` 依官方來源與農藥登記查核後的 34 筆切片（拿掉未登記的用藥、改正與官方說法相反的內容）；回答下方列出切片的資料來源，並提醒以農藥登記為準；模型把「鋅錳乃浦」寫成「銅錳乃浦」時依切片更正；追問用藥或用藥注意時改從偵測到的病害切片排序。2026-10-04 由兩位組員在中階手機實測（見 `testing/`），第一個正式版 |
| 0.8.5 | tag `app-v0.8.5` | 依 0.8.4 實測修正自己打的追問：不再帶上一輪的問答（8 次中 6 次照抄上一輪的回答，帶紀錄時首字也要 24～38 秒）；只有問題提到別種病蟲害時才照原本的檢索，修正潰瘍病問「採收前多久要停藥？」撈到薊馬切片。2026-10-04 平板實測後改為正式版 |
| 0.8.6 | tag `app-v0.8.6` | 同步知識庫 v2.1（上游 [PR #3](https://github.com/OneLeaf-dx/citrus-ragas-eval/pull/3)）：潰瘍病的銅劑與介殼蟲的礦物油註明登記資料沒有列安全採收期天數；有天數的切片寫明「最後一次施藥後要等 N 天才能採收」；用藥切片加上「使用前詳細查看農藥標示」。程式不變，檢索結果與 0.8.5 相同。2026-10-04 平板實測後改為正式版 |
| 0.8.7 | tag `app-v0.8.7` | 同步知識庫 v2.2（上游 [PR #4](https://github.com/OneLeaf-dx/citrus-ragas-eval/pull/4)）：通用的 `harvest_phi_safety` 不再舉薊馬、蚜蟲的天數例子（0.8.6 實測潰瘍病問停藥時，模型把薊馬的 6 天套到潰瘍病）。程式不變，檢索結果與 0.8.6 相同 |
| 0.8.8 | tag `app-v0.8.8` | 預設語言模型換成 `citrus-slm` v6：從 Qwen2.5-0.5B-Instruct 重新微調，訓練 prompt 由 App 的程式產生（[`tools/sft/`](tools/sft/)），和 App 送出的一字不差。88 題評測（自動提問與卡片 47 題、訓練沒看過的問法 41 題）可直接用的回答 v5 4 題 → v6 63 題；v5 仍可在開發者模式切回。程式只多了模型項目與預設值。2026-10-05 兩位組員實測（同一人同一支手機和 0.8.4 對照）：辨識 22 張全對，人工判讀 52 則回答 34 則可直接用，總時間少 20～30%；實測後改為正式版 |
| 0.8.9 | tag `app-v0.8.9` | 開發者模式加入 `citrus-slm` v6.1 的兩個候選（Qwen2.5-0.5B Q8_0、Qwen3-0.6B Q4_K_M），供組員在手機上和 v6 比較；預設仍是 v6，程式只多了兩個模型項目。v6.1 針對 0.8.8 實測的系統性錯誤補訓練資料，88 題評測逐題判定可直接用 v6 66 題 → Q8_0 74 題、Qwen3 73 題（[`tools/sft/`](tools/sft/)）。2026-10-06 天璣 8300 平板試跑（02、06、09 的自動提問與「用藥要注意什麼」）：三個模型都能匯入、沒有閃退；總時間 v6 56.9 秒、Q8_0 51.6 秒、Qwen3 72.2 秒；Q8_0 六則都正確，v6 重現潛葉蛾沒講病徵、薊馬葉害說查不到病徵，Qwen3 的潰瘍病自動回答寫成「不要用登記銅劑」（電腦評測也有同樣的錯）。2026-10-07 兩位組員以 v6.1 Q8_0 實測（同一人同一支手機和 0.8.8 對照）：辨識 22 張全對，人工判讀可直接用 34/52 → 45/52，0.8.8 兩支手機都重現的錯全部沒再出現；實測後改為正式版 |
| 0.8.10 | tag `app-v0.8.10` | 預設語言模型換成 `citrus-slm` v6.1 Q8_0（531 MB，要重新匯入一次），v6 留在開發者模式對照；程式只改了預設值與模型名稱。依原定計畫，這版之後暫停更新語言模型與知識庫。平均正確率（自動評分、Claude、Gemini 三者可直接用比例的平均）：電腦 88 題 v6 70.8% → 76.9%，手機實測 v6 71.2%（0.8.8）→ 84.0%（0.8.9）。模型與 0.8.9 實測的相同，2026-10-07 改為正式版 |
| 0.9.0 | 測試版（未打 tag） | 套件名稱改成 `tw.oneleaf.app`、桌面名稱改成 OneLeaf（和舊 App 並存，要重新匯入模型）；巡檢歷史紀錄；fllama 不再載入 Qwen3（會讓 App 閃退）、切換模型中不接受新的選擇；開發者模式首頁加參數調整捷徑。平板實測：產生回答時閃退（R8 保留規則還是舊套件名稱，原生端找不到 `onPiece`） |
| 0.9.1 | 測試版（未打 tag） | 修正 0.9.0 的回答閃退（保留規則改成新套件名稱，並以單元測試比對套件、保留規則與 JNI 類別路徑）；回答區塊標題改成「分析與建議」 |
| 0.9.2 | tag `app-v0.9.2` | 結果頁標題改成「本地推論」；其餘同 0.9.0～0.9.1。待組員實測 |
| 0.9.3 | tag `app-v0.9.3` | 競賽禁用 Qwen 底模型的加測：開發者模式加入 citrus-slm Gemma 4 E2B 候選（預設仍是 v6.1 Q8_0、fllama 不可選），對話格式依模型切換（ChatML／Gemma 4）。平板實測：每則回答 45.3 秒（v6.1 Q8_0 8.4 秒）、解碼 6.8 tok/s（35.4）、App 記憶體約 1.9 GB（1.0），可直接用 7/8（6/8），見 `tools/sft/runs/gemma/results.md`。原本是平板測試版，2026-10-10 發布為預覽版：組員在 0.9.2 匯入 Gemma 4 E2B 會顯示「SHA-256 不符」（0.9.2 的模型清單沒有這個檔，不是檔案損壞），這一版起才能匯入；組員手機上的記憶體與速度待測 |
| 0.9.4 | tag `app-v0.9.4` | 每版改發兩個 APK（有人反映還要另外下載模型檔不方便）：`OneLeaf-<版本>.apk` 不含語言模型（同 0.8 起的作法），`OneLeaf-<版本>-with-model.apk` 內含預設的 `citrus-slm` v6.1 Q8_0，第一次啟動時自動複製到 App 的文件目錄，不用另外下載與匯入。兩個 APK 的程式與版本號相同，可以互相覆蓋安裝；以 [`tools/release/build_apks.py`](tools/release/build_apks.py) 一起建置並檢查內容（69 MB、600 MB）。內含的只有預設模型，Gemma 4 E2B 仍由使用者自己匯入。2026-10-14 直接發布為正式版；內含模型的版本第一次啟動的複製還沒有實機測試（0.9.5 補測，見下一列） |
| 0.9.5 | tag `app-v0.9.5` | 內含模型 APK 的實機驗證與修正（天璣 8300 平板）：0.9.4 的兩個 APK 第一次啟動的複製約 0.6 秒（啟動到可以回答約 3.5 秒）、互相覆蓋安裝與從 0.9.4 升級都保留模型與歷史紀錄。證實一個錯誤：複製到一半 App 被關掉，再改裝不含模型的 APK 時，複製到一半的暫存檔（實測 182 MB）會一直留在手機上；0.9.5 起啟動時先清掉中斷留下的暫存檔，原生端複製與匯入前也先刪掉舊的暫存檔，空間檢查不再多算 |
| 0.10.0 | tag `app-v0.10.0` | 改用正式簽章金鑰（憑證 SHA-256 `01d96635…e8db4c64`，記在 `tools/release/release_cert.sha256`）：0.9.x 以前是 debug 金鑰，**換到 0.10.0 要先解除安裝一次**（歷史紀錄與匯入的模型會一起刪除），之後的版本都能直接覆蓋；`build_apks.py` 另外以 apksigner、aapt2 檢查簽章、套件名稱、版本號與 ABI。程式整理（功能不變）：`lib/main.dart` 由 1,626 行拆成 `app.dart`、`detection/`、`result_metrics.dart` 與 `views/` 下的頁面，main.dart 只剩進入點；照片加偵測框、複製提示、刪除確認與時間格式改成共用；移除沒用到的 5 個依賴、2 個不打包的資產（24 MB）與舊程式。平板實測：11 張固定測試圖的偵測與 0.9.4 完全相同、送給模型的 prompt 11/11 相同；兩種簽章互相覆蓋都會被拒絕 |
| 0.11.0 | tag `app-v0.11.0` | 從歷史紀錄繼續追問：詳細頁的「繼續追問」打開當時的照片、偵測框與問答（不重新辨識），接著追問的寫回同一筆紀錄，原本的輪次（含當時的速度與 prompt）原樣保留，只附加新的；切片在目前的知識庫找不到、或這次的語言模型和當時不同時會註明。開發者模式新增「追問記憶」（不帶／帶最近一輪）與「測試問題」選單（`assets/dev/followup_probe.json`）。天璣 8300 平板以 11 張固定測試圖實測兩種記憶（每張 4 題打字追問＋續問 2 題，Claude 與 Gemini 兩位裁判）：帶最近一輪時指代題可直接用 12 → 11／30、可能誤導用藥 11 → 19、與上一輪的重複率中位數 26% → 50%（會照抄上一輪，連錯誤一起抄），先登記的 5 項判準有 4 項不成立，預設維持「不帶」（[`tools/sft/runs/followup_memory_0110/`](tools/sft/runs/followup_memory_0110/)）|
| 0.12.0 | tag `app-v0.12.0` | 新的 App 圖示與主題色：圖示改用深綠底的柑橘（`assets/icon/source/New_icon01.jpeg`，以 [`tools/brand/make_icons.py`](tools/brand/make_icons.py) 去背置中，Android 8 起是 adaptive icon，葉尖不會被裁掉），啟動畫面同色；主題以深綠 `#104030` 產生、柑橘黃 `#F4CF4D` 放在 tertiary，首頁換成同一個標誌與「OneLeaf 一葉知病」，文字與底色的對比由單元測試檢查（WCAG AA 4.5:1）。平板雙欄：寬度 840 dp 以上時結果頁左照片右問答（輸入框固定在右欄底部）、歷史紀錄左列表右詳細（右欄可以繼續追問或刪除），手機維持單欄。天璣 8300 平板直放與橫放、淺色與深色都已截圖確認；144 項測試 |
| 1.0.0 | tag `app-v1.0.0` | 交付版：程式與 0.12.0 相同，改寫 README（以交付版為主，細節收進可展開的段落）與 [`testing/README.md`](testing/README.md)（1.0 的測試流程），新增 [`tools/sft/regression_check.py`](tools/sft/regression_check.py)。天璣 8300 平板回歸（[`tools/sft/runs/regression_100/`](tools/sft/runs/regression_100/)）：11 張固定測試圖辨識 11/11 與預期相同，偵測框與信心度和 0.10.0 完全相同；73 則回答（自動提問、4 張卡片、2 題打字追問）平均正確率 75.3%，未達登記的 80%（自動提問加卡片 78.8%），錯誤都是已知問題的型態。兩次的題組不同（0.8.9 每張只點「用藥要注意什麼」，02、07 另打「要用什麼藥？」「採收前多久要停藥？」），另外比同題型（自動提問、「用藥要注意什麼」、11 號背景圖的兩張卡片）：0.8.9 兩支手機 44 則 82.6%、1.0.0 這台 22 則 80.3%，差 2.3 點（約 0.5 則，模型與知識庫相同）；84.0% → 75.3% 的 8.7 點中，約 8.0 點來自題組不同（0.8.9 的 8 則打字題 91.7%，1.0.0 沒有；1.0.0 新增的 51 則 73.2%，「獨立 1」只有 54.5%），同題型的變化只占 0.7 點（[`tools/sft/runs/regression_compare/`](tools/sft/runs/regression_compare/)）；歷史紀錄的篩選、刪除、續問與重開，模型匯入（約 3.5 秒），0.12.0 → 1.0.0 與兩種 APK 互相覆蓋都正常，內含模型版第一次啟動約 1.1 秒複製完成。OPPO CPH2641（Snapdragon 662、RAM 3.5 GB）同一流程（[`tools/sft/runs/regression_100_oppo/`](tools/sft/runs/regression_100_oppo/)）：辨識 11/11，73 則平均正確率 75.3%（自動提問加卡片 81.4%；和 0.8.9 同題型 80.3%，差距的組成和平板相同），每則回答約 20～33 秒，內含模型版第一次啟動約 16～21 秒複製完成，歷史紀錄、匯入與覆蓋安裝正常，手機單欄的淺色與深色正常。組員手機待測 |

編號規則：功能或模型有變動時 MINOR 加一，只修錯誤時 PATCH 加一；實機測試後的每一輪調整（修錯誤或微調 prompt）也讓 PATCH 加一，測試用的 APK 同樣換新版本號，匯出資料才分得出是哪一輪；`+` 後的 build number（Android versionCode）每發一版就遞增。每一版在 git 打 `app-v<版本>` 的 tag（加 `app-` 前綴，避免和模型 v13 混淆）。

</details>

<details>
<summary>模型權重與 SHA-256</summary>

偵測模型（TFLite）打包在 APK 內並進版控。**語言模型（GGUF）App 0.8 起不打包**：APK 從 608 MB 降到約 69 MB，模型檔由使用者匯入一次（見「功能」的語言模型匯入），存在應用程式文件目錄，引擎以 mmap 按需載入。0.9.4 起每版另附一個內含預設模型的 APK（`-with-model`），第一次啟動時自動複製到同一個位置；llama.cpp 要以檔案路徑 mmap，讀不到 APK 裡的檔案，所以模型在手機上會有兩份（APK 內一份、文件目錄一份）。解除安裝 App 會連同文件目錄裡的模型一起刪除，覆蓋安裝（更新）則會保留。GitHub 單檔上限為 100 MB，GGUF 也不進版控（已寫入 `.gitignore`）。

| 檔案 | 大小 | 版控 | 打包 | 來源 |
| --- | ---: | :---: | :---: | --- |
| `citrus-slm-v6.1-q8_0.gguf`（預設，0.8.10 起） | 531 MB | ✗ | ✗ | v6 的訓練資料改寫 13 題、固定 prompt 加重，Qwen2.5-0.5B-Instruct 微調後轉 Q8_0（見 [`tools/sft/`](tools/sft/)） |
| `citrus-slm-v6-q4_k_m.gguf` | 398 MB | ✗ | ✗ | Qwen2.5-0.5B-Instruct 以 App 實際的 prompt 微調（見「語言模型 v6」）；0.8.8～0.8.9 的預設，開發者模式切換 |
| `citrus-slm-v6.1-qwen3-q4_k_m.gguf`（候選，0.8.9 起） | 397 MB | ✗ | ✗ | 同一份訓練資料，底模型換成 Qwen3-0.6B；開發者模式切換 |
| `citrus-slm-gemma4-e2b-q4_k_m.gguf`（候選，0.9.3 起） | 3,416 MB | ✗ | ✗ | 同一份訓練資料，底模型換成 Gemma 4 E2B；開發者模式切換，只能用 llama.cpp 引擎 |
| `citrus-slm-v5-q4_k_m.gguf` | 398 MB | ✗ | ✗ | Qwen2.5-0.5B-Instruct 以 SFT v5 格式微調，由 [`citrus-rag-mobile`](https://github.com/OneLeaf-dx/citrus-rag-mobile) 管理；0.8.0～0.8.7 的預設 |
| `qwen2.5-0.5b-instruct-q4_k_m.gguf` | 491 MB | ✗ | ✗ | Qwen 官方未微調，Hugging Face [`Qwen/Qwen2.5-0.5B-Instruct-GGUF`](https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF)；開發者模式對照用 |
| `v13__fp32__i640__e2e1.tflite` | 10.3 MB | ✓ | ✓ | [`detection`](https://github.com/OneLeaf-dx/detection) 庫 `weight/best/v13/` |
| `v13__fp32__i320__e2e1.tflite` | 10.0 MB | ✓ | ✓ | `detection` 庫 `weight/v13/TFLite/` |
| `v13__w8a32__i640__e2e1.tflite` | 3.2 MB | ✓ | ✓ | `detection` 庫 `weight/v13/TFLite/` |

App 以 SHA-256 辨識模型檔、不看檔名（`lib/llm_models.dart`），其他檔案會被拒絕：

| 模型 | SHA-256 |
| --- | --- |
| `citrus-slm-v6.1-q8_0.gguf`（預設） | `ef8e0a52ad78eeac496350192c63abaf34979ccc17119819e90b0b452c633869` |
| `citrus-slm-v6-q4_k_m.gguf` | `2e7304708a4a2d66c9394d8cbef5a243f90f9de479b5fee36bb634f90560e6b7` |
| `citrus-slm-v6.1-qwen3-q4_k_m.gguf` | `52f13158983aec9e2eb1d3b5613431172ea210dca5c43e1b9677840577798cec` |
| `citrus-slm-gemma4-e2b-q4_k_m.gguf`（3.42 GB，0.9.3 起的候選） | `6b5c459ea5be315aaa3de45e269f092b9be39f84e339b495ecd71f022a0c2892` |
| `citrus-slm-v5-q4_k_m.gguf` | `3fccd10cf0bea1d5fa1321990784c1468091aeb71fc8743d26fc8df245a577ec` |
| `qwen2.5-0.5b-instruct-q4_k_m.gguf` | `74a4da8c9fdbcd15bd1f6d01d621410d31c6fc00986f5eb687824e7b93d7a9db` |

> 檔名為 `Qwen2.5-0.5B-Instruct.Q4_K_M.gguf` 的檔案（SHA-256 開頭 `2b59f42f`）檔名像官方模型，中繼資料卻寫著「Qwen2.5 0.5b Citrus」，這就是不看檔名的原因。

模型檔放到手機的 Download 後，在 App 的「設定 → 語言模型」匯入：

```bash
adb push citrus-slm-v6.1-q8_0.gguf /sdcard/Download/
```

官方模型可從 Hugging Face 下載：

```bash
curl -L -o qwen2.5-0.5b-instruct-q4_k_m.gguf https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf
```

裝過 App 0.3–0.7 的手機，文件目錄裡已經有當時從 APK 複製出來的官方模型，升級後不用重新匯入。

</details>

<details>
<summary>影像辨識模型</summary>

使用 2026-09-15 週會定案的交付模型 **v13**（YOLO26n-P2，run `v5.7_v11_5`，v5.7 資料集），檔案取自 [`detection`](https://github.com/OneLeaf-dx/detection) 庫的 `weight/best/v13/`，規格以該資料夾的 README 為準。

| 項目 | 內容 |
| --- | --- |
| 檔案 | `assets/models/v13__fp32__i640__e2e1.tflite`（SHA-256 `2524602c1212e288f42b47d928facd0f828e9aa59b16e63e2ce232be19a3f297`） |
| 精度 | v5.7 test 401 張 mAP50 **0.857**（`.pt` 的 0.861 是矩形輸入量的，App 端以 0.857 為準） |
| 輸入 | `[1, 3, 640, 640]` float32，**NCHW**（不是 TFLite 常見的 NHWC） |
| 前處理 | 依 EXIF 轉正 → 等比縮放讓長邊等於 640、置中補灰 `(114,114,114)` → RGB / 255 |
| 輸出 | `[1, 300, 6]`：`x1, y1, x2, y2, score, class_id`，NMS-free、已依分數排序；座標是 640×640 輸入上的像素 |
| 分數門檻 | 0.25（ultralytics 預設） |

`weight/v13/` 的另外兩個匯出檔也打包在 App 內，開發者模式的「參數調整」可以切換；輸入尺寸由程式從模型張量讀出，前處理不用改。三個檔案的 SHA-256 都與 `detection` 庫 `weight/manifest.json` 一致：

| 模型 | mAP50 | 大小 | SHA-256 | 說明 |
| --- | ---: | ---: | --- | --- |
| fp32@640（預設） | 0.857 | 10.3 MB | `2524602c…3f297` | 交付模型 |
| fp32@320 | 0.790 | 10.0 MB | `0078731d…b8348` | 輸入縮小一半，較快但精度明顯下降 |
| w8a32@640 | 0.854 | 3.2 MB | `8bd6af93…cee84` | 權重 INT8、運算仍是浮點，體積小但不會比較快 |

`assets/models/labels.txt` 的索引即 class id：

| id | 代碼 | 顯示名稱 | id | 代碼 | 顯示名稱 |
| ---: | --- | --- | ---: | --- | --- |
| 0 | `Oily_Spot` | 油斑病 | 5 | `Citrus_Leaf_Miner` | 潛葉蛾 |
| 1 | `Canker` | 潰瘍病 | 6 | `Thrips` | 薊馬 |
| 2 | `Sooty_Mold` | 煤煙病 | 7 | `Aphid` | 蚜蟲 |
| 3 | `Black_Spot` | 黑點病 | 8 | `Thrips_Damage` | 薊馬葉害 |
| 4 | `Scale_Insect` | 介殼蟲 | | | |

模型沒有「健康葉」類別；沒有任何框超過門檻時，App 顯示「無明顯病徵」並給一般栽培建議。

</details>

<details>
<summary>前處理的驗證方式與實機驗證（App 0.4）</summary>

App 開發初期還不能上實機，前後處理是用 Python 逐步模擬 `letterboxToNchw` 與後處理的邏輯，以 ONNX（與 TFLite 輸出逐位相同）推論 40 張影像（v5.7 test 每類 2 張、含背景類共 20 張，另把它們裁成橫向與直向的非正方形版本各 10 張），再和 ultralytics 以 `v13_last.pt` 正方形輸入推論的結果比對：

| 前處理 | 框對上（同類別且 IoU ≥ 0.5） | 平均 IoU |
| --- | ---: | ---: |
| 現行：letterbox ＋ 像素中心對齊雙線性 | 171 / 174 | 0.997 |
| `image` 套件 `copyResize(linear)` 的取樣方式 | 168 / 174 | 0.936 |
| 舊版 App：直接拉伸成正方形 | 146 / 174 | 0.889 |

沒對上的框分數都在 0.25 至 0.43 之間，差異來自 JPEG 解碼器與插值的定點運算。

2026-09-27 起，照片改由 Flutter 引擎原生解碼（`decodePhoto`），不再用 `image` 套件以純 Dart 解整張照片。為確認縮放方式改變不影響精度，以 `flutter test` 取得引擎實際解出的像素，對 v5.7 test 全部 401 張以 ONNX 推論比較（本評估程式的絕對值比官方 0.857 高約 0.013，四種前處理用同一支程式計分，只比較差值）：

| 前處理 | mAP50 | 與舊版 App 的框對上（conf > 0.25） |
| --- | ---: | ---: |
| 舊版 App：純 Dart 解整張原圖，雙線性直接縮到 640 | 0.8705 | — |
| **現行：引擎解到長邊 1280，再以同一套雙線性縮到 640** | **0.8709** | 784 / 798 |
| 引擎直接解到 640 | 0.8684 | 776 / 798 |
| ultralytics 驗證的 `INTER_AREA` | 0.8703 | 781 / 798 |

引擎會依 EXIF 轉正（直拍照片的描述子即回報轉正後的寬高），`test/preprocess_test.dart` 以一張 orientation 6 的小圖驗證。

2026-09-29 以 v5.7 test 挑出的 11 張圖（每類一張、直拍、帶 EXIF 方向 6 的檔案與背景各一）在天璣 8300 平板上比對電腦端（OpenCV DNN 跑同一個 v13 ONNX、照 App 的前處理）：

- 潰瘍病 `Canker_00000`：電腦 27 框、平板 28 框，電腦信心度最高的框 `[718, 639, 765, 678]` 在平板上座標完全相同（88.0% 對 87.5%），多出的一框是 27.4% 的門檻邊緣框
- 黑點病 `Black_Spot_00000`（存檔 796×1189、EXIF 方向 6）：轉正成 1189×796 顯示，97.7% 對電腦 97.6%
- 背景 `Background_00000`：0 框，顯示固定的日常管理建議

Snapdragon 662 手機以相機直拍（2448×3264 → 960×1280），偵測框位置正確。

</details>

<details>
<summary>裝置測試樣本與匯出比對</summary>

[`tools/device_samples/`](tools/device_samples/) 讓每一版都用同一組圖測，數字才能跨版本比較。這 11 張圖放在 [`testing/images/`](testing/images/)；請別人幫忙測時，照 [`testing/README.md`](testing/README.md) 的流程（寫給不懂程式的人：安裝、匯入模型、逐張測試、匯出並傳回）。

| 檔案 | 用途 |
| --- | --- |
| `pick_test_samples.py` | 從 v5.7 test 每類挑第一張「電腦端判對且信心度 ≥ 0.5」的圖，加上直拍、帶 EXIF 方向 6 與背景各一，共 11 張，檔名加 01–11 前綴；並照 App 的前處理算出電腦端結果 |
| `expected.json` | 上面 11 張的標註與電腦端結果（框座標是解碼後照片上的像素） |
| `compare_exports.py` | 比對 App 匯出的 `result.json` 與 `expected.json`（電腦端的框先用該次匯出的門檻篩過）：框數、同類別且 IoU ≥ 0.5 的配對數、最高分類別、配對框平均 IoU 與分數最大差；參數被調過的結果會標出來，加 `--all` 列出同一張圖的每一次匯出；相簿把檔名換成編號時，用照片內容對應 `testing/images/` |
| `analyze_answers.py` | 分析匯出的 LLM 回答：每輪的 prompt 格式、引擎、模型、RAG、prompt 長度與沿用快取數、首字延遲、解碼速度、停止原因、簡體字比例、與知識庫用詞的重疊率、反問、照抄 prompt 標題、與上一輪回答的重複率、「�」數，最後依格式 × 引擎 × 模型 × RAG 彙整 |

```bash
python tools/device_samples/pick_test_samples.py <輸出資料夾>
```

```bash
adb push testing/images/. /sdcard/Pictures/OneLeaf-test/
```

在 App 內從相簿的 `OneLeaf-test` 選圖、開發者卡片按「匯出」，再拉回電腦比對：

```bash
adb pull /sdcard/Download/OneLeaf exports
```

```bash
python tools/device_samples/compare_exports.py exports
```

```bash
python tools/device_samples/analyze_answers.py exports
```

回答品質的自動評分（編造、藥名倍數、數字、否定、簡體字；規則與 v6 評測相同）用 [`tools/sft/score_exports.py`](tools/sft/score_exports.py)，可以一次放好幾個版本的資料夾，並排比較同一張照片、同一個問題的回答：

```bash
python tools/sft/score_exports.py APP0.8.4test APP0.8.8test -o 手機回答評分.xlsx
```

挑圖腳本需要 numpy、Pillow、opencv-python（`detection` 庫的 `.venv` 已有），比對腳本只用標準函式庫。推完圖若相簿看不到，執行 `adb shell content call --method scan_volume --uri content://media --arg external_primary` 讓系統重新索引。

</details>

<details>
<summary>拍照到看到偵測結果的延遲、本地 LLM 速度</summary>

實測（App 0.4 開發者模式，從開啟結果頁起算到顯示偵測框）：

| 裝置 | 照片 | 解碼 | 前處理 | 推論 | 拍照到結果 |
| --- | --- | ---: | ---: | ---: | ---: |
| OPPO CPH2641（Snapdragon 662） | 相機 3264×2448（8MP），3 張 | 263–334 ms | 63–116 ms | 332–451 ms | **764–784 ms** |
| Lenovo TB373FU 平板（天璣 8300） | 資料集 2048×1536，2 張 | 23–53 ms | 20–23 ms | 105–125 ms | **149–202 ms** |

App 啟動時偵測模型載入加暖機：Snapdragon 662 約 2.1 秒（1653 + 407 ms），天璣 8300 約 0.3 秒（58 + 262 ms）。在 Snapdragon 662 上，解碼和推論加起來佔了九成以上。

開發前的估算（12MP 照片）：Dart 與原生解碼在 PC（i5-11400H）上實測，再依 Geekbench 6 單核分數比換算到各手機；TFLite 取 [`detection`](https://github.com/OneLeaf-dx/detection) 庫 `Benchmark/report/` 的 v12.3 實機數據（與 v13 同架構，4 threads），2 threads 以 1.2–1.7 倍估算。Snapdragon 662 的實測比估算慢約四成。

| 裝置 | 舊版（每次開頁載入模型、純 Dart 解碼、2 threads、顯示時再解一次原圖） | 現行（估算） | 倍數 |
| --- | ---: | ---: | ---: |
| Snapdragon 662 | 約 4.2 秒（3.9–4.5） | 約 0.56 秒 | 7.4 |
| 天璣 8300 | 約 1.2 秒（1.1–1.3） | 約 0.16 秒 | 7.8 |
| Snapdragon 8 Gen 2 | 約 1.1 秒（0.9–1.4） | 約 0.17 秒 | 6.6 |

舊版有 70% 以上的時間花在純 Dart 解碼 12MP JPEG（PC 上 0.66–0.84 秒；引擎解到 1280 只要 47–73 ms）。實機測試時，開啟開發者模式即可在結果頁看到各階段實測值並複製；接 USB 時也能以 `adb logcat | grep PERF` 取得（`engine wait`、`decode`、`letterbox`、`inference`、`capture-to-result`，LLM 的 `llm init`、`llm prefix warm-up`、`llm wait`，以及每次生成的 `[PERF] llm <引擎> prompt … tok/s · 停止：…`）。

App 啟動後約 8 秒 LLM 就緒（首次安裝複製 GGUF 2.9 秒、初始化 0.5 秒、預算 system prompt 4.4 秒）。辨識後的第一個回答：首字 578 ms、解碼 11.3 tok/s，129 tokens 共 12 秒。Snapdragon 662 因 CPU 不支援 fp16 而不載入 fllama，只提供影像辨識（App 0.8 起改用 llama.cpp 引擎）。

</details>

<details>
<summary>語言模型與執行引擎（App 0.8 起）、語言模型 v6</summary>

預設模型改為 `citrus-slm` v5（Qwen2.5-0.5B-Instruct 以 SFT v5 資料微調，送給它的格式見「RAG」一節）。執行引擎有兩個，開發者模式可切換，預設「自動」一律用 llama.cpp。

| | fllama | llama.cpp |
| --- | --- | --- |
| 來源 | `fllama` 0.0.1（已停止更新），移植自 llama.rn 的舊版 llama.cpp | `llama_flutter_android` 0.2.6 內附的新版 llama.cpp |
| CPU 指令集 | 依 `/proc/cpuinfo` 載入 fp16／dotprod／i8mm 各版本的函式庫 | 只用 ARMv8.0（`-march=armv8-a+crc`）；實測編出的 `libggml-cpu.so` 沒有 dotprod、i8mm、fp16 運算指令 |
| ARMv8.0 手機（Snapdragon 662） | ✗ 一載入就 SIGILL，App 事先判斷、不載入 | ✓ |
| 呼叫方式 | 套件的 Dart API | App 自己的 JNI（`oneleaf_llama.cpp`）以 dlopen 使用套件編出的 libllama.so |

兩個引擎用相同的 prompt、context 2048、4 threads 與取樣參數（top-k 40、top-p 0.95、min-p 0.05；溫度與重複懲罰依開發者參數，prompt 的最後幾個 token 也算進重複懲罰），也都會比對新舊 prompt 的共同前綴、只重算不同的部分，速度與回答可以直接比較。

不直接用 `llama_flutter_android` 的 JNI，原因有三：

- **中文字會壞掉**：它把每個 token 各自做 UTF-8 檢查。Qwen2.5 詞表沒有單獨收錄的中文字會被拆成兩個 token，每一半都被換成「�」。以模型詞表實測，知識庫有 4.8%、0.7 的回答有 4.0% 的中文字屬於這種情況，而且正好是潰、瘍、銅、薊、殼、颱、礦這些關鍵字，「潰瘍病」只剩「病」看得懂
- **沒有斷詞 API**：prompt 預算只能用字數猜
- **不重用 KV cache**：每次生成都把 prompt 接在 KV cache 後面、不比對共同前綴，追問必須清空重算整段 prompt

0.8 起統計的 token 數改用引擎回報的數字：兩個引擎都會把被拆開的中文字湊齊才送出，0.7 以前以串流片段計算，約少算 4%。

比較方式：在開發者模式的「參數調整」切換引擎與模型，用同一組測試圖（見「裝置測試樣本與匯出比對」）各跑一次並匯出，再以 `analyze_answers.py` 彙整。2026-09-29 在天璣 8300 以 02 潰瘍病、07 薊馬、08 蚜蟲、11 背景各跑自動提問、「用藥要注意什麼」卡片與一句追問（中位數；當時的 prompt 還是 0.7 格式）：

| 組合 | 自動提問首字 | 追問首字 | prompt 處理 | 解碼 | 「�」 |
| --- | ---: | ---: | ---: | ---: | ---: |
| fllama × citrus v5 | 13.0 秒 | 15.4 秒 | 約 26 tok/s（推估） | 10.3 tok/s | 0 |
| llama.cpp × citrus v5 | 4.6 秒 | 4.4 秒 | 73 tok/s | 29.3 tok/s | 0 |
| llama.cpp × Qwen 官方 | 4.4 秒 | 4.5 秒 | 75 tok/s | 28.9 tok/s | 0 |

llama.cpp 雖然用不到 dotprod／i8mm，prompt 處理與解碼仍比 fllama 快約 3 倍，因此「自動」改為一律用 llama.cpp；fllama 留在開發者模式對照。重用快取也有效：追問的切片上一輪已經送過時，首字只要 0.26～0.73 秒。來回切換引擎與模型沒有閃退。

2026-10-04 診斷 0.8.4～0.8.7 的 65 則實機回答，只有 10 則可以直接給果農看；主因是 v5 的訓練和 App 的用法不一致（41 筆、v1 切片、單一具體問題，App 卻送精簡的 v2 切片與籠統的問句）。v6 從 Qwen2.5-0.5B-Instruct 重新微調：

- **題目**：[`tools/sft/dump_prompts_test.dart`](tools/sft/dump_prompts_test.dart) 用 App 的 `RagTopic`、`RagQuestion`、`retrieveForTopic`／`retrieveFollowUp`、`RagPrompt` 與護欄產生 prompt（`flutter test` 執行），訓練輸入和 App 送出的一字不差。162 題（9 類 × 自動提問、5 張卡片、9 個常見追問與各類專屬問題，問別種病蟲害、健康葉片）＋ 130 題換句話說（[`paraphrases.json`](tools/sft/paraphrases.json)；App 撈到的切片和原題相同才沿用原題的回答）。
- **標準回答**：只用切片內容、保留否定句、藥名倍數照抄、安全採收期寫成「最後一次施藥後要等 N 天才能採收」、切片沒有就說找不到、第一句直接回答、220／180 字內。程式逐句比對切片、藥名倍數與數字，有疑慮的 27 題由組員審查。
- **訓練**：Colab A100，LoRA r=16、3 輪，只對回答算 loss，GGUF Q4_K_M（約 18 分鐘）。
- **評測**：88 題，以 App 的取樣參數在 llama.cpp 上跑同一個 Q4_K_M。自動評分（編造、藥名倍數、數字、否定、簡體字、重複）可直接用的回答 v5 4 題 → v6 63 題；訓練沒看過的問法（[`eval_questions.json`](tools/sft/eval_questions.json)）v5 0/41 → v6 27/41。人工讀過 v6 被標出的 25 題：14 題真的有錯，其中 5 題可能誤導用藥（例如把「不要用未登記藥劑」寫成「避免使用登記藥劑」、編出切片沒有的藥名），另有 5 題夾雜簡體字。

</details>

<details>
<summary>RAG（知識切片與護欄）</summary>

知識庫 [`assets/knowledge/citrus_hierarchical_kb.json`](assets/knowledge/citrus_hierarchical_kb.json) 與出處 [`sources.json`](assets/knowledge/sources.json) 從 [`citrus-ragas-eval`](https://github.com/OneLeaf-dx/citrus-ragas-eval) 的 `data/knowledge/` 原封不動複製，App 端不修改；`test/rag_test.dart` 以 SHA-256（LF 換行）確認與上游相同。App 0.8.4 起是 v2（上游 [PR #2](https://github.com/OneLeaf-dx/citrus-ragas-eval/pull/2)，2026-10-03 合併），0.8.6 起是 v2.1（[PR #3](https://github.com/OneLeaf-dx/citrus-ragas-eval/pull/3)，補上安全採收期的說明），0.8.7 起是 v2.2（[PR #4](https://github.com/OneLeaf-dx/citrus-ragas-eval/pull/4)，通用的安全採收期切片不再舉例）：34 筆切片，真菌 10、細菌 4、害蟲 14、栽培生理 4、用藥禁忌 2，每筆有病徵與防治兩段、送進模型的長度中位數 157 字（v2.1 為 161 字），涵蓋偵測模型的 9 類（薊馬葉害沿用薊馬的切片）。v2 依防檢署農藥資訊服務網的柑桔類登記與農業部所屬機關的資料逐條查核：拿掉沒有登記的用法（薊馬的賜諾殺、潛葉蛾的阿巴汀與亞滅培等），倍數改成登記值，改正「南非立枯病」等與官方說法相反的內容，新增蚜蟲的登記用藥切片；每筆切片附來源 id、定位與原文摘錄，逐筆說明在上游的 `docs/kb_audit_2026-10.md`。0.7.0～0.8.3 用的是取自 [`citrus-rag-mobile`](https://github.com/OneLeaf-dx/citrus-rag-mobile)（2026-09-13 版）的 v1（33 筆，沒有出處，評測與論文用的版本）。

每題 2 筆切片（開發者模式可調 1–4），n-gram 檢索（2/3-gram 涵蓋率、病名加權、短問句降低門檻、同音錯字校正）與護欄關鍵字沿用 `citrus-rag-mobile`。出處不送進模型：上游在電腦上實驗（citrus-slm v5，48 次），把出處放進 prompt 時模型沒有捏造來源，但 24 次只有 3 次提到來源、其中 2 次歸屬錯誤，所以改由 App 直接列在回答下方。同一實驗中模型會把切片的「鋅錳乃浦」寫成「銅錳乃浦」（另一種真實存在的藥），App 在切片寫的是鋅錳乃浦、又沒提到銅錳乃浦時更正回答，開發者模式與匯出會記下更正。

送給模型的格式在 App 0.8 改成 `citrus-slm` v5 微調時的格式，取自 [`citrus-ragas-eval`](https://github.com/OneLeaf-dx/citrus-ragas-eval) 的 `scripts/build_sft_v5_dataset.py`（41 筆單輪問答；該庫以此格式評測 v5 的忠實度，手機端 77.30%、電腦端 80.38%）：

- system prompt 與訓練資料一字不差
- user 訊息：`【參考切片】：` 後每行一筆切片（`【作物 病名】病徵:… 防治:…`，不編號），空一行再接 `【提問】：問句`
- 問句是果農口吻的完整句子，病名後面加上病害類別（切片沒有分類欄位，0.7 的模型把細菌性的潰瘍病說成真菌），例如自動提問「我的柑橘被辨識出潰瘍病（細菌性病害），有哪些病徵？該怎麼防治？」（只問切片裡有的內容；第二輪實測問「這是怎麼造成的」時，模型會自己編原因）、自己打的追問「我的柑橘被辨識出潰瘍病（細菌性病害）。多久要噴一次藥？」
- Qwen ChatML 的內容後面直接接 `<|im_end|>`，沒有多一個換行

App 0.7 與 0.8 第一輪實測沿用 `citrus-rag-mobile` 的「【依據切片】1. …【果農諮詢問題】…」、另一版 system prompt 與「果樹患有【潰瘍病】，我想進一步了解：…」的問句樣板，微調模型沒看過：llama.cpp × citrus v5 的 15 輪回答有 6 輪反問（「請問您是想了解什麼？」或列出選單）、2 輪把區塊標題照抄進回答。

切片怎麼挑：

| 情況 | 挑法 | 帶先前的問答 |
| --- | --- | :---: |
| 辨識後自動提問 | 鎖定偵測到的病害，病徵與防治各取最相關的一筆 | — |
| 快捷卡片 | 鎖定該病害，依卡片主題的關鍵字排序（標題命中權重 3、內文 1）；「用藥要注意什麼」取病害自己的一筆，再補「用藥禁忌」類的通用切片 | ✗ |
| 自己打字追問 | 原本的 n-gram 檢索（問題前加上病名）；查不到時退回該病害的切片。問用藥（藥、噴、稀釋）或用藥注意（採收、停藥、安全、禁忌、藥害、殘留），而且問題沒有提到別種病蟲害時，改從該病害的切片依問題加上對應卡片的關鍵字排序（「要用什麼藥？」這類短句和切片幾乎沒有共同的字，原本只會退回病徵切片；0.8.4 改看撈到的第一筆是不是偵測到的病害，潰瘍病問「採收前多久要停藥？」時第一筆是薊馬切片，就沒有重排） | ✗（0.8.5 起） |

自動提問與卡片不直接用原本的檢索：它是為果農自己打的短問句設計的，App 固定的問句樣板會稀釋 n-gram 涵蓋率，0.7 以「果樹患有【薊馬】，請簡短說明病因與防治方法。」實測時，薊馬、蚜蟲、薊馬葉害連一筆都撈不到，其他類也常撈到不相干的切片（例如黑點病撈到椪柑修剪）。影像辨識已經知道是哪種病，先鎖定該病害的切片再排序比較可靠；`test/rag_test.dart` 驗證 9 類都挑得到自己的切片。

護欄只擋自己打的問題：提到其他作物或與農業無關的關鍵字（芒果、水稻、番茄、股票等）時直接拒答；完全沒有中文的問題（例如「1+1=?」）也拒答；沒有病徵又查不到任何切片時也拒答（例如「今天天氣真好」），避免 AI 猜測。被擋下的問答不呼叫 LLM，也不放進之後的對話紀錄。開發者模式關閉 RAG 時，只少了切片，問題寫法與 system prompt 都不變，對照時唯一的差別就是有沒有切片。

</details>

<details>
<summary>開發現況（與需求分析對照）</summary>

以 [`report`](https://github.com/OneLeaf-dx/report) 中的需求分析、UML、RAG 架構設計與 2026-09-15 週會決議對照，截至 App 1.0.0：

| 項目 | 計畫 | 現況 |
| --- | --- | --- |
| 拍照／相簿辨識 | 3 步驟內完成 | ✅ 已完成 |
| 偵測框與信心度 | 多重標註、信心度 | ✅ 畫出全部框；結果卡只列第一名 |
| 即時辨識 | 2026-09-15 決議本期不做 | ✅ 只做拍照辨識，與決議一致 |
| 偵測模型 | v13（v5.7 資料集，9 類） | ✅ 已換成 v13 `fp32@640`，並在 Snapdragon 662 與天璣 8300 上實測（見上方） |
| 模型切換選單 | UML：結果頁可切換 TFLite 模型 | ⚠️ 開發者模式的「參數調整」可切換三個 v13 匯出檔；放在設定裡，不在結果頁 |
| RAG 檢索 | 知識切片檢索後注入 Prompt | ✅ 檢索移植自 `citrus-rag-mobile`；0.8.4 起知識庫為查核後的 v2（34 筆，每筆附官方出處，回答下方列出來源）；自動提問與卡片依偵測類別挑切片 |
| 領域護欄 | 非柑橘問題在推論前阻擋 | ⚠️ 關鍵字比對（其他作物與無關內容）、沒有中文與 0-Hit 拒答；只擋自己打的問題 |
| 語言模型 | 微調 `citrus-slm`，放在外部沙盒 | ✅ 0.8.10 起預設 `citrus-slm` v6.1 Q8_0（以 App 實際的 prompt 微調），由使用者匯入到 App 文件目錄、以 mmap 載入；預設引擎為實測較快的 llama.cpp |
| 追問對話 | 文字／語音輸入 | ⚠️ 支援文字與快捷主題，問答存在歷史紀錄、可以接著追問；每個問題單獨送給模型（帶上一輪的實測較差）；無語音 |
| 巡檢歷史紀錄 | 定位、時間、病害時間軸 | ⚠️ 0.9 起自動存下每次辨識，依日期列出、可依病害篩選、繼續追問（沿用 0.6 匯出的 `result.json` 格式）；不做定位（與 App 的定位不符） |
| 設定管理 | 客製化設定 | ⚠️ 外觀（跟隨系統／淺色／深色）與開發者參數 |
| 效能量測 | `AppProfiler` 記錄延遲並匯出 CSV | ⚠️ 開發者模式顯示各階段延遲，並可匯出 `result.json`（含延遲、偵測框、每輪 LLM 速度）；彙整成表格用 `tools/device_samples/compare_exports.py`，未做 CSV |
| 平板版面 | — | ✅ 0.12 起寬度 840 dp 以上雙欄（結果頁左照片右問答、歷史頁左列表右詳細），手機單欄限寬 720 dp |
| 分層架構 | 表現／狀態／服務／原生四層 | ⚠️ 0.10.0 起畫面在 `views/`、偵測在 `detection/`，問答與檢索在 `chat.dart`、`rag.dart`、`llm_engine.dart`，原生在 Kotlin／JNI；狀態仍有部分用全域 ValueNotifier，沒有完全分成四層 |

</details>
