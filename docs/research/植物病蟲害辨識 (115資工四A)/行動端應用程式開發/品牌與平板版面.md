# OneLeaf App 品牌圖示與平板雙欄版面

> **報告日期**：2026-10-18
> **涵蓋範圍**：App 0.12.0 的 App 圖示、啟動畫面、主題色與平板雙欄版面（結果頁、歷史紀錄）
> **資料來源**：APP 庫 commit `6db550e`（tag `app-v0.12.0`）；`tools/brand/make_icons.py`、`lib/app.dart`、`lib/views/result_page.dart`、`lib/views/history_page.dart`
> **撰寫人**：Claude Code

## 1. 摘要

- 圖示改為深綠底柑橘，並做成 adaptive icon
- 主題色由圖示的深綠與柑橘黃產生
- 13 組文字與底色對比都達 WCAG AA
- 寬 840 dp 以上時結果頁與歷史頁改為雙欄
- 平板直放、橫放、淺色、深色都已確認

## 2. 圖示與啟動畫面

### 2.1 素材處理

原圖 `New_icon01.jpeg` 是 1024×1024 的 JPEG：深綠底（約 `#104030`）上有一顆黃色柑橘（約 `#F4CF4D`），沒有透明度。

`tools/brand/make_icons.py` 的處理步驟：
1. 以底色與柑橘黃為兩端，把每個像素投影到兩色之間，當作不透明度。這樣去背後，邊緣仍保留反鋸齒。
2. 取出主體，重新置中，產生下表的三種素材。

#### 表 2-1：產生的素材

| 檔案 | 大小 | 用途 |
| --- | --- | --- |
| `app_icon.png` | 1024×1024，滿版深綠底 | iOS 與 Android 7 以前的圖示（iOS 不能有透明度） |
| `adaptive_foreground.png` | 1024×1024，透明底 | Android 8 起的 adaptive icon 前景，背景色另設 `#104030` |
| `home_mark.png` | 512×512，透明底 | 首頁標誌，放在深綠圓角底上 |

Android 的 adaptive icon 會被各家桌面裁成圓形、圓角方形等形狀，只有中間直徑 66/108 的圓保證看得到。原圖直接當前景時，葉尖會被裁掉，所以把主體縮到這個圓內，並留 4% 邊距。

圖示由 `flutter_launcher_icons` 依 `pubspec.yaml` 產生各密度的檔案。Flutter 範本留下、但沒有用到的 `ic_launcher.png` 一併刪除。

### 2.2 啟動畫面

| Android 版本 | 做法 |
| --- | --- |
| 8～11 | `launch_background.xml` 改成深綠底，中間放置柑橘 |
| 12 起 | 系統的啟動畫面直接沿用 adaptive icon，背景色以 `windowSplashScreenBackground` 設為深綠（`values-v31`、`values-night-v31`） |

## 3. 主題色

Material 3 以深綠 `#104030` 為種子色，產生整組配色。柑橘黃只放在 tertiary：
- 淺色模式：當容器底色，配深色字，例如續問提示的底色。
- 深色模式：當強調色，配深色字。

首頁原本是 Material 的葉子圖示與「歡迎使用柑橘健康檢測系統」，改為和桌面圖示相同的標誌與「OneLeaf 一葉知病」。App 標題也統一成這個名稱。

### 表 3-1：檢查對比的文字／底色配對（淺色與深色都要 ≥ 4.5:1）

| 配對 | 用在 |
| --- | --- |
| onPrimary／primary | 按鈕 |
| onPrimaryContainer／primaryContainer | 問題泡泡 |
| onSecondaryContainer／secondaryContainer | 選中的篩選晶片 |
| onTertiary／tertiary、onTertiaryContainer／tertiaryContainer | 柑橘黃 |
| onSurface、onSurfaceVariant／surface | 內文、說明文字 |
| onSurface、onSurfaceVariant、primary／surfaceContainerLow | 問答區、免責聲明、「分析與建議」標題 |
| onSurface／surfaceContainerHighest | 測試數據卡 |
| error／surface、onError／error | 不能續問的原因 |

另外，柑橘黃在深綠底上的對比要達 3:1（圖形）。這些都寫成單元測試（`test/theme_test.dart`），以 WCAG 的相對亮度公式計算，全部通過。

## 4. 平板雙欄

### 4.1 版面規則

門檻是寬度 840 dp，與 Material 3 的 expanded 視窗相同。測試用的天璣 8300 平板直放約 866 dp、橫放約 1385 dp，兩個方向都是雙欄；手機維持原本的單欄，內容限寬 720 dp。雙欄時內容最寬 1280 dp。

#### 表 4-1：兩頁的雙欄配置

| 頁面 | 左欄 | 右欄 |
| --- | --- | --- |
| 結果頁 | 照片與偵測框、辨識結果、開發者模式的測試數據 | 「分析與建議」問答串，獨立捲動；快捷卡片與輸入框固定在右欄底部 |
| 歷史紀錄 | 篩選與列表，約 360 dp，選中的那筆反白 | 選中紀錄的照片、結果、問答，可以「繼續追問」或刪除；還沒選時提示「選一筆紀錄查看」 |

### 4.2 實作重點

- **共用元件**：
  - 照片加偵測框（`PhotoWithBoxes`）是在 App 0.10.0 拆分時抽出來的，單欄、雙欄與歷史紀錄共用。
  - 歷史詳細頁的內容抽成 `HistoryDetailBody`：手機上包成獨立的一頁，平板上放進右欄。
- **重排時保留狀態**：輸入框的內容與生成狀態都放在結果頁的 State。寬度跨過門檻重排（例如分割畫面時拉動）時，還沒送出的文字不會消失。
- **右欄的資料同步**：在右欄繼續追問、回來後，右欄會重新讀取紀錄，並通知列表更新問答數。在右欄刪除後，回到未選取的狀態。
- **沒有紀錄時**：不分欄，沿用原本的空白說明。

### 4.3 驗證

1. widget 測試（`test/two_pane_test.dart`）：
   - 寬 1000 dp 時是雙欄，輸入框在右欄底部；寬 400 dp 時問答在照片下方。
   - 寬度切換後，輸入框的文字還在。
   - 歷史雙欄的選取、刪除、續問後問答數更新。
   - 窄螢幕點一筆紀錄時，仍是開新的一頁。
2. 平板實機：0.11.0 直接覆蓋安裝 0.12.0。桌面圖示、啟動畫面、首頁正常；結果頁與歷史紀錄在直放與橫放、淺色與深色下都已截圖，由使用者確認觀感。

## 5. 結論與限制

1. App 圖示、啟動畫面、首頁與主題色統一為同一組品牌色，文字對比全部達 WCAG AA。
2. 平板上結果頁與歷史紀錄改為雙欄，手機的版面不變。

限制：

- 只在一台平板上實機確認；手機單欄的版面只用 widget 測試確認，組員手機的實測排在 App 1.0 回歸測試。
- `flutter_launcher_icons` 0.13.1 不支援 Android 13 的主題圖示（單色），這次沒有做。
- 直放時結果頁左欄只有約 390 dp，測試數據卡的文字換行較多。

本報告未涵蓋：

- **實測數據**：依章節職責界線見〈系統測試與評估〉
- **iOS 的圖示外觀**：素材已產生，但 iOS 版尚未建置
