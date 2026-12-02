# v13 報告：最終交付與 09-15 週會決議

| | |
| --- | --- |
| 日期 | 2026-09-15（週二下午進度會議） |
| 狀態 | **影像辨識模型線結案**：模型部分停止開發，最終交付 **v13 模型 ＋ v5.7 資料集** |
| 會前文件 | [v12.3_report_weekly_progress.md](v12.3_report_weekly_progress.md)、[v12.3_report_oral_presentation.md](v12.3_report_oral_presentation.md) |
| 交付數字的逐類細節與研究限制 | [v5.7_report_delivery_and_limitations.md](v5.7_report_delivery_and_limitations.md) |

---

## 1. 週會決議

| 會前待決事項（口頭簡報 §3、週報 §7.1） | 決議 |
| --- | --- |
| 剩下的時間要不要繼續追模型精度？ | **模型部分停止開發** |
| App 要不要依裝置等級開放即時辨識？ | **本期不做，「即時辨識」納入未來功能** |
| 交付基準 | **最終交付版本為 v13 模型、v5.7 資料集** |
| 拍照模式可以接受多久出結果？ | 週會結果未涉及，仍待定（§5） |

---

## 2. 最終交付清單

### 2.1 模型 v13

| 項目 | 內容 |
| --- | --- |
| 代號 | **v13** ＝ run `v5.7_v11_5`（v11.5 訓練碼 ＋ v5.7 資料集）。代號只當別名，run 名與訓練輸出不改（由來見週報 §5.2） |
| 權重 | `Train Code/v11.5/Train_output/extracted/runs/detect/v5.7_v11_5/weights/last.pt` |
| 大小 | 5,589,883 bytes（5.59 MB） |
| SHA-256 | `8d6a2fd928d9544e9b24dc5aff73ddd3a7336199ccb3de0be7bf817268e6825d` |
| 架構 | 官方 `yolo26-p2`，scale `n`，`end2end=True`（NMS-free），2,518,088 個參數，無自訂模組 |
| 類別 | 9 類，id 0–8 依序為 `Oily_Spot`、`Canker`、`Sooty_Mold`、`Black_Spot`、`Scale_Insect`、`Citrus_Leaf_Miner`、`Thrips`、`Aphid`、`Thrips_Damage`（權重檔內的 `names` 與資料集 `data.yaml` 逐項相同） |
| 訓練 | 預訓練 `yolo26n.pt`、MuSGD、imgsz 640、batch 20、固定 70 輪、`patience=0`、seed 0；報 `last.pt` |
| 環境 | `ultralytics==8.4.121`（權重檔內記錄的版本相同） |
| 訓練 notebook | `Train Code/v11.5/train_v5_7_base.ipynb` |
| 評估包 | `Train Code/v11.5/Train_output/extracted/eval/v5.7_v11_5/`（四次評估、混淆矩陣、`summary.json`） |

### 2.2 指標（`last.pt`）

| 指標 | valid（401 張） | test（401 張） |
| --- | ---: | ---: |
| mAP50 | 0.82575 | **0.86118** |
| mAP50-95 | 0.62637 | 0.64113 |
| Precision | 0.85242 | 0.90923 |
| Recall | 0.82117 | 0.81247 |
| Detection Jaccard | — | 0.72737（TP 675 / FP 118 / FN 135） |

- 九類 pooled ±2SE 全部 ≤ 0.10（最差 `Citrus_Leaf_Miner` 0.099）；逐類 AP50 見交付文件 §1.2
- 標註未變動的八類平均 pooled AP50：**0.85082**（v11.5 為 0.85268）

> **引用 0.861 時必須同時說**：交付模型 v13 在 v5.7 資料集（新的標註約定）上，九類 test mAP50 為 0.861；
> 此數字與 v5.6 資料集以前不可比，因為 `Thrips_Damage` 換了框定義；在標註未變動的八類上，v13 與 v11.5 的表現相同。

### 2.3 資料集 v5.7

| 項目 | 內容 |
| --- | --- |
| 壓縮檔 | `Datasets/3_最終輸出/Datasets_YOLO26_v5.7.zip`（未進版控） |
| 大小 | 4,516,520,072 bytes（4.52 GB） |
| SHA-256 | `f71cd2ca379f3209cd93e909242ace073dd66d431076b8f741e53634f51fe52c` |
| 影像（train / valid / test） | 7,264 / 401 / 401 |
| 標註框（train / valid / test） | 18,046 / 863 / 812 |
| 與 v5.6 的差異 | 只有 `Thrips_Damage` 的 208 張依「一張葉子一個框」重標（245 → 215 框），其餘八類逐位元相同 |
| 洩漏 | 全類別跨 split 近重複 0 組 |
| 建置與驗收 | [v5.7_results_dataset_analysis_and_acceptance.md](v5.7_results_dataset_analysis_and_acceptance.md)；`tools/build_dataset_v5_7.py`、`tools/verify_dataset_v5_7.py` |

### 2.4 不交付

- **v13 外部影像臂**（run `v5.7ext_v11_5`、`Datasets_YOLO26_v5.7_ext.zip`）：判準未通過，保留供查核
- **`Benchmark/Model/` 底下的 TFLite 檔**：全部由 v11.5（v5.6 資料集）權重匯出，不是 v13

> **2026-09-23 補註**：v13 已匯出 TFLite `fp32@640`／`fp32@320`／`w8a32@640` 與 ONNX 640／320（`Benchmark/Model/v13__*`），
> v5.7 test mAP50 分別為 0.85702／0.78974／0.85412（ONNX 與同解析度的 fp32 TFLite 同分），逐框驗收全部通過；
> 上面那條「全部由 v11.5 匯出」現在只對 `last__*` 成立。給 App 端的三種格式放在 [`weight/best/v13/`](../weight/best/v13/README.md)。
> 匯出檔的 0.857 低於 `.pt` 的 0.861 不是轉檔損失：`.pt` 評估預設用矩形輸入，匯出檔固定為 640×640 正方形；輸入相同時三者輸出逐位相同。
> **App 端看到的精度以 0.857 為準。**

---

## 3. 模型部分停止開發

**依據**：模型端連續四輪、十一種改動全部無效（v9 六臂消融、v10／v11／v11.5、v12s）；
資料端的外部影像無效（CLM +0.021，與沒加資料的類別移動幅度相同），重標只修正了量尺（八類平均 −0.002）。
每一項的判準與實測數字見 [general_reference_rejected_directions.md](general_reference_rejected_directions.md)。

**代表的意思**：不再開新的訓練實驗或資料集版本；v13 與 v5.7 即為定版。

**記錄在案、不執行的兩條路**（重開模型開發時的起點）：

1. 量 `Scale_Insect` 的框一致性——最弱的一類（pooled 0.632），valid／test 差距在同一份資料上於 0.040 至 0.174 之間跳動；兩人各標 20 張，各約半小時
2. 補拍同域照片——v11 計畫書估算 B 級目標需 353 張

研究限制沿用 [v5.7_report_delivery_and_limitations.md](v5.7_report_delivery_and_limitations.md) §3。

---

## 4. 即時辨識：納入未來功能

### 4.1 目前已知（全部為 v11.5 權重的匯出檔、CPU-only）

| 裝置 | 結論 | 依據 |
| --- | --- | --- |
| Snapdragon 662（OPPO CPH2641） | 不成立：延遲與精度沒有重疊的解析度 | [v12.2_results_realtime_threshold_phase1.md](v12.2_results_realtime_threshold_phase1.md) |
| 天璣 8300 平板（Lenovo TB373FU） | `fp32@320` 成立（連續跑 38.4 FPS）；`fp32@416` e2e0 與 `fp32@512` 連續跑未過 | [v12.3_results_realtime_threshold_dimensity8300.md](v12.3_results_realtime_threshold_dimensity8300.md) |
| Snapdragon 8 Gen 2 手機（ASUS Zenfone 10） | `fp32@320` 成立（連續跑 29.8 FPS）；`fp32@416` 連續跑未過 | [v12.3_results_realtime_threshold_snapdragon8gen2.md](v12.3_results_realtime_threshold_snapdragon8gen2.md) |
| 中階裝置 | 未量 | — |

三台並列與 GPU／NNAPI 見 [v12.3_results_three_platform_benchmark.md](v12.3_results_three_platform_benchmark.md)。

### 4.2 重開時要先做的事

1. **以 v13 重新匯出並重評精度。** 匯出前先把 `last.pt` 複製成 `v13.pt`：`tools/export_tflite.py` 以權重檔名命名輸出，
   直接匯出會覆蓋 `Benchmark/Model/` 現有的 `last__*` 檔與 `last__export_report.json`
2. **精度門檻依 v5.7 標註重新推導。** v12.2 的 0.764 是從 v5.6 標註下的 `fp32@320` 推出，不能拿 v13 的數字直接去對
3. **沿用持續負載條件 S**（連續 10 段、每段約 30 秒，最後 3 段每段 ≤ 40 ms），並先登記再量
4. 「GPU ＋ end2end 關 ＋ 640」（高階機約 31 ms）若要列為候選，另開登記，連同持續負載與後處理成本一起量
5. 決定裝置分級方式，以及 662 與高階機之間中階裝置的界線

---

## 5. 仍待處理（不屬模型開發）

| 項目 | 狀態 |
| --- | --- |
| 拍照模式的延遲上限與匯出組合 | 未定。定案後以 v13 匯出單一組合（`fp32@320`、`fp32@640`、`w8a32@640` 擇一）並重評精度，同樣要先複製成 `v13.pt`（2026-09-23：三個候選都已匯出並重評，見 §2.4 補註；延遲上限仍未定） |
| 工具包 `Citrus_Pest_and_Disease_Tools` 的 `classMap.js` | 其文件註明 `Thrips_Damage` 的大小寫尚未以 v5.7 checkpoint 確認；v13 權重檔內為 `Thrips_Damage`（id 8） |
| 報告庫 `OneLeaf-dx/report` | `SUMMARY.md` 與 2026-09-13 週報仍寫「App 是否依裝置等級開放即時辨識待團隊決定」；報告庫規範要求使用者逐篇指名後才能改正文 |
