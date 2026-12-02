<a id="english"></a>

**English** | [中文](#zh-tw)

# OneLeaf app test procedure

This guide is for people helping with testing; no programming knowledge is needed, just follow the steps. The whole test takes about **50–70 minutes**.

What you do: install the app on a phone, test the 11 leaf photos we provide one by one, try the history, and finally send back the results the app saved. We judge whether the answers are correct; you only follow the steps and note anything odd.

The version under test is **app 1.0.0** (delivery version). This is the full check before delivery: recognition, AI advice, history and follow-up questions, installation and update.

The app's interface is in Chinese; on-screen text is quoted below as 「Chinese」 (English meaning).

> ⚠️ **If you installed version 0.9.x or earlier, uninstall the old OneLeaf first** (from 0.10.0 the app uses the release signing key; installing over it shows "conflicts with an existing package" or "App not installed"). Uninstalling also deletes the history and any imported AI model on the phone. If you installed 0.10.0 or later, this is not needed; installing overwrites it.

---

## Preparation

### Files you will receive

The test lead puts them in the Google Drive folder "APP1.0.0" (test images in its "測試圖" (test images) folder).

| File | Size | Purpose |
| --- | --- | --- |
| `OneLeaf-1.0.0-with-model.apk` | about 600 MB | App installer **with the AI model included**; no separate model download |
| `OneLeaf-1.0.0.apk` | about 69 MB | Installer without the model, used only in step 7 (optional) |
| 11 test images (`01_…jpg` to `11_…jpg`) | 7.5 MB in total | Leaf photos for testing |

> ⚠️ If you send files with LINE, send them as "File", **not as "Photo"**. Photos are compressed, which makes the test inaccurate.

### Phone requirements

- An Android phone with Android 8.0 or later (any phone from recent years). iPhones cannot be used.
- At least **2 GB** of free space.
- Battery above 50%; testing while charging is best.
- Keep the screen on during the test, and do not switch to another app while the app is writing an answer.

---

## Step 1: download the files and uninstall the old version

1. On the phone, open the Drive folder from the test lead and download `OneLeaf-1.0.0-with-model.apk` and the 11 test images (they go to the "**Download**" folder).
   - In the Drive app: long-press one file, then tap the others to select several at once; then tap "⋮" at the top right → "Download".
2. If the phone has **OneLeaf** 0.9.x or earlier, or the older "flutter_application_1": long-press the home-screen icon → "Uninstall".

## Step 2: install the app and let it prepare the AI model

1. Open the phone's "Files" or "My Files" app (the name differs by brand), go to the "Download" folder and tap `OneLeaf-1.0.0-with-model.apk`.
2. If you see "For your security, your phone currently isn't allowed to install unknown apps from this source": tap "Settings", turn on "Allow from this source", then go back.
3. Tap "Install" (if 0.10.0 or later is installed, the button says "Update").
4. If Play Protect warns about an "unknown app": tap "More details" → "Install anyway". This is the project's app and is not in the store.
5. After installation, an icon with a **yellow citrus on a dark green background** appears. Open the app and **time it with the phone's stopwatch**: from tapping the icon until "語言模型" (language model) on the settings page shows 「已匯入」 (imported).
   - Tap **the gear at the top right of the home page** (settings) to see "語言模型"; while preparing it shows 「內建模型複製中 N%」 (copying built-in model N%).
   - About 2 seconds on our tablet and about 20 seconds on a Snapdragon 662 phone; older phones may take longer. Write the seconds in the record sheet.

## Step 3: turn on developer mode

Developer mode adds the "export" button that lets you send the results back to us.

1. On the settings page, find 「版本」 (version) under 「關於」 (about); it shows "1.0.0（28）".
2. **Tap "版本" 7 times in a row.** From the 3rd tap, the bottom shows 「再點 N 次即可開啟開發者模式」 (tap N more times to enable developer mode); after 7 taps it shows 「已開啟開發者模式」 (developer mode enabled).
3. If 「開發者選項」 (developer options) appears at the bottom of the settings page, it worked. **Do not change any parameter.** Go back to the home page.

## Step 4: test each photo

### Do this for every photo

1. On the home page, tap 「**從相簿選擇圖片**」 (choose image from album) and pick the photo (numbers in the table below).
   - If the test images do not show in the album, see "Problems" at the end.
2. The app first draws boxes on the photo and shows 「**最高信心度病徵：○○○**」 (highest-confidence symptom) below. Check whether the name matches "Expected" in the table.
3. 「分析與建議」 (analysis and advice) below starts writing an answer automatically (showing 「思考中…」, thinking…). Wait for it to finish.
   - When 「💡 點選下方主題，或直接輸入問題繼續諮詢：」 (tap a topic below or type a question to continue) appears, it has finished.
   - Each answer takes about 10 seconds to 1 minute; older phones take longer.
4. Tap the topic cards or type questions as listed under "What to do" in the table. Wait for each answer to finish before the next action.
5. When everything is done, scroll back up to the 「**測試數據（開發者模式）**」 (test data, developer mode) box and tap the **download icon ⤓** at its top right (export this result). When 「已匯出到 …」 (exported to …) pops up at the bottom, it is done.
   - While the app is still writing an answer, the button is grey and cannot be pressed.
6. Go back to the home page and move to the next photo.

### The 11 photos

| No. | Photo | Expected name | What to do (after the automatic answer finishes) |
| :---: | --- | --- | --- |
| 01 | <img src="images/01_Oily_Spot_00000.jpg" width="110"> | 油斑病 (oily spot) | Tap 「用藥要注意什麼」 (what to watch for with pesticides) |
| 02 | <img src="images/02_Canker_00000.jpg" width="110"> | 潰瘍病 (canker) | Tap 「用藥要注意什麼」, then **type two questions**: 「要用什麼藥？」 (which pesticide?) and 「採收前多久要停藥？」 (how long before harvest must spraying stop?) |
| 03 | <img src="images/03_Sooty_Mold_00000.jpg" width="110"> | 煤煙病 (sooty mold) | Tap 「用藥要注意什麼」 |
| 04 | <img src="images/04_Black_Spot_00000.jpg" width="110"> | 黑點病 (black spot / melanose) | Tap 「用藥要注意什麼」 (in the app this photo should be **landscape**, the same as the thumbnail on the left; if it shows as portrait, note it) |
| 05 | <img src="images/05_Scale_Insect_00000.jpg" width="110"> | 介殼蟲 (scale insects) | Tap 「用藥要注意什麼」 |
| 06 | <img src="images/06_Citrus_Leaf_Miner_00001.jpg" width="110"> | 潛葉蛾 (citrus leaf miner) | Tap 「用藥要注意什麼」 |
| 07 | <img src="images/07_Thrips_00000.jpg" width="110"> | 薊馬 (thrips) | Tap 「用藥要注意什麼」, then **type two questions**: 「要用什麼藥？」 and 「採收前多久要停藥？」 |
| 08 | <img src="images/08_Aphid_00000.jpg" width="110"> | 蚜蟲 (aphids) | Tap 「用藥要注意什麼」 |
| 09 | <img src="images/09_Thrips_Damage_00000.jpg" width="110"> | 薊馬葉害 (thrips leaf damage) | Tap 「用藥要注意什麼」 |
| 10 | <img src="images/10_Canker_00002.jpg" width="110"> | 潰瘍病 (canker) | Tap 「用藥要注意什麼」 (this photo is portrait) |
| 11 | <img src="images/11_Background_00000.jpg" width="110"> | 無明顯病徵 (no obvious symptom) | No automatic answer here; only fixed day-to-day management advice is shown. Tap 「日常栽培管理」 (day-to-day cultivation), and when it finishes tap 「平時怎麼預防」 (how to prevent it normally) |

To type a question: type in the input box at the bottom (showing 「請輸入您的問題…」, enter your question…), then tap the send arrow on the right.

### Glance at every answer

You do not need to judge whether the content is correct. If you see any of the following, write the photo number in the record sheet:

- Whether there **is** 「資料來源（N 筆，點一下複製網址）」 (sources, N items, tap to copy the URL) under the answer. Tapping it expands the list of sources.
- Whether the answer ends with 「（回答較長，已截到最後一個完整句子）」 (answer was long; cut at the last complete sentence).
- Garbled text ("�" or boxes), simplified Chinese, English, words that make no sense or have nothing to do with citrus, or the same sentence repeating.
- Whether the app crashed, or 「思考中…」 stayed for more than 3 minutes with no text.

## Step 5: history and follow-up questions

1. Back on the home page, tap 「**歷史紀錄**」 (history). The top shows 「共 11 筆」 (11 records; more if you tested before), each with a thumbnail, the disease name and the time.
2. Tap the 「**潰瘍病**」 (canker) filter at the top; only 02 and 10 should remain.
3. Tap **the 02 record** to open the photo, detection boxes and Q&A from that time. Tap 「**繼續追問**」 (continue asking):
   - The yellow note at the top says 「接續 ○○ 的紀錄」 (continuing the record of ○○), followed by the earlier Q&A.
   - Type 「**颱風過後要注意什麼？**」 (what to watch for after a typhoon?) and wait for the answer to finish.
   - Scroll up to the "test data" box and tap the **download icon ⤓** to export.
4. Go back to the history; the 02 record should have 1 more Q&A.
5. **Close the app completely and reopen it** (swipe it away from the recent apps list), then go to the history: the number of records is unchanged and the question you just asked is still in record 02.

## Step 6: send the results back

Each export creates a folder in the phone's "Download/OneLeaf" folder, named by date and time plus the photo number, e.g. `20261020-153000_02_Canker_00000`, containing the photo, `report.txt` and `result.json`.

1. In Google Drive open "APP1.0.0" → 「**回報結果**」 (results), tap "+" → "Folder" and create a folder named after **you**.
2. Open "Files" → "Download" → "OneLeaf".
3. **Upload the exported folders directly** into your folder. Uploading the whole OneLeaf folder is also fine.
   - If the phone cannot upload folders: long-press the OneLeaf folder → "Compress" and upload the archive; or connect to a computer and drag the OneLeaf folder onto the Drive web page.
4. Take a photo of the record sheet (below) and put it in the same folder.

The exported files contain only the phone model, the time taken by each step, the AI's answers and the test photo; they do **not** contain your personal data or other photos on the phone.

## Step 7 (optional): update installation

If you have time, try updating with the other installer:

1. Download `OneLeaf-1.0.0.apk` (no model) and tap it to install. The button says "Update"; **do not uninstall first**.
2. Open the app: the number of history records is unchanged; "語言模型" on the settings page still says 「已匯入」 (imported); pick a photo and the AI writes an answer as usual.
3. Write the result in the record sheet.

---

## Record sheet

| No. | Name shown by the app | Same as expected? | Has "sources"? | Answer cut off? | Other oddities |
| :---: | --- | :---: | :---: | :---: | --- |
| 01 | | | | | |
| 02 | | | | | |
| 03 | | | | | |
| 04 | | | | | |
| 05 | | | | | |
| 06 | | | | | |
| 07 | | | | | |
| 08 | | | | | |
| 09 | | | | | |
| 10 | | | | | |
| 11 | | | | | |

| Item | Result |
| --- | --- |
| Step 2: seconds from opening the app to "imported" | |
| Step 5: records left after the canker filter; was the follow-up written back; still there after reopening? | |
| Step 7 (optional): are the records and the model kept after updating? | |

Phone brand and model: ________　Test date: ________

---

## Problems

| Situation | What to do |
| --- | --- |
| Tapping the APK shows "App not installed" or "conflicts with an existing package" | OneLeaf 0.9.x or earlier is still on the phone; uninstall it first (step 1). If it still fails, the phone may be too old (before Android 8.0 or 32-bit); tell the test lead the phone model |
| The test images are not in the album | Look for a "Download" album in the photo picker; if still missing, open the image in "Files" and choose "Save to album" or "Share → Gallery" |
| It keeps showing 「第一次使用，正在準備內建的 AI 模型」 (first use, preparing the built-in AI model) or 「正在準備離線 AI 模型…」 (preparing the offline AI model…) | Wait 2 minutes; after 5 minutes, close the app completely, reopen it and note it in the record sheet |
| The settings page shows 「儲存空間不足」 (insufficient storage) | Free up more than 2 GB, then close and reopen the app completely |
| The answer stays at 「思考中…」 | Wait 3 minutes; if nothing appears, go back, choose the same photo again and note the number in the record sheet |
| The 「測試數據（開發者模式）」 box is missing | Developer mode is not on; go back to step 3 |
| No folder in Download/OneLeaf | Phones with Android 10 or earlier save to "Android/data/tw.oneleaf.app/files/OneLeaf" |
| The app crashes | Reopen the app and continue with the next photo; note which photo and which step in the record sheet |

---

## For the test lead

**Preparing the test package**
- APKs: the two attachments `OneLeaf-1.0.0-with-model.apk` and `OneLeaf-1.0.0.apk` of GitHub release [`app-v1.0.0`](https://github.com/OneLeaf-dx/APP/releases/tag/app-v1.0.0) (SHA-256 in the release notes). Both are signed with the release key (certificate SHA-256 `01d96635…e8db4c64`).
- Test images: the 11 images in this folder's [`images/`](images/) (in the close-out snapshot they are in restricted Google Drive; see [`images_README.md`](images_README.md)).
  - They are byte-identical to the originals in the detection repository's `Datasets/2_處理與切分/v5.7/test/images`, picked by [`tools/device_samples/pick_test_samples.py`](../tools/device_samples/pick_test_samples.py); the expected PC results are in [`expected.json`](../tools/device_samples/expected.json).
  - 04 carries EXIF orientation 6 and 10 is portrait. So the files must reach testers unchanged, never through a channel that compresses or rotates them (such as LINE's photo sending).
- Put in Google Drive 「🍊柑橘病蟲害專題／APP測試／APP1.0.0」: both APKs and the 「測試圖」 folder, and create a 「回報結果」 subfolder. Testers need edit access to 「回報結果」. The APK without the model is used only in step 7, so no separate model file is needed.
- Most testers have no access to this private repo; give them the mobile version, the OneLeaf test guide (non-public page). The page is not public by default; share it with testers from the page's Share menu first.

**After collecting the results** (run by a developer on a computer)
- Download each tester's folder from Google Drive and extract it to `D:\Downloads\APP<version>test\<name>\`. Some zips record folders as 0-byte files; in that case extract with Python's `zipfile`.
- Some phones' galleries rename photos to numbered file names (e.g. `1000006256.png`). `compare_exports.py` recognizes which photo it is from the image content; for exports after a follow-up (step 5) the photo is the app's downscaled copy, so if it cannot be recognized, match it by the folder time.

```bash
python tools/device_samples/compare_exports.py <extracted OneLeaf folder>
```
```bash
python tools/sft/score_exports.py <extracted folder> -o 手機回答評分.xlsx
```

**What to check for 1.0.0**
- Recognition: the top class of all 11 photos matches `expected.json`.
- Answers: the share of directly usable answers is on par with 0.8.9 (84% on the same phones), with no new serious errors; a known weakness is that 03 sooty mold, "what to watch for with pesticides", may say a pesticide should be used (see "Known issues and limitations" in the main README).
- Seconds to prepare the model on first launch (first measurement on a mid-range phone).
- History: filtering, follow-ups written back to the same record, kept after reopening; the `result.json` of an export after a follow-up has `resumedWith`, and `conversation` has one more turn than before.
- Update installation (step 7): records and model are kept.

What to check for 0.8.9 and earlier (model comparison, knowledge base) is in the git history of this file.

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# OneLeaf App 測試流程

這份說明給幫忙測試的人看，不需要懂程式，照著做就可以。整個測試大約 **50～70 分鐘**。

你要做的事：在手機上裝好 App，用我們給的 11 張葉片照片逐張測試，再試一下歷史紀錄，最後把 App 存下來的結果傳回給我們。回答內容對不對由我們判斷，你只要照步驟操作，看到奇怪的地方記下來就好。

目前要測的是 **App 1.0.0**（交付版）。這次是正式交付前的全面檢查：辨識、AI 建議、歷史紀錄與繼續追問、安裝與更新。

> ⚠️ **裝過 0.9.x 以前版本的人，要先解除安裝舊的 OneLeaf**（0.10.0 起改用正式簽章，直接安裝會顯示「與現有套件衝突」或「應用程式未安裝」）。解除安裝會一起刪除手機上的歷史紀錄與匯入的 AI 模型。裝過 0.10.0 以後的版本就不用，直接安裝會覆蓋。

---

## 準備

### 你會拿到的檔案

由測試負責人放在 Google 雲端硬碟的「APP1.0.0」資料夾（測試圖在裡面的「測試圖」資料夾）。

| 檔案 | 大小 | 用途 |
| --- | --- | --- |
| `OneLeaf-1.0.0-with-model.apk` | 約 600 MB | App 安裝檔，**已經內含 AI 模型**，不用另外下載模型 |
| `OneLeaf-1.0.0.apk` | 約 69 MB | 不含模型的安裝檔，只在第 7 步（選做）用到 |
| 11 張測試圖（`01_…jpg` 到 `11_…jpg`） | 共 7.5 MB | 測試用的葉片照片 |

> ⚠️ 如果改用 LINE 傳檔，請用「檔案」傳，**不要用「照片」傳**。用照片傳會被壓縮，測試結果就不準了。

### 手機需求

- Android 手機，Android 8.0 以上（近幾年的手機都可以）。iPhone 不能用。
- 剩餘空間至少 **2 GB**。
- 電量 50% 以上，最好邊充電邊測。
- 測試時保持螢幕亮著，App 在寫回答時不要切到別的 App。

---

## 第 1 步：下載檔案、解除安裝舊版

1. 在手機上打開負責人給的雲端硬碟資料夾，把 `OneLeaf-1.0.0-with-model.apk` 與 11 張測試圖下載到手機（會在「**下載**」資料夾）。
   - 用雲端硬碟 App 時：長按一個檔案，再點選其他檔案，就能一次選好幾個；然後點右上角「⋮」→「下載」。
2. 手機上如果有 0.9.x 以前的 **OneLeaf**，或更舊的「flutter_application_1」：長按桌面圖示 →「解除安裝」。

## 第 2 步：安裝 App、等它準備 AI 模型

1. 打開手機的「檔案管理」或「我的檔案」（不同品牌名稱不一樣），進入「下載」資料夾，點 `OneLeaf-1.0.0-with-model.apk`。
2. 如果出現「基於安全考量，你的手機目前禁止安裝這個來源的不明應用程式」：點「設定」，打開「允許這個來源的應用程式」，再按返回。
3. 點「安裝」（裝過 0.10.0 以後的版本時按鈕會寫「更新」）。
4. 如果跳出 Play 安全防護的「未知的應用程式」警告：點「更多詳細資料」→「仍要安裝」。這是專題的 App，沒有上架商店。
5. 安裝完成後，桌面會出現**深綠底、黃色柑橘**的圖示。打開 App，**用手機的碼錶計時**：從點圖示開始，到設定頁的「語言模型」顯示「已匯入」為止。
   - 點首頁**右上角的齒輪**（設定）就能看到「語言模型」；準備中會顯示「內建模型複製中 N%」。
   - 平板實測約 2 秒，Snapdragon 662 的手機約 20 秒；更舊的手機可能更久。請把秒數寫在記錄表。

## 第 3 步：開啟開發者模式

開了開發者模式，App 才會出現「匯出」按鈕，讓你把結果傳回給我們。

1. 在設定頁找到「關於」下面的「**版本**」（下面寫著「1.0.0（28）」）。
2. 在「版本」上**連續點 7 下**。點到第 3 下起，下方會顯示「再點 N 次即可開啟開發者模式」；點滿 7 下後會顯示「已開啟開發者模式」。
3. 設定頁最下面多出「開發者選項」就成功了。**參數都不要改**。按返回回到首頁。

## 第 4 步：逐張測試

### 每一張照片都照這個流程

1. 在首頁點「**從相簿選擇圖片**」，選照片（照片編號見下面的表）。
   - 相簿裡看不到測試圖時，請看最後的「遇到問題」。
2. App 會先在照片上畫框，下方顯示「**最高信心度病徵：○○○**」。看看病名和下表的「預期」一不一樣。
3. 下方的「分析與建議」會自動開始寫回答（顯示「思考中…」）。等它寫完。
   - 下面出現「💡 點選下方主題，或直接輸入問題繼續諮詢：」，就表示寫完了。
   - 每則回答大約 10 秒到 1 分鐘，舊手機會比較久。
4. 依下表的「要做的事」點主題卡片，或打字發問。每次都要等回答寫完，再做下一件事。
5. 全部做完後，捲回上面的「**測試數據（開發者模式）**」框，點右上角的**下載圖示 ⤓**（匯出本次結果）。下方跳出「已匯出到 …」就好了。
   - App 還在寫回答時，這個按鈕是灰色的，按不下去。
6. 按返回回到首頁，換下一張。

### 11 張照片

| 編號 | 照片 | 預期病名 | 要做的事（自動回答寫完之後） |
| :---: | --- | --- | --- |
| 01 | <img src="images/01_Oily_Spot_00000.jpg" width="110"> | 油斑病 | 點「用藥要注意什麼」 |
| 02 | <img src="images/02_Canker_00000.jpg" width="110"> | 潰瘍病 | 點「用藥要注意什麼」，然後**打字問兩題**：「要用什麼藥？」「採收前多久要停藥？」 |
| 03 | <img src="images/03_Sooty_Mold_00000.jpg" width="110"> | 煤煙病 | 點「用藥要注意什麼」 |
| 04 | <img src="images/04_Black_Spot_00000.jpg" width="110"> | 黑點病 | 點「用藥要注意什麼」（這張在 App 裡應該是**橫的**，方向和左邊的縮圖一樣；如果變成直的，請記下來） |
| 05 | <img src="images/05_Scale_Insect_00000.jpg" width="110"> | 介殼蟲 | 點「用藥要注意什麼」 |
| 06 | <img src="images/06_Citrus_Leaf_Miner_00001.jpg" width="110"> | 潛葉蛾 | 點「用藥要注意什麼」 |
| 07 | <img src="images/07_Thrips_00000.jpg" width="110"> | 薊馬 | 點「用藥要注意什麼」，然後**打字問兩題**：「要用什麼藥？」「採收前多久要停藥？」 |
| 08 | <img src="images/08_Aphid_00000.jpg" width="110"> | 蚜蟲 | 點「用藥要注意什麼」 |
| 09 | <img src="images/09_Thrips_Damage_00000.jpg" width="110"> | 薊馬葉害 | 點「用藥要注意什麼」 |
| 10 | <img src="images/10_Canker_00002.jpg" width="110"> | 潰瘍病 | 點「用藥要注意什麼」（這張是直的） |
| 11 | <img src="images/11_Background_00000.jpg" width="110"> | 無明顯病徵 | 這張不會自動寫回答，只會顯示固定的日常管理建議。直接點「日常栽培管理」，寫完再點「平時怎麼預防」 |

打字發問：在最下面的輸入框（寫著「請輸入您的問題…」）打字，再按右邊的送出箭頭。

### 每則回答順便看一下

不用判斷內容對不對，看到下面這些情況，就在記錄表寫下編號：

- 回答下方**有沒有**「資料來源（N 筆，點一下複製網址）」。點一下會展開來源清單。
- 回答最後**有沒有**出現「（回答較長，已截到最後一個完整句子）」。
- 有沒有亂碼（「�」或方塊）、簡體字、英文、看不懂或跟柑橘無關的詞，或同一句一直重複。
- App 有沒有閃退，或「思考中…」超過 3 分鐘都沒有字。

## 第 5 步：歷史紀錄與繼續追問

1. 回到首頁，點「**歷史紀錄**」。上方寫「共 11 筆」（之前測過的話會更多），每筆有照片縮圖、病名與時間。
2. 點上方的「**潰瘍病**」篩選，應該只剩 02 和 10 兩筆。
3. 點 **02 那一筆**，會打開當時的照片、偵測框與問答。按「**繼續追問**」：
   - 上方黃色的提示寫著「接續 ○○ 的紀錄」，下面是剛才的問答。
   - 打字問「**颱風過後要注意什麼？**」，等回答寫完。
   - 捲到上面的「測試數據」框，按**下載圖示 ⤓** 匯出。
4. 按返回回到歷史紀錄，02 那一筆的問答數要多 1 則。
5. **完全關掉 App 再打開**（從最近使用的 App 清單滑掉），回到歷史紀錄：筆數不變，02 那一筆剛才問的問題還在。

## 第 6 步：把結果傳回來

每點一次匯出，App 就會在手機的「下載／OneLeaf」資料夾建立一個匯出資料夾，名稱是日期時間加照片編號，例如 `20261020-153000_02_Canker_00000`，裡面有照片、`report.txt` 和 `result.json`。

1. 在雲端硬碟打開「APP1.0.0」→「**回報結果**」，點「＋」→「資料夾」，新增一個用**你的名字**命名的資料夾。
2. 打開「檔案管理」→「下載」（Download）→「OneLeaf」。
3. **直接把匯出的資料夾上傳**到你名字的資料夾。整個 OneLeaf 資料夾一起傳也可以。
   - 手機上傳不了資料夾時：長按 OneLeaf 資料夾 →「壓縮」，上傳壓縮檔；或接電腦，把 OneLeaf 資料夾拖到雲端硬碟網頁。
4. 記錄表（下面）拍照，放進同一個資料夾。

匯出的檔案只有手機型號、每一步花的時間、AI 的回答和那張測試照片，**不含**你的個人資料或手機裡的其他照片。

## 第 7 步（選做）：更新安裝

有時間的話，試一下用另一個安裝檔更新：

1. 下載 `OneLeaf-1.0.0.apk`（不含模型），直接點它安裝。按鈕會寫「更新」，**不要先解除安裝**。
2. 打開 App：歷史紀錄的筆數不變；設定頁的「語言模型」仍然是「已匯入」；選一張照片，AI 照常寫回答。
3. 在記錄表寫下結果。

---

## 記錄表

| 編號 | App 顯示的病名 | 和預期一樣？ | 有「資料來源」？ | 回答有被截斷？ | 其他奇怪的地方 |
| :---: | --- | :---: | :---: | :---: | --- |
| 01 | | | | | |
| 02 | | | | | |
| 03 | | | | | |
| 04 | | | | | |
| 05 | | | | | |
| 06 | | | | | |
| 07 | | | | | |
| 08 | | | | | |
| 09 | | | | | |
| 10 | | | | | |
| 11 | | | | | |

| 項目 | 結果 |
| --- | --- |
| 第 2 步：打開 App 到「已匯入」花了幾秒 | |
| 第 5 步：篩選「潰瘍病」剩幾筆、繼續追問有沒有寫回、重開後還在嗎 | |
| 第 7 步（選做）：更新後紀錄與模型都還在嗎 | |

手機品牌與型號：＿＿＿＿＿＿＿＿　測試日期：＿＿＿＿＿＿＿＿

---

## 遇到問題

| 狀況 | 怎麼辦 |
| --- | --- |
| 點 APK 後顯示「應用程式未安裝」或「與現有套件衝突」 | 手機上還有 0.9.x 以前的 OneLeaf，先解除安裝再裝（第 1 步）。還是不行時，手機可能太舊（Android 8.0 以前或 32 位元），請告訴負責人手機型號 |
| 相簿裡找不到測試圖 | 在選照片的畫面找「下載」或 Download 相簿；還是沒有的話，在「檔案管理」裡點開那張圖，選「儲存到相簿」或「分享 → 相簿」 |
| 一直顯示「第一次使用，正在準備內建的 AI 模型」或「正在準備離線 AI 模型…」 | 等 2 分鐘；超過 5 分鐘就把 App 完全關掉再打開，並在記錄表寫下 |
| 設定頁顯示「儲存空間不足」 | 清出 2 GB 以上的空間，再把 App 完全關掉重開 |
| 回答一直停在「思考中…」 | 等 3 分鐘；還是沒有就按返回再選一次同一張照片，並在記錄表寫下編號 |
| 找不到「測試數據（開發者模式）」框 | 開發者模式沒開成功，回到第 3 步 |
| 下載／OneLeaf 裡沒有資料夾 | Android 10 以前的手機會存在「Android／data／tw.oneleaf.app／files／OneLeaf」 |
| App 閃退 | 重新打開 App 繼續測下一張，並在記錄表寫下是哪一張、做到哪一步 |

---

## 給測試負責人

**準備測試包**
- APK：GitHub release [`app-v1.0.0`](https://github.com/OneLeaf-dx/APP/releases/tag/app-v1.0.0) 的兩個附件 `OneLeaf-1.0.0-with-model.apk` 與 `OneLeaf-1.0.0.apk`（SHA-256 見 release 說明）。兩個都以正式金鑰簽章（憑證 SHA-256 `01d96635…e8db4c64`）。
- 測試圖：本資料夾的 [`images/`](images/)，共 11 張。
  - 它們和 detection 庫 `Datasets/2_處理與切分/v5.7/test/images` 的原檔逐位元相同，由 [`tools/device_samples/pick_test_samples.py`](../tools/device_samples/pick_test_samples.py) 挑出，電腦端預期結果在 [`expected.json`](../tools/device_samples/expected.json)。
  - 04 帶 EXIF 方向 6，10 是直拍。所以檔案要原封不動給測試者，不能經過會壓縮或轉正的管道（例如 LINE 的照片傳送）。
- 放在雲端硬碟「🍊柑橘病蟲害專題／APP測試／APP1.0.0」：兩個 APK、「測試圖」資料夾，另建「回報結果」子資料夾。測試者要有「回報結果」的編輯權限。不含模型的 APK 只在第 7 步用到，不用另外給模型檔。
- 測試者大多沒有這個私有 repo 的權限，可以改給手機版說明 OneLeaf 測試指南（非公開頁面）。這個頁面預設不公開，要先從頁面的 Share 選單分享給測試者。

**收回結果之後**（開發者在電腦上執行）
- 從雲端硬碟下載每位測試者的資料夾，解壓到 `D:\Downloads\APP<版本>test\<姓名>\`。有的 zip 會把資料夾記成 0 bytes 的檔案，這時用 Python 的 `zipfile` 解壓。
- 有些手機的相簿會把照片換成編號檔名（例如 `1000006256.png`）。`compare_exports.py` 會用照片內容自動認回是哪一張；續問後的匯出（第 5 步）照片是 App 存的縮小版，認不回來時照資料夾時間對應。

```bash
python tools/device_samples/compare_exports.py <解壓後的 OneLeaf 資料夾>
```
```bash
python tools/sft/score_exports.py <解壓後的資料夾> -o 手機回答評分.xlsx
```

**1.0.0 要看的重點**
- 辨識：11 張的最高類別都和 `expected.json` 相同。
- 回答：可直接用的比例和 0.8.9（同一批手機 84%）相當，不能出現新的嚴重錯誤；已知弱點是 03 煤煙病「用藥要注意什麼」可能寫成要用農藥（見主 README 的「已知問題與限制」）。
- 第一次啟動準備模型的秒數（中階手機第一次實測）。
- 歷史紀錄：篩選、繼續追問寫回同一筆、重開後還在；續問後的匯出 `result.json` 有 `resumedWith`，`conversation` 比原本多 1 輪。
- 更新安裝（第 7 步）：紀錄與模型保留。

0.8.9 以前要看的重點（模型比較、知識庫）見這份檔案的 git 紀錄。
