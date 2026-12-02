# 資料集

## 組成

| 項目 | 內容 |
| --- | --- |
| 版本 | Datasets_YOLO26 v5.7（交付模型 v13 使用的 base 版本） |
| 來源 | 農業部提供之標註資料 |
| 類別 | 9 類：病害（煤煙病、黑點病、油斑病、潰瘍病）、害蟲（蚜蟲、薊馬、潛葉蛾、介殼蟲）、蟲害痕跡（薊馬葉害）；無健康葉類別 |
| 分割 | train 7,264／valid 401／test 401 張；標註框 18,046／863／812 個 |
| 格式 | YOLO（每張影像一個 `.txt`，類別與正規化框座標） |
| 封裝 | `Datasets_YOLO26_v5.7.zip`，4.5 GB，SHA-256 `f71cd2ca379f3209cd93e909242ace073dd66d431076b8f741e53634f51fe52c` |

## 取得方式

資料集未取得公開再散布的授權，因此不放在本儲存庫，存放於**限制存取**的雲端硬碟資料夾 `03_dataset_restricted/`。需要使用時，請透過雲端硬碟的「要求存取權」提出申請，並說明用途；核准與否由專題團隊依資料提供單位的規範決定。

同一資料夾另有 App 回歸測試使用的 11 張固定測試圖（`app_test_images/`，取自資料集），說明見 [`app/testing/images_README.md`](app/testing/images_README.md)。

## 相關程式

- 資料集整理、訓練與評估：[`detection/`](detection/)
- 資料集分析與驗證評估工具：[`tools/result-viewer/`](tools/result-viewer/)
