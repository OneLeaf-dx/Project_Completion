<a id="english"></a>

**English** | [中文](#zh-tw)

# OneLeaf: pest and disease detection model

Detects nine citrus leaf pests and diseases with **YOLO26-n-P2**, targeting phones and edge devices.
This part is the **image recognition line** of the OneLeaf project: training, evaluation and deployment measurement.

| Other parts of this project | |
| --- | --- |
| **Public research report** | [`OneLeaf-dx/report`](https://github.com/OneLeaf-dx/report): 27 documents in seven chapters, including RAG / SLM and the mobile app |
| **Organization home** | [`OneLeaf-dx`](https://github.com/OneLeaf-dx) |

> This repository was originally under a personal account; on 2026-09-10 it moved to the organization and was renamed `detection`.
> The old URL redirects automatically, but update your local remote:
> `git remote set-url origin https://github.com/OneLeaf-dx/detection.git`

| | |
| --- | --- |
| **Classes** | Nine: oily spot · canker · sooty mold · black spot · scale insects · citrus leaf miner · thrips · aphids · thrips damage |
| **Architecture** | Official `yolo26-p2` (`end2end=True`, `reg_max=1`, NMS-free), with no custom changes |
| **Environment** | `.venv` (Python) + **`ultralytics==8.4.121` pinned** |
| **Training** | Kaggle GPU (notebooks); building, acceptance and diagnosis on a local CPU |

> **Why the version is pinned**: every number since v9 was obtained on 8.4.121; changing versions would lose comparability.

---

## Where things stand

**The project has converged. The delivered weights are v5.7.**

| Version | Dataset | Status | test mAP50 / mAP50-95 |
| --- | --- | --- | --- |
| **v5.7** | **v5.7 (9 classes)** | **Delivered weights** (`last.pt`) | **0.861 / 0.641**　⚠ see the note on comparability below |
| v5.7 ext | v5.7_ext (9 classes) | Criterion not met → external images do not help, **not delivered** | 0.865 / 0.650 |
| v11.5 | v5.6 (9 classes) | Previous delivery baseline. Nine-class ±2SE ≤ 0.10 achieved | 0.810 / 0.607 (`last.pt`) |
| v12s | v5.6 (9 classes) | Criterion not met → capacity is not the bottleneck | 0.813 / 0.618 (`last.pt`) |
| v11 | v5.6 (9 classes) | `patience=30`; valid cannot be pooled | 0.822 / 0.613 |
| v10 | v5.5 (9 classes) | Main finding: the evaluation sets were too small | 0.809 / 0.606 |
| v9 / A0 | v5r (8 classes) | **Numbers void** (44.5% / 47.5% of the v5r evaluation sets were in v5's train) | 0.891 / 0.678 |

> ⚠ **`0.861` must not be compared with `0.810`.** v5.7 changed only one thing: the box definition of
> `Thrips_Damage` became "one box per leaf", making the median box area **1.36×**; AP50 counts a hit at
> IoU ≥ 0.5, so larger boxes pass more easily. Almost all of the +0.05 comes from this one class.
> **The mean of the eight classes whose annotation did not change went from 0.85268 to 0.85082 (−0.002), i.e. no change.**
> Always use the eight-class mean for cross-version comparison. See
> [docs/v5.7_report_delivery_and_limitations.md](docs/v5.7_report_delivery_and_limitations.md) §2.

**The reason for switching to v5.7 is not a better model but numbers that finally explain something.** The `Thrips_Damage`
boxes in v5.6 contradicted each other (median IoU between two annotators only 0.746), so that class's AP measured annotation noise;
v5.7 redrew the boxes following a written convention validated at **0.899**, so the per-class numbers hold.
As a side effect, the valid/test contradiction present since v9, which did not shrink in three rounds as the evaluation sets grew
(0.285 → 0.190 → 0.202), **was resolved at once** (−0.202 → +0.121, threshold 0.165).

### All four directions converged

| Direction | Conclusion | Basis |
| --- | --- | --- |
| **Model** | Four rounds in a row, eleven changes, none effective | v9: none of six arms beyond 2σ; v12s: 3.84× parameters bought only +0.003 |
| **Training protocol** | **Effective**, but it fixes "the accuracy you can report" | `patience=0` + `last.pt` cut ±2SE from 0.140 to 0.099 |
| **Deployment** | **Real-time recognition not adopted**; the app does photo recognition only | All five candidates passed latency, none passed accuracy (best 0.709 / threshold 0.764) |
| **Data** | External images do not help; re-annotation **helped but only removed a false problem** | ext +0.021 / threshold 0.04; eight-class mean −0.002 after re-annotation |

**Without taking new photos, the engineering options are exhausted.** Both "effective" items made the numbers trustworthy;
neither made the model better. The criterion and measured numbers of each are in
**[docs/general_reference_rejected_directions.md](docs/general_reference_rejected_directions.md)**.

Only two grounded next steps remain: measure the box consistency of `Scale_Insect` (it is now the weakest class,
pooled 0.632, and its valid/test gap jumps from 0.04 to 0.17 on the same data), or take more in-domain photos.

> **Training protocol**: always `patience=0` + fixed epochs + report `last.pt`.
> In v11.5 the gap between `best.pt` and `last.pt` was ≤ 0.004 with no consistent direction,
> so using `last.pt` costs nothing and lets valid be legitimately pooled with test.
>
> **The per-class noise floor is ±0.04**, and the run-to-run range of overall mAP50 is **0.021**.
> Differences smaller than these are never interpreted.

---

## Layout

```
.
├── README.md            ← you are here
├── AGENTS.md            rules for AI agents: red lines, training protocol, criteria, what to run before finishing
├── .claude/skills/      benchmark skill (the only thing under `.claude/` in version control)
├── docs/                all documents; index in docs/README.md
│   └── archive/         outdated but still useful documents (with archiving reasons)
├── tools/               scripts for building / acceptance / diagnosis / annotation workflow
├── Benchmark/           on-phone TFLite latency measurement (deployment target 30 FPS ±5)
│   ├── platform-tools/  ADB and benchmark APK (in version control, usable after clone)
│   ├── export/          Docker export pipeline .pt → .tflite
│   ├── Model/           .tflite files to measure (*.tflite not in version control)
│   └── report/          measurement reports
├── Train Code/          training notebooks of each version and their outputs
│   ├── yolo26-p2.yaml   snapshot of the official architecture (training actually reads the installed ultralytics)
│   ├── v9/              six-arm ablation and long run; numbers void (v5r evaluation sets leaked)
│   ├── v10/             first training on v5.5
│   ├── v11/             first training on v5.6 (patience=30, evaluation accuracy not reportable)
│   ├── v11.5/           **current baseline**: patience=0 + 70 epochs, ±2SE target met
│   └── v12s/            larger-model experiment (yolo26**s**-p2), **done; capacity is not the bottleneck**
│       Every version is `train_<version>.ipynb` + `Train_output/`; the latter holds the zip downloaded
│       from Kaggle (not in version control) and the extracted `extracted/`; only weights, hyperparameters
│       and evaluation data are in version control
├── Train Records/       training outputs of the v8 era (archived; numbers not comparable with current ones)
├── _History/            archive of June–July 2026 (5 zips, 27.6 GB, not in version control; only the index is)
└── Datasets/            not in version control, about 54 GB. Split by **processing stage** into three layers:
    ├── 1_原始影像/        (raw images) annotated source images, not yet split or augmented
    │   ├── v5r/ v5.5/ v5.6/      each {Diseases, Healthy, Pests}
    │   ├── _人工標註待辦/          (annotation to-do) work packages for teammates, merged above when returned
    │   └── _外部資料集/            (external datasets) public datasets cited in papers (none annotated)
    ├── 2_處理與切分/      (processed and split) split + augmented, ready for YOLO
    │   └── v5/ v5r/ v5.5/ v5.6/  each {train, valid, test} + data.yaml
    └── 3_最終輸出/        (final output) packed archives for Kaggle upload or delivery
```

(In this close-out snapshot, `AGENTS.md`, `.claude/`, `Datasets/` and the `_History/` zips are not included; the dataset is in restricted Google Drive.)

**Why split by stage rather than by version**: the three layers are three life stages of the data,
and **only the first layer cannot be regenerated**: the second can be rebuilt from the first by the build scripts,
and the third can be packed from the second. Splitting by stage shows at a glance "what cannot be recovered if lost".

**`Datasets/` is not in version control** (excluded by `.gitignore`) because it is tens of GB.
Paths are defined in one place, `tools/dataset_paths.py`, and **every script takes them from there**;
previously nine scripts each hard-coded paths, so moving a folder meant changing nine places.

---

### `docs/`: where to start reading

| What you want to know | Read this |
| --- | --- |
| **Project status and next steps** | [v5.6_plan_data_enhancement_without_new_photos.md](docs/v5.6_plan_data_enhancement_without_new_photos.md) |
| **Latest training results** | [v12s_results_model_capacity.md](docs/v12s_results_model_capacity.md) |
| **An oral / face-to-face report** | [v12.1_report_oral_presentation.md](docs/v12.1_report_oral_presentation.md) (short version, about 8 minutes, with prepared answers) |
| Evidence or archived records | [v12.1_report_weekly_progress.md](docs/v12.1_report_weekly_progress.md) (detailed version; **§0 is the whole-project inventory**) |
| **Historical numbers / whether they can be compared** | [general_reference_training_and_dataset_history.md](docs/general_reference_training_and_dataset_history.md) |
| **All results and lessons before v10** | [v9_report_technical_summary_before_v10.md](docs/v9_report_technical_summary_before_v10.md) (merged from seven archived documents) |
| Before touching the dataset | [v5.6_results_dataset_analysis_and_acceptance.md](docs/v5.6_results_dataset_analysis_and_acceptance.md) |
| Handing out annotation work | [v5.6_notes_manual_annotation_requirements.md](docs/v5.6_notes_manual_annotation_requirements.md) |
| Formulas for a report | [general_reference_metrics_and_formulas.md](docs/general_reference_metrics_and_formulas.md) |

The full list and naming rules are in **[docs/README.md](docs/README.md)**.
File names follow `{scope}_{type}_{topic}.md`, with no date (the date is in the header of the content).

---

### `Benchmark/`: deployment latency measurement

Up to v11.5 this project could only measure **accuracy**. `Benchmark/` adds the other half:
how fast the model actually runs on a phone. **Deployment target 30 FPS ±5, i.e. 28.6–40 ms per image.**

Merged from [`DreamOver9183/TFLite_Benchmark_skills`](https://github.com/DreamOver9183/TFLite_Benchmark_skills)
(upstream `694b95f`), **not as a submodule**. During the merge the upstream `tools/` was renamed to
`platform-tools/`: this project's root already has a `tools/`, and the name clash would point the skill to the wrong place.

| What you want to do | Look here |
| --- | --- |
| Overall flow and this project's additional rules | [Benchmark/README.md](Benchmark/README.md) |
| Convert `.pt` to `.tflite` | [Benchmark/export/README.md](Benchmark/export/README.md) |
| Run one measurement by hand | [Benchmark/Benchmark_process.md](Benchmark/Benchmark_process.md) |
| The agent's boundaries | [Benchmark/AGENTS.md](Benchmark/AGENTS.md) |

The skill itself is in `.claude/skills/tflite_mobile_benchmark/` (saying "run the benchmark" to Claude Code
triggers it). It is the **only** thing under `.claude/` in version control,
let through by a negated rule in `.gitignore`.

---

### `tools/`: grouped by purpose

**Building datasets**

| File | Purpose |
| --- | --- |
| `dataset_paths.py` | **Single source of truth for the `Datasets/` layout.** To move folders, change only this file |
| `build_dataset_v5_6.py` | **Current version.** Nested split (v5.6 eval ⊇ v5.5 eval) + per-class augmentation profiles + `--arm` + provenance |
| `aug_profiles.py` | Single source of truth for per-class augmentation settings, with three hard constraints |
| `build_dataset_v5_5.py` · `build_dataset_v5r.py` | The two previous versions, **left unchanged for reproducibility** |

**Acceptance**

| File | Purpose |
| --- | --- |
| `verify_dataset_v5_6.py` | Eight gates: structure / leakage / synthetic sources / evaluation sets / augmentation quality / distribution shift / reproducibility |
| `verify_dataset_v5r.py` | Pairing, class ids, coordinates, bit-level leakage (called by the script above) |
| `check_dataset_leakage.py` | Near-duplicate image leakage across splits (dHash; duplicates that bit-level checks miss) |
| `analyze_dataset.py` | Composition, box size quantiles, distribution shift, augmentation ratios |

**Diagnosis and evaluation**

| File | Purpose |
| --- | --- |
| `diag_localization.py` | Sub-domain stratified AP, residual decomposition, size bands, bootstrap (about 12 minutes on CPU) |
| `final_eval.py` | Final valid/test evaluation locally (about 6 minutes on CPU) |
| `compare_arms.py` | Compares ablation results, applying the 2σ criterion automatically |
| `quantify_leak_impact.py` | Quantifies the effect of leakage on stratified metrics as a "leaked vs clean" comparison |

**Deployment**

| File | Purpose |
| --- | --- |
| `export_tflite.py` | Four-axis sweep of `.pt` → `.tflite` (quantization × resolution × end2end × max_det), with per-box comparison and full mAP. **Runs only inside the `Benchmark/export/` container**: ultralytics' LiteRT export is blocked by a platform assertion on Windows |
| `judge_deploy_stoploss.py` | Adoption threshold for real-time recognition = stop-loss criterion of the deployment line ([v12.2 plan](docs/v12.2_plan_deployment_stop_loss_criteria.md)), **thresholds hard-coded in the program**. Reads accuracy from the export report and latency from the JSON of `run_mobile_benchmark.py` (the only entry point that reruns interleaved and takes the minimum), and judges pass/fail, second-stage admission and deadline automatically |

**Manual annotation workflow**

| File | Purpose |
| --- | --- |
| `prepare_manual_packages.py` | Produces images to annotate (with dHash de-duplication and even sampling) |
| `make_annotation_guide.py` | Renders positive / negative example comparisons from existing annotations |
| `check_annotation_return.py` | **Receiving side**: format pre-check + formal acceptance + merge back into the source tree (class id remapping) |
| `score_annotation_agreement.py` | Two-annotator agreement (greedy matching + median IoU) |
| `prelabel_assist.py` | The mechanical part of package B's "AI pre-labels → single-person review": coordinate grid images, grid coordinates written as YOLO, check mosaics, pre-review seeding, post-review comparison (which files were not touched) |

**Superseded by `Benchmark/`**

| File | Why kept |
| --- | --- |
| `run_mobile_benchmark.py` · `export_other_formats.py` | Old entry points for phone latency measurement and other export formats. The current flow goes through `Benchmark/` (see the Benchmark section above) |

**Rejected after testing, kept as a record**

| File | Why kept |
| --- | --- |
| `copy_paste_clm.py` | Image splicing **rejected after testing**; the file header records the full failure analysis, reusable if contour annotations ever exist |
| `dedupe_leaked_train_images.py` | Replaced by v5.5's "move whole near-duplicate groups into train, delete no images" |

---

## Common commands

Always run from the project root.

```bash
.venv/Scripts/python.exe tools/build_dataset_v5_6.py --dry-run
```

```bash
.venv/Scripts/python.exe tools/build_dataset_v5_6.py
```

```bash
.venv/Scripts/python.exe tools/verify_dataset_v5_6.py
```

```bash
.venv/Scripts/python.exe tools/analyze_dataset.py Datasets/2_處理與切分/v5.6
```

`--dry-run` first prints the split numbers, nesting compatibility and prediction error: **if the numbers do not match, do not write files**.
It is done only when all eight gates are green; any red gate means fixing the script and rebuilding. **Manual edits to the data are not accepted.**

---

## Three project-level rules

The full operating rules (red lines, directory responsibilities, finishing gates, two easy pitfalls) are in **[AGENTS.md](AGENTS.md)** (not included in this snapshot).

1. **Historical v8 numbers are not comparable with current ones at all.** Not only is the yardstick different: 44.5% of v5r's valid
   and 47.5% of its test images were in v5's train, so **no clean evaluation set for v8 exists**.
   The only legitimate baseline is the retrained A0. Reasons in [docs/archive/README.md](docs/archive/README.md).

2. **A red light has only two responses: either the data really has a problem (rebuild it), or the measurement does (change the measurement).**
   Never widen a threshold because a result looks bad. Both happened during the v5.6 acceptance,
   recorded in [v5.6 results](docs/v5.6_results_dataset_analysis_and_acceptance.md) §4.

3. **External reports always list both `best.pt` and the plateau mean.** `best.pt` picks the maximum among dozens of
   checkpoints and carries selection bias; in v10 it measured 2.8σ above the plateau.

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# 一葉知病 OneLeaf — 病蟲害辨識模型

以 **YOLO26-n-P2** 偵測柑橘葉片上的九種病蟲害，部署目標是手機／邊緣裝置。
本庫是「一葉知病」專題的**影像辨識這條線**：訓練、評估與部署量測。

| 這個專題的其他部分 | |
| --- | --- |
| **對外研究報告** | [`OneLeaf-dx/report`](https://github.com/OneLeaf-dx/report) —— 七章 27 篇，含 RAG／SLM 與行動端 App |
| **組織首頁** | [`OneLeaf-dx`](https://github.com/OneLeaf-dx) |

> 本庫原本掛在個人帳號下，2026-09-10 轉入組織並改名為 `detection`。
> 舊網址會自動轉址，但請把本機 remote 換成新的：
> `git remote set-url origin https://github.com/OneLeaf-dx/detection.git`

| | |
| --- | --- |
| **類別** | 九類：油斑病 · 潰瘍病 · 煤煙病 · 黑點病 · 介殼蟲 · 潛葉蛾 · 薊馬 · 蚜蟲 · 薊馬葉害 |
| **架構** | 官方 `yolo26-p2`（`end2end=True`、`reg_max=1`，NMS-free），未做任何自訂修改 |
| **執行環境** | `.venv`（Python）＋ **`ultralytics==8.4.121` 釘死** |
| **訓練** | Kaggle GPU（notebook）；建置、驗收、診斷都在本機 CPU |

> **為什麼版本釘死**：v9 之後的所有數字都在 8.4.121 上取得，換版本會失去可對照性。

---

## 現在做到哪裡

**專案已收斂。交付權重是 v5.7。**

| 版本 | 資料集 | 狀態 | test mAP50 / mAP50-95 |
| --- | --- | --- | --- |
| **v5.7** | **v5.7（9 類）** | **交付權重**（`last.pt`） | **0.861 / 0.641**　⚠ 見下方口徑說明 |
| v5.7 ext | v5.7_ext（9 類） | 判準未通過 → 外部影像無效，**不交付** | 0.865 / 0.650 |
| v11.5 | v5.6（9 類） | 前一個交付基準。九類 ±2SE ≤ 0.10 達成 | 0.810 / 0.607（`last.pt`） |
| v12s | v5.6（9 類） | 判準未通過 → 容量不是瓶頸 | 0.813 / 0.618（`last.pt`） |
| v11 | v5.6（9 類） | `patience=30`，valid 不能併計 | 0.822 / 0.613 |
| v10 | v5.5（9 類） | 主要產出是發現評估集太小 | 0.809 / 0.606 |
| v9 / A0 | v5r（8 類） | **數字已作廢**（v5r 的評估集有 44.5%／47.5% 落在 v5 的 train 裡） | 0.891 / 0.678 |

> ⚠ **`0.861` 不可以拿去跟 `0.810` 比。** v5.7 只改了一件事：`Thrips_Damage`
> 的框定義換成「一張葉子一個框」，框的中位面積變成 **1.36 倍**，而 AP50 只要
> IoU ≥ 0.5 就算命中——框愈大愈容易達標。那 +0.05 幾乎全來自這一類。
> **標註未變動的八類平均是 0.85268 → 0.85082（−0.002），等於沒變。**
> 跨版本比較一律用八類平均。詳見
> [docs/v5.7_report_delivery_and_limitations.md](docs/v5.7_report_delivery_and_limitations.md) §2。

**換到 v5.7 的理由不是模型變好，是數字終於有解釋力。** `Thrips_Damage` 在 v5.6
的框彼此矛盾（兩人中位 IoU 只有 0.746），那個類別的 AP 量的是標註噪聲；
v5.7 的框照一份驗證過 **0.899** 的書面約定重畫，per-class 數字才守得住。
連帶地，從 v9 就掛著、三輪都沒隨評估集擴大而收斂的 valid/test 矛盾
（0.285 → 0.190 → 0.202）**一次就解除**（−0.202 → +0.121，門檻 0.165）。

### 四條路都收斂了

| 方向 | 結論 | 依據 |
| --- | --- | --- |
| **模型端** | 連四輪、十一種改動全部無效 | v9 六臂零臂過 2σ；v12s 的 3.84× 參數只換到 +0.003 |
| **訓練協定** | **有效**，但修的是「報得出來的精度」 | `patience=0` + `last.pt` 讓 ±2SE 從 0.140 降到 0.099 |
| **部署端** | **即時辨識不採用**，App 只做拍照辨識 | 五個候選延遲全過、精度全未過（最高 0.709 / 門檻 0.764） |
| **資料端** | 外部影像無效；重標**有效但只修掉一個假問題** | ext +0.021 / 門檻 0.04；重標後八類平均 −0.002 |

**在不新拍照片的前提下，工程手段已經用盡。** 兩個「有效」的都是讓數字變得可信，
沒有一個讓模型變好。每一項的判準與實測數字見
**[docs/general_reference_rejected_directions.md](docs/general_reference_rejected_directions.md)**。

剩下有依據的下一步只有兩件：量 `Scale_Insect` 的框一致性（它接手成為最弱的一類，
pooled 0.632，且 valid/test 落差在同一份資料上會從 0.04 跳到 0.17）、或補拍同域照片。

> **訓練協定**：一律 `patience=0` ＋ 固定輪數 ＋ 報 `last.pt`。
> v11.5 實測 `best.pt` 與 `last.pt` 差距 ≤ 0.004 且方向不一致，
> 改用 `last.pt` 沒有代價，卻讓 valid 可合法與 test 併計。
>
> **per-class 的雜訊地板是 ±0.04**，整體 mAP50 的 run 間全距是 **0.021**。
> 小於這個幅度的差異一律不解讀。

---

## 目錄

```
.
├── README.md            ← 你在這裡
├── AGENTS.md            AI agent 的操作規則：紅線、訓練協定、判準、收工前要跑什麼
├── .claude/skills/      benchmark skill（`.claude/` 底下唯一進版控的東西）
├── docs/                所有文件。索引在 docs/README.md
│   └── archive/         已失效但仍有用途的舊文件（附封存理由）
├── tools/               建置 / 驗收 / 診斷 / 標註流程的腳本
├── Benchmark/           手機端 TFLite 延遲量測（部署目標 30 FPS ±5）
│   ├── platform-tools/  ADB 與 benchmark APK（已進版控，clone 即可用）
│   ├── export/          .pt → .tflite 的 Docker 匯出管線
│   ├── Model/           待測的 .tflite（*.tflite 未進版控）
│   └── report/          量測報告
├── Train Code/          各版本的訓練 notebook 與其輸出
│   ├── yolo26-p2.yaml   官方架構快照（訓練時實際讀的是已安裝的 ultralytics）
│   ├── v9/              六臂消融與長跑 —— 數字已作廢（v5r 評估集有洩漏）
│   ├── v10/             v5.5 的首次訓練
│   ├── v11/             v5.6 的首次訓練（patience=30，評估精度報不出來）
│   ├── v11.5/           **目前的基準**：patience=0 + 70 輪，±2SE 目標達成
│   └── v12s/            放大模型的實驗（yolo26**s**-p2）——**已完成，容量不是瓶頸**
│       每個版本一律是 `train_<版本>.ipynb` + `Train_output/`；後者放 Kaggle 下載的
│       zip（未進版控）與解壓出來的 `extracted/`，只有權重、超參數與評估數據進版控
├── Train Records/       v8 時代的訓練產出（已封存，數字與現行不可比）
├── _History/            2026 年 6–7 月的歸檔（5 個 zip、27.6 GB，未進版控；只有索引在版控裡）
└── Datasets/            未進版控，約 54 GB。依**處理階段**分三層：
    ├── 1_原始影像/        人工標註過的來源影像，還沒切分、沒增強
    │   ├── v5r/ v5.5/ v5.6/      各自 {Diseases, Healthy, Pests}
    │   ├── _人工標註待辦/          發給組員的工作包，回收後併進上面
    │   └── _外部資料集/            論文引用的公開資料集（全部沒有標註）
    ├── 2_處理與切分/      切分＋增強後，可以直接餵給 YOLO
    │   └── v5/ v5r/ v5.5/ v5.6/  各自 {train, valid, test} + data.yaml
    └── 3_最終輸出/        打包好、可上傳 Kaggle 或交付的壓縮檔
```

**為什麼按階段分而不是按版本**：這三層是資料的三個生命階段，
而且**只有第一層是不可重生的**——第二層可以由建置腳本從第一層重建，
第三層可以從第二層壓出來。按階段分，「哪些東西丟了會真的救不回來」一眼就看得出來。

**`Datasets/` 不進版控**（`.gitignore` 排除），因為它有數十 GB。
路徑由 `tools/dataset_paths.py` 統一定義，**所有腳本都從那裡取**——
以前九支腳本各自寫死路徑，搬一次資料夾就要改九個地方。

---

### `docs/` —— 從哪裡開始讀

| 想知道什麼 | 讀這份 |
| --- | --- |
| **專案現況與下一步** | [v5.6_plan_data_enhancement_without_new_photos.md](docs/v5.6_plan_data_enhancement_without_new_photos.md) |
| **最新一輪的訓練結果** | [v12s_results_model_capacity.md](docs/v12s_results_model_capacity.md) |
| **要口頭／面對面報告** | [v12.1_report_oral_presentation.md](docs/v12.1_report_oral_presentation.md)（重點版，約 8 分鐘，附備答） |
| 要查依據或存檔紀錄 | [v12.1_report_weekly_progress.md](docs/v12.1_report_weekly_progress.md)（詳細版，**§0 是全案盤點**） |
| **查歷史數字／確認能不能比較** | [general_reference_training_and_dataset_history.md](docs/general_reference_training_and_dataset_history.md) |
| **v10 之前的全部成果與教訓** | [v9_report_technical_summary_before_v10.md](docs/v9_report_technical_summary_before_v10.md)（由七份封存文件併成） |
| 要動資料集之前 | [v5.6_results_dataset_analysis_and_acceptance.md](docs/v5.6_results_dataset_analysis_and_acceptance.md) |
| 要發派標註工作 | [v5.6_notes_manual_annotation_requirements.md](docs/v5.6_notes_manual_annotation_requirements.md) |
| 寫報告要列公式 | [general_reference_metrics_and_formulas.md](docs/general_reference_metrics_and_formulas.md) |

完整清單與命名規則見 **[docs/README.md](docs/README.md)**。
檔名格式是 `{範疇}_{類型}_{主題}.md`，不帶日期（日期寫在內文表頭）。

---

### `Benchmark/` —— 部署端的延遲量測

到 v11.5 為止，這個專案只量得出**精度**。`Benchmark/` 補上另一半：
模型放到手機上到底跑多快。**部署目標 30 FPS ±5，即每張 28.6–40 ms。**

由 [`DreamOver9183/TFLite_Benchmark_skills`](https://github.com/DreamOver9183/TFLite_Benchmark_skills)
合併而來（上游 `694b95f`），**不是 submodule**。合併時把上游的 `tools/` 改名成
`platform-tools/`——本專案根目錄已經有一個 `tools/`，撞名會讓 skill 指到錯的地方。

| 想做什麼 | 看這裡 |
| --- | --- |
| 整體流程與本專案的追加規範 | [Benchmark/README.md](Benchmark/README.md) |
| 把 `.pt` 轉成 `.tflite` | [Benchmark/export/README.md](Benchmark/export/README.md) |
| 手動跑一次量測 | [Benchmark/Benchmark_process.md](Benchmark/Benchmark_process.md) |
| Agent 的行為邊界 | [Benchmark/AGENTS.md](Benchmark/AGENTS.md) |

Skill 本體在 `.claude/skills/tflite_mobile_benchmark/`（對 Claude Code 說
「跑 benchmark」即觸發）。它是 `.claude/` 底下**唯一**進版控的東西，
靠 `.gitignore` 的一條負向規則放行。

---

### `tools/` —— 依用途分組

**建置資料集**

| 檔案 | 用途 |
| --- | --- |
| `dataset_paths.py` | **`Datasets/` 版面配置的單一真實來源。** 要搬資料夾只改這一支 |
| `build_dataset_v5_6.py` | **現行版本。** 巢狀切分（v5.6 eval ⊇ v5.5 eval）＋ 逐類增強 profile ＋ `--arm` ＋ provenance |
| `aug_profiles.py` | 逐類增強設定的單一真實來源，含三條硬性約束 |
| `build_dataset_v5_5.py` · `build_dataset_v5r.py` | 前兩版，**未改動以保可重現性** |

**驗收**

| 檔案 | 用途 |
| --- | --- |
| `verify_dataset_v5_6.py` | 八道 Gate：結構 / 洩漏 / 合成來源 / 評估集 / 增強品質 / 分佈位移 / 可重現 |
| `verify_dataset_v5r.py` | 成對性、類別 id、座標、位元級洩漏（被上面那支呼叫） |
| `check_dataset_leakage.py` | 近重複影像跨 split 洩漏（dHash；位元級檢查抓不到的重複） |
| `analyze_dataset.py` | 組成、框尺寸分位數、分佈位移、增強比例 |

**診斷與評估**

| 檔案 | 用途 |
| --- | --- |
| `diag_localization.py` | 子域分層 AP、殘差分解、尺寸帶、bootstrap（CPU 約 12 分鐘） |
| `final_eval.py` | 本機跑 valid/test 最終評估（CPU 約 6 分鐘） |
| `compare_arms.py` | 消融結果比較，自動套用 2σ 判準 |
| `quantify_leak_impact.py` | 把洩漏對分層指標的影響量化成「洩漏 vs 乾淨」對比 |

**部署**

| 檔案 | 用途 |
| --- | --- |
| `export_tflite.py` | `.pt` → `.tflite` 的四軸掃描（量化 × 解析度 × end2end × max_det），含逐框比對與完整 mAP。**只能在 `Benchmark/export/` 的容器裡跑**——ultralytics 的 LiteRT 匯出在 Windows 被平台斷言擋住 |
| `judge_deploy_stoploss.py` | 即時辨識功能的採用門檻＝部署線的止損判準（[v12.2 計畫](docs/v12.2_plan_deployment_stop_loss_criteria.md)），**門檻寫死在程式裡**。精度讀匯出報告、延遲讀 `run_mobile_benchmark.py` 的 JSON（唯一會交錯重跑取最小值的入口），自動判過線、第二階段准入與期限 |

**人工標註流程**

| 檔案 | 用途 |
| --- | --- |
| `prepare_manual_packages.py` | 產生待標註影像（含 dHash 去重與等距取樣） |
| `make_annotation_guide.py` | 由既有標註渲染正例／反例對照圖 |
| `check_annotation_return.py` | **收件端**：格式預檢 ＋ 正式驗收 ＋ 併回來源樹（類別 id 重映） |
| `score_annotation_agreement.py` | 兩人標註一致性（貪婪配對 ＋ 中位 IoU） |
| `prelabel_assist.py` | B 包「AI 預標 → 單人審圖」的機械部分：座標格線圖、格線座標寫成 YOLO、核對拼圖、審前播種、審後比對（哪些檔案沒動過） |

**已被 `Benchmark/` 取代**

| 檔案 | 為什麼保留 |
| --- | --- |
| `run_mobile_benchmark.py` · `export_other_formats.py` | 手機延遲量測、其他匯出格式的舊入口。現行流程走 `Benchmark/`（見上方 Benchmark 段） |

**實測後否決，保留作紀錄**

| 檔案 | 為什麼保留 |
| --- | --- |
| `copy_paste_clm.py` | 影像剪接**實測後否決**；檔頭記錄完整失敗分析，日後若有輪廓標註可再用 |
| `dedupe_leaked_train_images.py` | 被 v5.5 的「近重複群組整群移進 train，不刪圖」取代 |

---

## 常用指令

一律在專案根目錄下執行。

```bash
.venv/Scripts/python.exe tools/build_dataset_v5_6.py --dry-run
```

```bash
.venv/Scripts/python.exe tools/build_dataset_v5_6.py
```

```bash
.venv/Scripts/python.exe tools/verify_dataset_v5_6.py
```

```bash
.venv/Scripts/python.exe tools/analyze_dataset.py Datasets/2_處理與切分/v5.6
```

`--dry-run` 會先印出切分數字、巢狀相容性與預測誤差——**數字對不上就不要寫檔**。
八道 Gate 全綠才算完成；任何一道紅燈都要回頭修腳本重建，**不接受手動改資料**。

---

## 三條專案層級的規則

完整的操作規範（紅線、目錄職責、收工關卡、兩個容易踩的坑）在 **[AGENTS.md](AGENTS.md)**。

1. **v8 的歷史數字與現行完全不可比。** 不只量尺不同——v5r 的 valid 有 44.5%、
   test 有 47.5% 的影像落在 v5 的 train 裡，**不存在對 v8 乾淨的評估集**。
   唯一合法的基準是重訓的 A0。理由見 [docs/archive/README.md](docs/archive/README.md)。

2. **紅燈只有兩種處置：要嘛資料真的有問題（就重建），要嘛量法有問題（就改量法）。**
   不因為看起來刺眼就調寬門檻放行。v5.6 的驗收過程兩種都發生過，
   記錄在 [v5.6_結果](docs/v5.6_results_dataset_analysis_and_acceptance.md) §4。

3. **對外報告一律同時列 `best.pt` 與平台期平均。** `best.pt` 是在數十個
   檢查點裡挑最大值，帶有選擇偏誤——v10 實測高出平台期 2.8σ。
