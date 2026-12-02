<a id="english"></a>

**English** | [中文](#zh-tw)

# Archived documents

**Archived does not mean deleted.** The content of these documents is not wrong in itself; what is wrong is comparing their numbers with the current project.
Each one still has a real use, written below document by document.

Rule for what counts as current: content about the **v10 / v11 training versions and the v5.5 / v5.6 datasets** is current;
everything else is archived.

---

## 1. The v5r / v9 period (2026-08 to 09-04)

These seven documents have been **merged into one summary**:
[../v9_report_technical_summary_before_v10.md](../v9_report_technical_summary_before_v10.md).
Read that one first; come back here only when you need the process, the raw data or a derivation that was later overturned.

| File | What it is | What it is still useful for |
| --- | --- | --- |
| [v9_report_final_technical_evaluation.md](v9_report_final_technical_evaluation.md) | The formal v9 delivery report, eight chapters | **Format template for delivery documents**; original source of the per-class metrics and hyperparameters |
| [v9_log_experiment_cleanup_six_arm_ablation.md](v9_log_experiment_cleanup_six_arm_ablation.md) | 1,140-line complete engineering log: code review → six-arm design → per-arm results → three long runs | The only source for re-checking "how a decision was made at the time"; the full investigation of the resume bug is also here |
| [v9_results_final_eval_valid_test.md](v9_results_final_eval_valid_test.md) | Complete data of the delivered weights on both splits | 8×8 confusion matrix, raw four-quadrant tables, conf sweep curves |
| [v9_report_weekly_progress.md](v9_report_weekly_progress.md) | The same results condensed for a live meeting, with four charts and a plain-language explanation | **Use this one directly for external presentations**; no rewrite needed |
| [v9_notes_p3_localization_and_test_flow.md](v9_notes_p3_localization_and_test_flow.md) | Redefinition of P3: overturns the "small object" attribution and gives three options and a four-arm test procedure | **The three bugs in Appendix A (EXIF orientation, polygons, [0,1] clamping)** — any tool that compares GT and predictions box by box will hit them |
| [v5r_notes_dataset_build_and_relabeling.md](v5r_notes_dataset_build_and_relabeling.md) | How `Datasets_YOLO26_v5r` was rebuilt from v5 | Derivation of ρ = −0.976; full argument for "why the `<20px` filter cannot be applied globally" |
| [v5r_log_near_duplicate_split_leakage_check.md](v5r_log_near_duplicate_split_leakage_check.md) | Full record of the leakage check, quantification and fix | **Pixel-level verification examples** of three leakage mechanisms (used to cross-check that the dHash judgement was not a coincidence) |

---

## 2. The v5 / v8 period (earlier)

| File | What it is | Why archived | What it is still useful for |
| --- | --- | --- | --- |
| [v8_report_training_evaluation.md](v8_report_training_evaluation.md) | Training evaluation report of `YOLO26n_P2_Citrus_MuSGD_v8` on `Datasets_YOLO26_v5` | Its numbers are not comparable with the current ones at all (see below) | ① **Format template** for the final technical report (six-chapter structure)<br>② The TN convention of the confusion matrix and four quadrants comes from its §4.2 |
| [v5_notes_dataset_build_summary.md](v5_notes_dataset_build_summary.md) | How `Datasets_YOLO26_v5` was built | v5 was replaced by v5r; all distribution numbers in it are for v5 | The methodology is still valid — "split first, then augment" and the naming rules are used all the way to v5.6 |
| [v5.5_log_antigravity_task_prompt.md](v5.5_log_antigravity_task_prompt.md) | Task prompt written when planning to outsource the v5.5 relabeling | **Never executed**; we did it ourselves instead | A prompt template for handing dataset work out again: it states constraints such as "classes may be judged only from folder names and the yaml" very completely |

---

## Why the v8 numbers cannot be compared

It is more than "a different ruler":

1. **Image leakage.** v5 and v5r were split independently; perceptual-hash matching shows that
   **44.5% of v5r valid images and 47.5% of v5r test images appear in the v5 training set**.
   Evaluating the v8 weights on v5r means scoring them on images they were trained on.
   **No v5r data exists that can evaluate v8 fairly.**
2. **The annotation convention changed.** v5r normalized the annotation scale of Thrips and Aphid
   (the side-length range fell from 24.7x / 26.0x to 9.1x / 9.4x); the box definition itself changed.
3. **A different way of picking the number.** The 82.08% quoted in the v8 report is the sampled maximum of a 50-epoch plateau (80.38% ± 0.69%),
   not an estimate of capability.

The only valid baseline in the current project is the retrained A0.
See [../v9_report_technical_summary_before_v10.md](../v9_report_technical_summary_before_v10.md) §8 for the full explanation.

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# 封存文件

**封存不是刪除。** 這裡的文件內容本身沒有錯，錯的是拿它們的數字去對照現行專案。
每一份都還有實際用途，下面逐份寫明。

現行文件的判斷標準：**v10 / v11 訓練版本，以及 v5.5 / v5.6 資料集**的內容屬於現行，
其餘一律封存。

---

## 一、v5r／v9 時期（2026-08 ～ 09-04）

這七份已經**併成一份總結**：
[../v9_report_technical_summary_before_v10.md](../v9_report_technical_summary_before_v10.md)。
先讀那一份；只有需要過程、原始數據或被推翻的推導時，才回來翻這裡。

| 檔案 | 是什麼 | 還能用在哪 |
| --- | --- | --- |
| [v9_report_final_technical_evaluation.md](v9_report_final_technical_evaluation.md) | v9 的正式交付報告，八章 | **交付文件的格式範本**；逐類指標與超參數的原始出處 |
| [v9_log_experiment_cleanup_six_arm_ablation.md](v9_log_experiment_cleanup_six_arm_ablation.md) | 1,140 行的完整工程紀錄：程式審查 → 六臂設計 → 逐臂結果 → 三次長跑 | 要複查「某個判定當初是怎麼下的」時的唯一出處；續跑 bug 的完整追查過程也在這裡 |
| [v9_results_final_eval_valid_test.md](v9_results_final_eval_valid_test.md) | 交付權重在兩個 split 上的完整數據 | 混淆矩陣 8×8、四象限原始表、conf 掃描曲線 |
| [v9_report_weekly_progress.md](v9_report_weekly_progress.md) | 同樣的成果，濃縮成會議現場展示的版本，含四張圖表與白話版說明 | **要對外簡報時直接用這一份**，不需要重寫 |
| [v9_notes_p3_localization_and_test_flow.md](v9_notes_p3_localization_and_test_flow.md) | P3 的重新定義：推翻「小目標」歸因，給出三套方案與四臂測試流程 | **附錄 A 的三個 bug（EXIF 方向、多邊形、[0,1] 夾取）**——任何要逐框比對 GT 與預測的工具都會踩到 |
| [v5r_notes_dataset_build_and_relabeling.md](v5r_notes_dataset_build_and_relabeling.md) | `Datasets_YOLO26_v5r` 怎麼從 v5 重建 | ρ = −0.976 的推導；「為什麼 `<20px` 過濾不可全域套用」的完整論證 |
| [v5r_log_near_duplicate_split_leakage_check.md](v5r_log_near_duplicate_split_leakage_check.md) | 洩漏的查驗、量化與修法全紀錄 | 三種洩漏機制的**像素級驗證範例**（用來交叉確認 dHash 的判斷不是巧合） |

---

## 二、v5／v8 時期（更早）

| 檔案 | 是什麼 | 為什麼封存 | 還能用在哪 |
| --- | --- | --- | --- |
| [v8_report_training_evaluation.md](v8_report_training_evaluation.md) | `YOLO26n_P2_Citrus_MuSGD_v8` 在 `Datasets_YOLO26_v5` 上的訓練評估報告 | 數字與現行完全不可比（見下） | ① 最終技術報告的**格式範本**（六章節結構）<br>② 混淆矩陣與四象限的 TN 約定沿用自其 §4.2 |
| [v5_notes_dataset_build_summary.md](v5_notes_dataset_build_summary.md) | `Datasets_YOLO26_v5` 的建置方法 | v5 已被 v5r 取代，內文分佈數字均為 v5 的 | 方法論仍然有效——「先切分後增強」與命名規則一路沿用到 v5.6 |
| [v5.5_log_antigravity_task_prompt.md](v5.5_log_antigravity_task_prompt.md) | 準備把 v5.5 的標註重整外包時寫的交辦提示 | **從未執行**，後來改為自己處理 | 要再把資料集工作交辦出去時的提示範本：它把「只能用資料夾名稱與 yaml 判斷類別」這類約束寫得很完整 |

---

## 為什麼 v8 的數字不能拿來比較

不只是「量尺不同」那麼簡單：

1. **影像洩漏。** v5 與 v5r 是各自獨立重新切分的，感知雜湊比對顯示
   **v5r 的 valid 有 44.5%、test 有 47.5% 的影像出現在 v5 的訓練集中**。
   拿 v8 的權重去驗 v5r，等於在它訓練過的影像上評分。
   **不存在一份能公平評估 v8 的 v5r 資料。**
2. **標註約定改變。** v5r 重整了 Thrips 與 Aphid 的標註尺度
   （邊長極差由 24.7x／26.0x 降至 9.1x／9.4x），框的定義本身變了。
3. **取法不同。** v8 報告引用的 82.08% 是 50 輪平台期（80.38% ± 0.69%）的抽樣最大值，
   不是能力估計。

現行專案唯一合法的對照基準是重訓的 A0。
完整說明見 [../v9_report_technical_summary_before_v10.md](../v9_report_technical_summary_before_v10.md) §8。
