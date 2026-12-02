<a id="english"></a>

**English** | [中文](#zh-tw)

# Document index

## Naming format

```
{scope}_{type}_{topic}.md
```

| Field | Allowed values |
| --- | --- |
| Scope | `v5` · `v5r` · `v5.5` · `v5.6` · `v5.7` · `v8` · `v9` · `v10` · `v11` · `v11.5` · `v12` · `v12.1` · `v12.2` · `v12.3` · `v12s` · `v13` · `通用` (general) |
| Type | `報告` (report, for presentation) · `結果` (results, experimental data) · `計畫` (plan, what and why) · `記錄` (log, engineering process) · `說明` (notes, how to build) · `參考` (reference, definitions independent of versions) · `簡報` (slides, not `.md`) |

(The Chinese field values above are the original convention; in this close-out snapshot the file names were translated to English, e.g. `report`, `results`, `plan`, `notes`, `reference`, `general`.)

File names carry no date: documents keep being updated, and the date is in the header of the content.

The version number is a project-wide running number, not a "dataset + model scale" combination: `v5.x` are datasets; v10, v11, v11.5, v12s and v13 are training; v12, v12.1, v12.2 and v12.3 are deployment.
The training results of the delivered model **v13** (run `v5.7_v11_5`, v11.5 training code + v5.7 dataset) are in the documents prefixed `v5.7_`.

---

## Current documents

**Criterion**: versions after v10 (training: v10 · v11 · v11.5 · v12s · v13; deployment: v12 · v12.1 · v12.2 · v12.3) and the content of the v5.5 / v5.6 / v5.7 datasets are current.
Everything else is archived in [archive/](archive/) (**archiving is not deleting**; each document states what it is still useful for).

### Read these first

| File | Content |
| --- | --- |
| [v13_report_final_delivery_and_decisions.md](v13_report_final_delivery_and_decisions.md) | **Project status; read this first.** Decisions of the 09-15 weekly meeting: model development stops, real-time recognition becomes a future feature, final delivery is the v13 model + v5.7 dataset. Includes the delivery list (SHA-256 of weights and dataset, class order, training settings, metrics), what to do first if real-time recognition is reopened, and the three open items |
| [v5.7_report_delivery_and_limitations.md](v5.7_report_delivery_and_limitations.md) | **Delivery document (per-class numbers and research limitations of the final v13 delivery).** Which weights are delivered, per-class numbers, and **what must be said whenever these numbers are reported** (0.861 cannot be compared with 0.810); 14 research limitations in five groups (annotation / evaluation / data / deployment / method) |
| [general_reference_rejected_directions.md](general_reference_rejected_directions.md) | **The most durable output of this project.** Not "what we tried" but **"how we know it did not work"**: eleven model changes, 22 export parameter sets and four data techniques, each with its criterion and measured numbers at the time; plus three pitfalls that silently ruin results |
| [v5.6_plan_data_enhancement_without_new_photos.md](v5.6_plan_data_enhancement_without_new_photos.md) | **Evaluation of data techniques without new photos** (for project status see the v13 report). Full evaluation and decision on five techniques under the "no more photos" constraint; shows that the 353 new photos required by v11 are not necessary |
| [v9_report_technical_summary_before_v10.md](v9_report_technical_summary_before_v10.md) | **All results and lessons before v10**, merged from seven archived documents. Delivered numbers, annotation clean-up, leakage, six-arm ablation, convergence dynamics, P3 redefinition, three iron rules, pitfalls encountered |

### Datasets

| File | Content | When to read |
| --- | --- | --- |
| [v5.7_results_dataset_analysis_and_acceptance.md](v5.7_results_dataset_analysis_and_acceptance.md) | **Current dataset.** v5.6 + 208 `Thrips_Damage` images re-annotated under the new convention (245 → 215 boxes); base and ext arms, 92 gates each, all green; §4 records the silent `cv2.imread` failure on Chinese paths caught during building; §5 three known limitations | Before training on v5.7 or interpreting the new `Thrips_Damage` numbers |
| [v5.6_results_dataset_analysis_and_acceptance.md](v5.6_results_dataset_analysis_and_acceptance.md) | Composition, box sizes and distribution shift of v5.6, and **the actual results of the eight gates**; with two known limitations | Before training on v5.6 or interpreting its metrics |
| [v5.6_notes_manual_annotation_requirements.md](v5.6_notes_manual_annotation_requirements.md) | Technical specification of the three manual work packages A/B/C: class id remapping, image selection, criteria, return mechanism. **Teammates read the plain-language version** (`Datasets/1_原始影像/_人工標註待辦/*/說明書.md`) | Before handing out annotation work, or when processing returns |
| [v5.6_results_workpackage_a_label_consistency.md](v5.6_results_workpackage_a_label_consistency.md) | **Should `Thrips_Damage` stay?** Two annotators each labelled the same 20 images, registered criterion median IoU ≥ 0.85; round one **0.746, failed** → one registered retest with the convention changed to **one box per leaf**, round two **0.899, passed**. §4 diagnoses that the failure came only from "how many boxes", §9.2 shows its counterfactual prediction 0.886 agrees with the measurement. **Decision: keep the class, re-annotate all 208 images (v5.7)** | Before discussing whether to keep `Thrips_Damage`, re-annotating, or citing evidence of annotation noise |
| [v5.5_results_dataset_analysis.md](v5.5_results_dataset_analysis.md) | Composition and leakage acceptance of v5.5 | To compare the changes from v5.5 to v5.6 |

### Training

| File | Content | When to read |
| --- | --- | --- |
| [v12.3_report_oral_presentation.md](v12.3_report_oral_presentation.md) | **Used on stage at the 09-15 weekly meeting.** About 8 minutes: three numbers (inconsistent box counts 5 → 0 images / −0.002 / 38, 30, 16 FPS), seven issues (merged into five rows), two points worth expanding (why 0.861 is not progress, why continuous runs must be measured), three decisions to make on the spot, with prepared answers and full data on the delivered model and dataset | **Before presenting**, Tuesday afternoon progress meeting |
| [v12.3_簡報_口頭報告.pptx](v12.3_簡報_口頭報告.pptx) | **Slides shown at the 09-15 weekly meeting** (20 pages, style carried over from v12.1). Generated from the v12.3 oral script: three numbers, four lines, seven issues (five rows), why 0.861 is not progress (comparison chart), FPS on three devices and per-segment line charts of continuous runs, three decisions, next week; backup slides cover the specification and overall / per-class metrics of the delivered v13 model, composition of the v5.7 dataset, the three-device benchmark table, GPU / NNAPI, the criteria timeline and 15 common questions. Every page has speaker notes (timed, about 8 minutes in total). Generator `tools/build_deck_v12_3.js` | **Before presenting**, Tuesday afternoon progress meeting |
| [v12.3_report_weekly_progress.md](v12.3_report_weekly_progress.md) | **Detailed version of the latest weekly report (for the record).** Covers 2026-09-08 to early 09-15: real-time recognition changes from "not adopted" to "device-dependent" (holds at 320 on both the Dimensity 8300 tablet and the Snapdragon 8 Gen 2 phone; the next resolution fails continuous runs on both), **§2.5 three devices combined and 662 re-measured** (continuous-run slowdown is the reverse of chip speed; the 662 does not slow down at all), annotation convention fixed, v5.7 two-arm training and delivery switch, document clean-up; **§5.1 09-15 data check and corrections** (tablet re-measurement of `fp32@416` e2e0: failed, conclusion unchanged), **§5.2 delivered model code name v13**. **§0 whole-project inventory** includes the ten new issues of this period and their solutions | To look up evidence, or to understand the whole project status at once |
| [v12.2_report_weekly_progress.md](v12.2_report_weekly_progress.md) | **Superseded by the v12.3 weekly report** (same 09-15 meeting; this one stops at the night of 09-12). Covers 2026-09-08 to 09-12: real-time recognition thresholds set and phase one carried out (**conclusion: real-time recognition not adopted**), package B from unsendable to returned and accepted (185 boxes). **§0 is the cross-week whole-project inventory** (progress / problem → solution / open problems of the four lines) | To look up evidence, or to understand the whole project status at once |
| [v5.7_results_two_arm_training.md](v5.7_results_two_arm_training.md) | **External data did not help; re-annotation did.** (Both arms use the v11.5 training code; only the dataset differs.) The ext arm's CLM +0.021 did not pass the 0.04 criterion, while `Oily_Spot`, which got no added data, also moved +0.021; the `Thrips_Damage` valid/test contradiction that did not converge in three rounds went −0.202 → **+0.121, passing at once**. **§3 explains why mAP50 0.810 → 0.861 must not be reported** | Before citing v5.7 numbers, or before anyone tries external data again |
| [v12.1_report_oral_presentation.md](v12.1_report_oral_presentation.md) | Previous oral script (09-08 weekly meeting, about 8 minutes): three numbers, two closed directions, two decisions to make on the spot, with prepared answers | **Before presenting**, Tuesday afternoon progress meeting |
| [v12.1_簡報_口頭報告.pptx](v12.1_簡報_口頭報告.pptx) | **Previous slides** (09-08 weekly meeting, 16 pages). Generated from the oral script, with the v9→v12s historical metrics table (identical cell by cell to §9 of the detailed version), per-class comparison chart and backup pages; every page has speaker notes | Meeting projection |
| [v12.1_report_weekly_progress.md](v12.1_report_weekly_progress.md) | **Previous weekly report.** Covers 2026-09-06 to 09-07: deployment yardstick established, full sweep of official export parameters, cross-check against the manual records of July; **conclusion: platform 1 cannot reach 30 FPS**. **§0 is the cross-week whole-project inventory** (progress / problem → solution / open problems of the three lines) | To look up evidence, or to understand the whole project status at once |
| [v11.5_report_weekly_progress.md](v11.5_report_weekly_progress.md) | **Earlier weekly report** (training line). Covers 2026-09-02 to 09-06, following the previous report: evaluation accuracy target met, box inflation defect across all classes, three versions tied, training protocol revised | Weekly meetings or external reports |
| [v12s_results_model_capacity.md](v12s_results_model_capacity.md) | **Model capacity is not the bottleneck.** Only the scale changed, n→s (3.84× parameters); pre-registered criterion ≥ 0.83959, result 0.81266 (**+0.003**), **failed**; only one of nine classes exceeded the noise floor. Fourth model-side round in a row with no effect | Read this first when someone proposes a larger model |
| [v11.5_results_evaluation_accuracy_check.md](v11.5_results_evaluation_accuracy_check.md) | **Source of the current delivered weights.** Rerun with `patience=0` + a fixed 70 epochs: **nine-class pooled ±2SE all ≤ 0.10** (worst 0.099), meeting v5.6's headline goal. Also shows `best.pt` and `last.pt` are practically equivalent, so the selection-bias-free `last.pt` can be used from now on | Before citing the latest numbers or deciding the training protocol |
| [v11_results_first_training_on_v5.6.md](v11_results_first_training_on_v5.6.md) | **Evaluation of v11 @ v5.6.** On exactly the same images it ties v10 (−0.009); the `Scale_Insect` valid/test contradiction 0.308→0.096 is gone; but this round used `patience=30`, so valid cannot be pooled and the headline goal is not yet proven | Before citing v11 numbers or deciding the next step |
| [v10_report_training_results.md](v10_report_training_results.md) | **Formal delivery document of v10.** Eight-chapter report: hyperparameters, data composition, convergence dynamics, per-class metrics, relation to v9, error diagnosis, improvement suggestions, research limitations | To formally cite or deliver v10 results |
| [v10_results_first_training_on_v5.5.md](v10_results_first_training_on_v5.5.md) | Raw data record of v10. Key finding: **the evaluation sets are too small**; Scale_Insect's valid/test gap is 0.308 | Before citing v10 numbers or deciding the next step |
| [v11_plan_data_expansion_and_resplit.md](v11_plan_data_expansion_and_resplit.md) | Expansion plan requiring 353 new photos | **v5.6 showed its evaluation accuracy goal can be met without new photos** (see v5.6 plan §0). Kept as the specification "if photos can be taken later" |

### Deployment

| File | Content | When to read |
| --- | --- | --- |
| [v12.3_results_three_platform_benchmark.md](v12.3_results_three_platform_benchmark.md) | **Three devices in one set of tables.** Snapdragon 662, Dimensity 8300 tablet and Snapdragon 8 Gen 2 phone on the same 8 fp32 files: short runs, sustained load, GPU, NNAPI; **after re-measuring platform 1 on 09-14, all three use the same protocol.** One FPS summary table; the tablet is 4.3–4.5× faster than the 662, consistently across resolutions, while the phone is only 2.1–3.2× faster and loses most at 320; **continuous-run slowdown is the reverse of chip speed** (tablet 1.6–1.7×, phone 1.05–1.40×, 662 0.94×, no slowdown); full GPU delegation helps only on high-end devices; GPU initialization of `fp32@416` e2e0 is abnormal on all three; on 09-15 the tablet's sustained load for `fp32@416` e2e0 (failed) and per-variant accuracy were added | Before comparing the three devices |
| [v12.3_results_realtime_threshold_snapdragon8gen2.md](v12.3_results_realtime_threshold_snapdragon8gen2.md) | **It also holds on the phone, again only up to 320.** On platform 3 (ASUS Zenfone 10 / Snapdragon 8 Gen 2), `fp32@320` e2e1: burst 31.2 ms, sustained 33.5 ms (29.8 FPS), all four pass; `fp32@416` e2e1: burst 35.5 ms passes, **sustained 51.7 ms fails**. Unlike the tablet there is no throttling at all; instead the latency jumps in steps between performance levels, and even at idle the CPU frequency cap is only 50–59% (cause not found). §5 puts the two devices side by side | Before discussing "real-time recognition on high-end devices", or citing the phone numbers |
| [v12.3_results_realtime_threshold_dimensity8300.md](v12.3_results_realtime_threshold_dimensity8300.md) | **Real-time recognition holds on high-end devices, but only up to 320.** On platform 2 (Dimensity 8300 tablet), `fp32@320` e2e1: burst 15.0 ms, sustained 26.0 ms, all four pass; the more accurate `fp32@416` e2e0 (re-measured 09-15) and `fp32@512` pass in bursts but **fail sustained load at 42.6 / 63.9 ms**: the device throttles within half a minute, and **bursts alone overestimate by 60–70%**. GPU also recorded: with end2end off the whole graph can go to the GPU and `fp32@640` takes only 31.8 ms, but without sustained load it does not count as a verdict | Before discussing "real-time recognition on high-end devices", or reopening the GPU route |
| [v12.3_plan_highend_realtime_threshold.md](v12.3_plan_highend_realtime_threshold.md) | The three v12.2 thresholds carried over unchanged to platforms 2 / 3, **with a new sustained-load condition S** (10 consecutive segments, the last 3 each ≤ 40 ms). Registered before any measurement; it asks only "can any combination with known passing accuracy run on high-end devices", not whether the app gets a tiered feature | Before measuring platform 3 (Snapdragon 8 Gen 2) |
| [v12.2_results_realtime_threshold_phase1.md](v12.2_results_realtime_threshold_phase1.md) | **Real-time recognition not adopted.** All 5 registered combinations pass latency (28.5–38.0 ms) and all fail accuracy (best 0.709 / threshold 0.764), triggering S2; latency model error within ±4%; the only one whose upper bound passes is QAT@288, which is outside the budget (accuracy margin only 0.004) | Before citing the deployment conclusion, or if someone wants to reopen real-time recognition |
| [v12.2_plan_deployment_stop_loss_criteria.md](v12.2_plan_deployment_stop_loss_criteria.md) | **The threshold for whether to build real-time recognition.** The stop-loss standard required at the 09-08 weekly meeting (advisor: if it cannot be met, real-time recognition is not adopted and the app does photo recognition only): three pass conditions (≤ 40 ms / mAP50 ≥ 0.764 / per-class drop ≤ 0.10), first computing each route's upper bound with a latency model fitted on measurements (QAT, NCNN and removing the P2 head were closed this way), **at most one retraining, close by 2026-09-22**. Criteria hard-coded in `tools/judge_deploy_stoploss.py` | **Before measuring any further deployment combination** |
| [v12.1_results_export_parameter_sweep.md](v12.1_results_export_parameter_sweep.md) | **Full measurement of official export parameters.** Accuracy × latency frontier of 22 combinations; the undocumented `end2end`, the misdescribed `max_det`, and `fraction`, which is a trap; **conclusion: platform 1 cannot reach 30 FPS**; best without accuracy loss is `fp32@320` 64.8 ms / 15.4 FPS | Before tuning export parameters, or discussing deployment feasibility |
| [v12_results_tflite_baseline.md](v12_results_tflite_baseline.md) | **Export results + latency baseline on platform 1.** Confirms YOLO26 with `end2end=True` converts directly through LiteRT without accuracy loss; differences among three quantization variants (static INT8 turns end2end off); **all six on platform 1 miss the target, fastest 272 ms = 3.68 FPS, 6.8× short of 30 FPS**; the GPU delegate is blocked by end2end operators and is even slower | Before putting the model on a phone, discussing deployment feasibility, or interpreting latency numbers |

### Version-independent

| File | Content |
| --- | --- |
| [general_reference_workflow_history.md](general_reference_workflow_history.md) | **How the project got here, on one page.** Version-by-version history of the four lines (dataset / model / deployment / manual annotation): what each version changed, what was decided and on what basis; plus reusable methodology and a "rejected, do not retry" list. Read this when taking over the project, when a report needs context, or to check whether a direction was already tried |
| [general_reference_training_and_dataset_history.md](general_reference_training_and_dataset_history.md) | **Lookup table of numbers across all versions.** Full metrics of four datasets and six trainings, plus a **comparability matrix** (which numbers can be compared and why) and verified constants. Machine-readable version: [training_history.json](training_history.json) |
| [general_reference_metrics_and_formulas.md](general_reference_metrics_and_formulas.md) | The four quadrants of the confusion matrix, the TN convention for object detection, and definitions and LaTeX formulas of Accuracy / Precision / Recall / FPR / F1 / Macro / Micro / Detection Jaccard |
| [general_reference_archive_2026_06_07.md](general_reference_archive_2026_06_07.md) | **What is in the 5 archives under `_History/`.** Per-class statistics of the 12-class dataset (**2 classes with zero annotations**), recomputation of 6 YOLO26 and 2 SSD runs, three engineering documents still useful; also records **four data problems** found during the inventory and 20.4 GB of redundancy that can be saved |
| [general_plan_github_org_and_repo_merge.md](general_plan_github_org_and_repo_merge.md) | **Carried out (2026-09-10).** Repository arrangement after the project was named OneLeaf (一葉知病): the original proposal (§1–§9) + **execution record (§10)**. The two main repositories moved to `OneLeaf-dx` and were renamed `detection` / `report`; §10.3 lists four unfinished items, of which "is the RAG / app code under version control" remains the top gap |

> This one is **deliberately not archived**. It holds version-independent definitions cited by the current documents;
> by the rule "archive anything not v5.5/v5.6/v10/v11" it would belong in archive, but then current documents
> would cite the archive, which is harder to maintain.

---

## Deployment side (not under `docs/`)

Documents on latency measurement and TFLite export live with the code, in `Benchmark/`:

| File | Content |
| --- | --- |
| [../Benchmark/README.md](../Benchmark/README.md) | Overall flow, merge source, **this project's additional measurement protocol** (both CPU-only and delegate must be measured) |
| [../Benchmark/export/README.md](../Benchmark/export/README.md) | Docker pipeline `.pt` → `.tflite`, differences among the three variants, the `--verify` criterion |

> Measurement **results** still go back to `docs/`, named `v12_結果_*` (v12 results).
> The division of labour on this line is: **methods in `Benchmark/`, numbers in `docs/`.**

---

## Related code

The full description of the tools, grouped by purpose, is in **the root [README.md](../README.md)**.
The three-layer layout of `Datasets/` is defined in one place, `tools/dataset_paths.py`.

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# 文件索引

## 命名格式

```
{範疇}_{類型}_{主題}.md
```

| 欄位 | 可用值 |
| --- | --- |
| 範疇 | `v5` · `v5r` · `v5.5` · `v5.6` · `v5.7` · `v8` · `v9` · `v10` · `v11` · `v11.5` · `v12` · `v12.1` · `v12.2` · `v12.3` · `v12s` · `v13` · `通用` |
| 類型 | `報告`（對外呈現） · `結果`（實驗數據） · `計畫`（要做什麼、為什麼） · `記錄`（工程過程） · `說明`（建置方法） · `參考`（不隨版本變動的定義） · `簡報`（投影片，非 `.md`） |

檔名不帶日期——文件會持續更新，日期寫在內文的表頭。

版本號是全案共用的流水號，不是「資料集 ＋ 模型尺度」的組合：`v5.x` 是資料集；v10、v11、v11.5、v12s、v13 是訓練；v12、v12.1、v12.2、v12.3 是部署。
交付模型 **v13**（run `v5.7_v11_5`，v11.5 訓練碼 ＋ v5.7 資料集）的訓練結果放在 `v5.7_` 前綴的文件裡。

---

## 現行文件

**判斷標準**：v10 之後的版本（訓練：v10 · v11 · v11.5 · v12s · v13；部署：v12 · v12.1 · v12.2 · v12.3），以及 v5.5 / v5.6 / v5.7 資料集的內容屬於現行。
其餘一律封存到 [archive/](archive/)（**封存不是刪除**，逐份寫明還能用在哪）。

### 先讀這幾份

| 檔案 | 內容 |
| --- | --- |
| [v13_report_final_delivery_and_decisions.md](v13_report_final_delivery_and_decisions.md) | **專案現況，先讀這份。** 09-15 週會決議：模型部分停止開發、即時辨識納入未來功能、最終交付 v13 模型 ＋ v5.7 資料集。含交付清單（權重與資料集的 SHA-256、類別順序、訓練設定、指標）、即時辨識重開時要先做的事、仍待處理的三項 |
| [v5.7_report_delivery_and_limitations.md](v5.7_report_delivery_and_limitations.md) | **交付文件（最終交付 v13 的逐類數字與研究限制）。** 交的是哪一顆權重、逐類數字、以及**報這組數字時必須同時說的話**（0.861 不可與 0.810 相比）；14 條研究限制分五類（標註／評估／資料／部署／方法） |
| [general_reference_rejected_directions.md](general_reference_rejected_directions.md) | **本專案最耐用的產出。** 不是「試了什麼」，是**「怎麼知道它沒用」**——十一種模型改動、22 組匯出參數、四種資料手段，每一項都附當時的判準與實測數字；另附三個會靜默毀掉結果的坑 |
| [v5.6_plan_data_enhancement_without_new_photos.md](v5.6_plan_data_enhancement_without_new_photos.md) | **不新拍照片前提下的資料手段評估**（專案現況改看 v13 報告）。 在「不能再拍照」前提下五種手段的完整評估與決策；證明 v11 要求的 353 張新照片不是必要條件 |
| [v9_report_technical_summary_before_v10.md](v9_report_technical_summary_before_v10.md) | **v10 之前的全部成果與教訓**，由七份封存文件併成。交付數字、標註重整、洩漏、六臂消融、收斂動態、P3 重新定義、三條鐵律、踩過的坑 |

### 資料集

| 檔案 | 內容 | 何時該讀 |
| --- | --- | --- |
| [v5.7_results_dataset_analysis_and_acceptance.md](v5.7_results_dataset_analysis_and_acceptance.md) | **現行資料集。** v5.6 ＋ `Thrips_Damage` 208 張依新約定重標（245 → 215 框）；base 與 ext 兩臂、各 92 項 Gate 全綠；§4 記錄建置時抓到的 `cv2.imread` 中文路徑靜默失敗；§5 三條已知限制 | 要用 v5.7 訓練、或解讀 `Thrips_Damage` 的新數字之前 |
| [v5.6_results_dataset_analysis_and_acceptance.md](v5.6_results_dataset_analysis_and_acceptance.md) | v5.6 的組成、框尺寸、分佈位移與**八道 Gate 的實際結果**；含兩項已知限制 | 要用 v5.6 訓練或解讀其指標之前 |
| [v5.6_notes_manual_annotation_requirements.md](v5.6_notes_manual_annotation_requirements.md) | A/B/C 三個人工工作包的技術規格：類別 id 重映、選圖方式、判準、回收機制。**組員看的是白話版**（`Datasets/1_原始影像/_人工標註待辦/*/說明書.md`） | 要發派標註工作、或回收後要處理 |
| [v5.6_results_workpackage_a_label_consistency.md](v5.6_results_workpackage_a_label_consistency.md) | **`Thrips_Damage` 該不該留下來。** 兩人各標同樣 20 張，登記判準中位 IoU ≥ 0.85，第一輪 **0.746 未通過** → 登記後重測一次，約定改成**一張葉子一個框**，第二輪 **0.899 通過**。§4 診斷出失效只來自「分成幾個框」，§9.2 顯示它的反事實預測 0.886 與實測吻合。**決定：類別保留，全類 208 張重標（v5.7）** | 討論 `Thrips_Damage` 的去留、要重標、或要引用標註噪聲的證據之前 |
| [v5.5_results_dataset_analysis.md](v5.5_results_dataset_analysis.md) | v5.5 的組成與洩漏驗收 | 要對照 v5.5 → v5.6 的變化 |

### 訓練

| 檔案 | 內容 | 何時該讀 |
| --- | --- | --- |
| [v12.3_report_oral_presentation.md](v12.3_report_oral_presentation.md) | **09-15 週會上台用這個。** 約 8 分鐘：三個數字（框數不一致 5 → 0 張／−0.002／38、30、16 FPS）、七個問題（併成五列）、兩個值得多講的點（0.861 為何不是進步、為何要量連續跑）、三個要當場決定的事，附備答清單與交付模型、資料集的完整數據 | **上台前**、週二下午進度會議 |
| [v12.3_簡報_口頭報告.pptx](v12.3_簡報_口頭報告.pptx) | **09-15 週會上台放的投影片**（20 頁，風格沿用 v12.1）。由 v12.3 口頭簡報稿產生：三個數字、四條線、七個問題（併成五列）、0.861 為何不是進步（對照圖）、三台部署 FPS 與連續跑逐段折線圖、三個決策、下週；備答含交付模型 v13 的規格與整體、逐類指標、資料集 v5.7 組成、三台 Benchmark 總表、GPU／NNAPI、判準時間線與 15 題常見提問。每頁附備忘稿（正文標注時間，合計約 8 分鐘）。產生器 `tools/build_deck_v12_3.js` | **上台前**、週二下午進度會議 |
| [v12.3_report_weekly_progress.md](v12.3_report_weekly_progress.md) | **最新一份週報的詳細版（存檔紀錄用）。** 範圍 2026-09-08～09-15 凌晨：即時辨識從「不採用」變成「分裝置」（天璣 8300 平板與 Snapdragon 8 Gen 2 手機都在 320 成立、下一個解析度連續跑都未過）、**§2.5 三台整合與 662 補量**（連續跑衰減與晶片快慢相反，662 完全不衰減）、標註約定修好、v5.7 兩臂訓練與交付切換、文件整理；**§5.1 09-15 數據核對與更正**（平板補量 `fp32@416` e2e0：未通過、結論不變）、**§5.2 交付模型代號 v13**。**§0 全案盤點**含本期新增的十項問題與解法 | 要查依據、或想一次看懂全案現況 |
| [v12.2_report_weekly_progress.md](v12.2_report_weekly_progress.md) | **已被 v12.3 週報取代**（同一場 09-15 週會，本份只寫到 09-12 夜）。 範圍 2026-09-08～09-12：即時辨識門檻訂定與第一階段執行（**結論：不採用即時辨識**）、B 包從發不出去到回收驗收通過（185 框）。**§0 是跨週的全案盤點**（四條線的進度／問題→解決方案／還開著的問題） | 要查依據、或想一次看懂全案現況 |
| [v5.7_results_two_arm_training.md](v5.7_results_two_arm_training.md) | **外部資料沒用，重標有用。**（兩臂的訓練碼都是 v11.5，只換資料集） ext 臂的 CLM +0.021 未過 0.04 判準——而完全沒加資料的 `Oily_Spot` 同時動了 +0.021；`Thrips_Damage` 三輪不收斂的 valid/test 矛盾 −0.202 → **+0.121，一次就過**。**§3 說明為什麼 mAP50 0.810 → 0.861 不能拿去報** | 要引用 v5.7 的數字、或有人想再試外部資料之前 |
| [v12.1_report_oral_presentation.md](v12.1_report_oral_presentation.md) | 前一份口頭簡報（09-08 週會，約 8 分鐘）：三個數字、兩個關掉的方向、兩個要當場決定的事，附備答清單 | **上台前**、週二下午進度會議 |
| [v12.1_簡報_口頭報告.pptx](v12.1_簡報_口頭報告.pptx) | **前一份投影片**（09-08 週會，16 頁）。由口頭簡報稿產生，含 v9→v12s 歷史指標表（與詳細版 §9 逐格相同）、逐類別對照圖與備答頁；每頁附備忘稿 | 會議簡報投影 |
| [v12.1_report_weekly_progress.md](v12.1_report_weekly_progress.md) | **前一份週報。** 範圍 2026-09-06～09-07：部署端量尺建立、官方匯出參數全面掃描、與 7 月手動紀錄的交叉驗證；**結論：平台 1 達不到 30 FPS**。**§0 是跨週的全案盤點**（三條線的進度／問題→解決方案／還開著的問題） | 要查依據、或想一次看懂全案現況 |
| [v11.5_report_weekly_progress.md](v11.5_report_weekly_progress.md) | **前一份週報**（訓練線）。範圍 2026-09-02～09-06，銜接上一份週報：評估精度目標達成、全類別框膨脹缺陷、三版打平、訓練協定改版 | 週會或對外報告 |
| [v12s_results_model_capacity.md](v12s_results_model_capacity.md) | **模型容量不是瓶頸。** 只改尺度 n→s（3.84× 參數），預先登記判準 ≥0.83959，實得 0.81266（**+0.003**）**未通過**；九類只有一類超過雜訊地板。連續第四輪模型端無效 | 有人提議換更大模型時，先讀這份 |
| [v11.5_results_evaluation_accuracy_check.md](v11.5_results_evaluation_accuracy_check.md) | **現行交付權重的來源。** `patience=0` ＋ 固定 70 輪重跑，**九類 pooled ±2SE 全部 ≤ 0.10**（最差 0.099）——v5.6 的招牌目標達成。另證明 `best.pt` 與 `last.pt` 實質等價，往後可直接用無選擇偏誤的 `last.pt` | 要引用最新數字、或決定訓練協定之前 |
| [v11_results_first_training_on_v5.6.md](v11_results_first_training_on_v5.6.md) | **v11 @ v5.6 的評估。** 在完全同一批影像上與 v10 持平（−0.009）；`Scale_Insect` 的 valid/test 矛盾 0.308→0.096 已消失；但本輪用了 `patience=30`，valid 不能併計，招牌目標尚未證明 | 要引用 v11 數字或決定下一步之前 |
| [v10_report_training_results.md](v10_report_training_results.md) | **v10 的正式交付文件。** 八章節報告：超參數、資料組成、收斂動態、逐類指標、與 v9 的關係、誤差診斷、改進建議、研究限制 | 要正式引用或交付 v10 成果 |
| [v10_results_first_training_on_v5.5.md](v10_results_first_training_on_v5.5.md) | v10 的原始數據紀錄。關鍵發現是**評估集太小**——Scale_Insect 的 valid/test 差 0.308 | 要引用 v10 數字或決定下一步之前 |
| [v11_plan_data_expansion_and_resplit.md](v11_plan_data_expansion_and_resplit.md) | 需要新增 353 張照片的擴充計畫 | **v5.6 已證明其中的評估精度目標不需要新照片就能達成**（見 v5.6 計畫 §0）。這份保留作為「若日後能補拍」的規格 |

### 部署

| 檔案 | 內容 | 何時該讀 |
| --- | --- | --- |
| [v12.3_results_three_platform_benchmark.md](v12.3_results_three_platform_benchmark.md) | **三台裝置放在同一組表格。** Snapdragon 662、天璣 8300 平板、Snapdragon 8 Gen 2 手機在同 8 個 fp32 檔案上的短時間、持續負載、GPU、NNAPI；**09-14 補量平台 1 後三台同一套協定。** 一張 FPS 總表；平板比 662 快 4.3–4.5 倍且各解析度一致，手機只快 2.1–3.2 倍且 320 最吃虧；**連續跑的衰減與晶片快慢相反**（平板 1.6–1.7×、手機 1.05–1.40×、662 0.94× 完全不衰減）；GPU 整張接手只在高階機變快；`fp32@416` e2e0 的 GPU 初始化三台都異常；09-15 補上平板 `fp32@416` e2e0 的持續負載（未過）與逐變體精度 | 要一次比較三台之前 |
| [v12.3_results_realtime_threshold_snapdragon8gen2.md](v12.3_results_realtime_threshold_snapdragon8gen2.md) | **手機上也成立，一樣只到 320。** 平台 3（ASUS Zenfone 10／Snapdragon 8 Gen 2）上 `fp32@320` e2e1 突發 31.2 ms、持續負載 33.5 ms（29.8 FPS），四條全過；`fp32@416` e2e1 突發 35.5 ms 過線、**持續負載 51.7 ms 未過**。與平板不同，全程沒有降頻，而是延遲在效能檔位之間階梯式跳動；閒置時 CPU 頻率上限就只有 50–59%（來源未查明）。§5 兩台並列 | 要討論「高階機開放即時辨識」、或引用手機上的數字之前 |
| [v12.3_results_realtime_threshold_dimensity8300.md](v12.3_results_realtime_threshold_dimensity8300.md) | **高階裝置上即時辨識成立，但只到 320。** 平台 2（天璣 8300 平板）上 `fp32@320` e2e1 突發 15.0 ms、持續負載 26.0 ms，四條全過；精度更高的 `fp32@416` e2e0（09-15 補量）與 `fp32@512` 突發過線、**持續負載 42.6／63.9 ms 都未過**——機身半分鐘內進入降頻，**只看突發會高估 60–70%**。另記 GPU：end2end 關掉的圖能整張上 GPU，`fp32@640` 只要 31.8 ms，但未經持續負載、不構成判定 | 要討論「高階機開放即時辨識」、或想重開 GPU 路線之前 |
| [v12.3_plan_highend_realtime_threshold.md](v12.3_plan_highend_realtime_threshold.md) | v12.2 的三條門檻原樣沿用到平台 2／3，**新增持續負載條件 S**（連續 10 段、最後 3 段每段 ≤ 40 ms）。登記早於任何量測；只問「有沒有精度已知過線的組合在高階裝置上跑得動」，不回答 App 是否做分級功能 | 量平台 3（Snapdragon 8 Gen 2）之前 |
| [v12.2_results_realtime_threshold_phase1.md](v12.2_results_realtime_threshold_phase1.md) | **即時辨識不採用。** 5 個登記組合延遲全過（28.5–38.0 ms）、精度全未過（最高 0.709／門檻 0.764），觸發 S2；延遲模型誤差 ±4% 內；唯一上限過線的是不在預算內的 QAT@288（精度餘裕僅 0.004） | 要引用部署結論、或有人想重開即時辨識之前 |
| [v12.2_plan_deployment_stop_loss_criteria.md](v12.2_plan_deployment_stop_loss_criteria.md) | **即時辨識功能要不要做的門檻。** 09-08 週會要求的止損標準（教授：達不到就不採用即時辨識，App 只做拍照辨識）：過線三條（≤ 40 ms／mAP50 ≥ 0.764／逐類跌幅 ≤ 0.10）、用實測擬合的延遲模型先算每條路的上限（QAT、NCNN、拿掉 P2 頭因此直接關掉）、**最多一次重訓、2026-09-22 結案**。判準寫死在 `tools/judge_deploy_stoploss.py` | **要再量任何部署組合之前** |
| [v12.1_results_export_parameter_sweep.md](v12.1_results_export_parameter_sweep.md) | **官方匯出參數的完整實測。** 22 個組合的精度×延遲前緣；文件沒寫的 `end2end`、被誤述用途的 `max_det`、是陷阱的 `fraction`；**結論：平台 1 達不到 30 FPS**，精度無損最佳為 `fp32@320` 64.8 ms / 15.4 FPS | 要調匯出參數、或討論部署可行性之前 |
| [v12_results_tflite_baseline.md](v12_results_tflite_baseline.md) | **匯出結果 ＋ 平台 1 的延遲基準線。** 確認 `end2end=True` 的 YOLO26 可經 LiteRT 直轉且不掉精度；三種量化變體的差異（靜態 INT8 會關掉 end2end）；**平台 1 六組全部未達標，最快 272 ms = 3.68 FPS，離 30 FPS 差 6.8 倍**；GPU delegate 被 end2end 的算子擋住反而更慢 | 要把模型放上手機、討論部署可行性、或解讀延遲數字之前 |

### 不隨版本變動

| 檔案 | 內容 |
| --- | --- |
| [general_reference_workflow_history.md](general_reference_workflow_history.md) | **一頁看完專案怎麼走到今天。** 四條線（資料集／模型／部署／人工標註）的逐版沿革：每一版改了什麼、決定了什麼、依據是什麼；另附可重複使用的方法論與「已否決別再試」清單。接手專案、寫報告要脈絡，或想確認某個方向是不是已經試過時看這份 |
| [general_reference_training_and_dataset_history.md](general_reference_training_and_dataset_history.md) | **全版本的數字查表。** 四個資料集、六次訓練的完整指標，外加**可比性矩陣**（哪些數字之間可以比較、為什麼）與已驗證的常數。機器可讀版 [training_history.json](training_history.json) |
| [general_reference_metrics_and_formulas.md](general_reference_metrics_and_formulas.md) | 混淆矩陣四象限、物件偵測的 TN 約定、Accuracy / Precision / Recall / FPR / F1 / Macro / Micro / Detection Jaccard 的定義與 LaTeX 公式 |
| [general_reference_archive_2026_06_07.md](general_reference_archive_2026_06_07.md) | **`_History/` 那 5 個壓縮檔裡有什麼。** 12 類資料集的逐類統計（**2 類零標註**）、6 個 YOLO26 與 2 個 SSD run 的重新核算、三份仍有用的工程文件；另記錄盤點時查到的**四處數據問題**與可省下的 20.4 GB 冗餘 |
| [general_plan_github_org_and_repo_merge.md](general_plan_github_org_and_repo_merge.md) | **已執行（2026-09-10）。** 專題定名「一葉知病」後的 repo 安排：提案原文（§1–§9）＋**執行紀錄（§10）**。兩個主庫已轉入 `OneLeaf-dx` 並改名 `detection` / `report`；§10.3 列出還沒做完的四件事，其中「RAG／App 的程式碼有沒有進版控」仍是最優先的缺口 |

> 這一份**刻意不封存**。它是版本無關的定義，現行文件都在引用它；
> 依「非 v5.5/v5.6/v10/v11 即封存」的規則它該進 archive，但那會讓現行文件
> 引用到封存區，反而更難維護。

---

## 部署端（不在 `docs/` 底下）

延遲量測與 TFLite 匯出的文件跟著程式走，放在 `Benchmark/`：

| 檔案 | 內容 |
| --- | --- |
| [../Benchmark/README.md](../Benchmark/README.md) | 整體流程、合併來源、**本專案的追加量測協定**（CPU-only 與 delegate 兩組都要量） |
| [../Benchmark/export/README.md](../Benchmark/export/README.md) | `.pt` → `.tflite` 的 Docker 管線、三種變體的差異、`--verify` 的判準 |

> 量測**結果**仍然回到 `docs/`，用 `v12_結果_*` 的命名。
> 這條線的分工是：**方法在 `Benchmark/`，數字在 `docs/`。**

---

## 相關程式

工具依用途分組的完整說明在**根目錄的 [README.md](../README.md)**。
`Datasets/` 的三層版面配置由 `tools/dataset_paths.py` 統一定義。
