<a id="english"></a>

**English** | [中文](#zh-tw)

# Plant pest and disease recognition (CSIE class 4A, class of 2026)

## Overview

The main body of the research report for the on-device citrus pest and disease recognition and offline RAG control-advice system. The scope of each chapter is defined in [`.agent/SPECIFICATION.md`](../.agent/SPECIFICATION.md) §2 (not included in this snapshot).

The system follows an on-device, offline-first design with three main modules:

- **Image recognition**: citrus leaf pest and disease detection models trained with the YOLO26 family (Nano / Nano-P2 / Large), quantized to TFLite FP16 and deployed to phones.
- **RAG vector database**: local vector retrieval built on SQLite + FTS5 + sqlite-vec, with a Qwen2.5-0.5B GGUF small language model fine-tuned with LLaMA-Factory, generating control advice offline.
- **Mobile app**: Android / iOS app developed in Flutter, integrating the two modules above.

(These describe the design at the start of the project; the delivered app 1.0.0 uses YOLO26-nano-P2 TFLite fp32, N-gram retrieval over a 34-chunk knowledge base and a Qwen2.5-0.5B LoRA model in GGUF Q8_0. See the final report.)

| Chapter | Content |
| --- | --- |
| [Mobile app development](#mobile-app-development) | Flutter project structure, requirements analysis, UML |
| [Pest and disease detection model](#pest-and-disease-detection-model) | Training metrics reports, comparison of YOLO26 versions, v8/v5 comparison, v5.7 training evaluation and delivery, weekly reports |
| [RAG vector database](#rag-vector-database) | Architecture, prompts, phone performance tests, SLM fine-tuning and training dataset |
| [System testing and evaluation](#system-testing-and-evaluation) | TFLite benchmark reports of each model, export parameter and mobile latency sweeps, real-time recognition adoption thresholds (including high-end devices) |
| [Performance metrics](#performance-metrics) | Definitions of performance metrics for the image recognition and RAG/SLM modules |
| [Dataset analysis](#dataset-analysis) | Dataset statistics reports, annotation consistency measurement |
| [Progress reports](#progress-reports) | Cross-module stage summaries: updates, status and next steps of each period |
| [TAAI 2026](#taai-2026) | Revised Chinese version of the TAAI 2026 domestic paper (Word, LaTeX) and revision notes |
| [References](#references) | Papers, open-source project references |

## Mobile app development

App requirements, UML, Flutter implementation and integration; the internal design of the model and RAG is not in this chapter.

The project's user interface is deployed on mobile devices,

using Flutter as the development framework for Android and iOS apps.

[Requirements analysis](mobile_app/requirements_analysis.md)

[UML](mobile_app/UML.md)

[Flutter implementation and module integration](mobile_app/flutter_implementation.md)

[OneLeaf app module split and release signing](mobile_app/module_split_and_signing.md)

[OneLeaf app brand icon and two-column tablet layout](mobile_app/branding_and_tablet_layout.md)

## Pest and disease detection model

Training and version comparison of the detection model: hyperparameters, convergence curves, mAP / PR / confusion matrices. For dataset statistics see [Dataset analysis](#dataset-analysis).

[Model training metrics report](detection_model/20260714_all_models_training_metrics.md)

[Technical report on YOLO26n-P2 training for citrus pests and diseases](detection_model/20260729_yolo26n_p2_training_report.md)

[Training evaluation report of YOLO26n-P2 (v8) for citrus pests and diseases](detection_model/yolo26n_p2_v8_training_report.md)

[YOLO26 Nano P2 performance evaluation and comparison (v2 vs v3)](detection_model/yolo26n_p2_v2_vs_v3_comparison.md)

[Training results comparison of v5 and v8 (YOLO26n_P2_Citrus_MuSGD_v5-2 vs YOLO26n_P2_Citrus_MuSGD_v8)](detection_model/yolo26n_p2_v5_vs_v8_comparison.md)

[Weekly progress report on citrus pest and disease recognition (2026-08-25)](detection_model/20260825_weekly_report.md)

[Weekly progress report on citrus pest and disease recognition (2026-09-07)](detection_model/20260907_weekly_report.md)

[YOLO26-nano-P2 v13 training evaluation and delivery report](detection_model/20260913_yolo26n_p2_training_report.md)

[Weekly progress report on citrus pest and disease recognition (2026-09-13)](detection_model/20260913_weekly_report.md)

## RAG vector database

A local-first vector database and RAG system for Android devices, supporting semantic search, knowledge base construction and offline use for leaf pest and disease recognition.

The technologies are SQLite + FTS5 + sqlite-vec, with inference by a local language model (Qwen 2.5 0.5B GGUF) to give users pest and disease control advice.

[Architecture](rag/architecture.md)

[Prompts](rag/prompts.md)

### SLM fine-tuning

[Fine-tuning a citrus pest and disease Qwen2.5-0.5B model with LLaMA-Factory](rag/slm_finetuning_manual.md)

[Pest and disease knowledge training dataset](rag/pest_knowledge_training_dataset.md)

[Discussion of SLM generation metrics](rag/slm_generation_metrics.md)

## System testing and evaluation

All on-device measurements: TFLite benchmarks, mobile RAG/LLM measurements, RAGAs evaluation.

[RAGAs evaluation experiment report for citrus pests and diseases](system_testing/citrus_rag_ragas_evaluation.md)

[YOLO26-large FP16 TFLite on-device benchmark report](system_testing/yolo26l_fp16_benchmark.md)

[YOLO26-nano FP16 TFLite on-device benchmark report](system_testing/yolo26n_fp16_benchmark.md)

[YOLO26-nano+P2 FP16 TFLite on-device benchmark report](system_testing/yolo26n_p2_fp16_benchmark.md)

[TFLite Mobile Benchmark performance report for all models](system_testing/all_models_tflite_benchmark.md)

[YOLO26-nano-P2 export parameters and mobile latency sweep report](system_testing/yolo26n_p2_export_params_benchmark.md)

[YOLO26-nano-P2 real-time recognition adoption threshold on-device test report](system_testing/yolo26n_p2_realtime_gate_benchmark.md)

[YOLO26-nano-P2 real-time recognition threshold on Dimensity 8300](system_testing/yolo26n_p2_dimensity8300_benchmark.md)

[YOLO26-nano-P2 real-time recognition threshold on Snapdragon 8 Gen 2](system_testing/yolo26n_p2_snapdragon8gen2_benchmark.md)

[YOLO26-nano-P2 real-time recognition on three platforms: combined report](system_testing/yolo26n_p2_three_platforms_benchmark.md)

[Mobile offline RAG and LLM performance report (complete 4-thread and 6-thread data)](system_testing/20260729_mobile_rag_benchmark.md)

[Five-stage cumulative ablation study of on-device RAG for citrus pests and diseases](system_testing/20260924_citrus_rag_ablation_study.md)

[Answer quality comparison of Qwen2.5-0.5B SFT v5 and SFT v6](system_testing/qwen25_05b_sft_v5_vs_v6_comparison.md)

[Answer quality comparison of Qwen2.5-0.5B SFT v6 and the SFT v6.1 candidate](system_testing/qwen25_05b_sft_v6_vs_v61_comparison.md)

[Multi-seed acceptance comparison of Qwen2.5-0.5B SFT v6 and SFT v6.1 Q8_0](system_testing/qwen25_05b_sft_v6_vs_v61_q8_comparison.md)

[Interim evaluation of Qwen2.5-0.5B SFT v6.1 Q8_0 and RAG retrieval](system_testing/qwen25_05b_sft_v61_q8_benchmark.md)

[Answer quality comparison of Qwen2.5-0.5B SFT v6.1 and fine-tuned Gemma 3 1B / Gemma 4 E2B](system_testing/qwen25_05b_sft_v61_vs_gemma_sft_comparison.md)

[Gemma 3 1B / Gemma 4 E2B urgent additional test results (Word)](system_testing/20261009_gemma_sft_emergency_test.docx), [PDF](system_testing/20261009_gemma_sft_emergency_test.pdf)

[On-device test of installing the OneLeaf APK bundled with Qwen2.5-0.5B SFT v6.1 Q8_0 and copying it on first launch](system_testing/qwen25_05b_sft_v61_q8_bundled_apk_benchmark.md)

[Qwen2.5-0.5B SFT v6.1 Q8_0 follow-up questions: no memory vs last turn](system_testing/qwen25_05b_sft_v61_q8_no_memory_vs_last_turn_comparison.md)

[Pre-delivery regression test of OneLeaf app 1.0.0 (Qwen2.5-0.5B SFT v6.1 Q8_0)](system_testing/qwen25_05b_sft_v61_q8_app_v1_regression_benchmark.md)

[Regression test of OneLeaf app 1.0.0 (Qwen2.5-0.5B SFT v6.1 Q8_0) on a Snapdragon 662 phone](system_testing/qwen25_05b_sft_v61_q8_app_v1_snapdragon662_benchmark.md)

[Answer quality comparison of Qwen2.5-0.5B SFT v6.1 Q8_0 and Gemma 4 E2B Q4_K_M on a Dimensity 8300 tablet](system_testing/qwen25_05b_sft_v61_q8_vs_gemma4_e2b_q4_dimensity8300_comparison.md)

## Performance metrics

Only the definitions of the performance metrics: name, formula, unit, evaluation method. For measured values see [System testing and evaluation](#system-testing-and-evaluation).

[Performance metric definitions and evaluation methods](metrics/metric_definitions_and_methods.md)

## Dataset analysis

Size, class distribution, train/valid/test split, augmentation and annotation quality statistics of the datasets.

[Datasets_YOLO26_v2 comprehensive statistics and analysis](dataset_analysis/yolo26_v2_dataset_stats.md)

[Datasets_YOLO26_v5 statistics and engineering conventions](dataset_analysis/yolo26_v5_dataset_stats.md)

[Datasets_YOLO26_v5.7 statistics and annotation consistency](dataset_analysis/yolo26_v5-7_dataset_stats.md)

## Progress reports

Cross-module stage summaries: updates, status and next steps of each work stream over a period. Only conclusions are quoted; the full data stays in each chapter's original reports.

[OneLeaf progress report (2026-10-14): LLM, RAG and app](progress_reports/20261014_weekly_report.md)

[OneLeaf progress report (2026-10-18): app 0.9.5 to 1.0.0 delivery](progress_reports/20261018_weekly_report.md)

## TAAI 2026

The submitted manuscript and revision notes of the TAAI 2026 domestic paper; the data cited in the paper stays in each chapter's original reports and is only quoted here.

[Revision notes of the TAAI 2026 domestic paper (Chinese version)](TAAI2026/paper_revision_notes.md)

[Revised Chinese manuscript (Word)](TAAI2026/taai2026-domestic-full-paper.docx)

[Revised Chinese manuscript, LaTeX source](TAAI2026/taai2026-domestic-full-paper.tex)

## References

External papers and open-source project references; the project's own outputs are not here.

[Literature review](references/literature_review.md)

[Open-source project references](references/open_source_references.md)

[One-stop platform service application plan (PDF)](references/%E4%B8%80%E7%AB%99%E5%BC%8F%E5%B9%B3%E8%87%BA%E6%9C%8D%E5%8B%99%E6%87%89%E7%94%A8%E8%A6%8F%E5%8A%83.pdf)

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# 植物病蟲害辨識 (115資工四A)

## 總覽

柑橘病蟲害端側辨識與離線 RAG 防治決策系統的研究報告主體。各章職責界線見 [`.agent/SPECIFICATION.md`](../.agent/SPECIFICATION.md) §2。

系統採端側離線優先設計，三大模組如下：

- **影像辨識**：以 YOLO26 系列（含 Nano / Nano-P2 / Large）訓練柑橘葉部病蟲害偵測模型，量化為 TFLite FP16 後部署至手機。
- **RAG 向量資料庫**：SQLite + FTS5 + sqlite-vec 建構本地向量檢索，搭配 LLaMA-Factory 微調的 Qwen2.5-0.5B GGUF 小語言模型，離線產生防治建議。
- **行動端應用程式**：以 Flutter 開發 Android / iOS App，整合上述兩個模組。

| 章節 | 內容 |
| --- | --- |
| [行動端應用程式開發](#行動端應用程式開發) | Flutter 專案結構、需求分析、UML |
| [病蟲害辨識模型](#病蟲害辨識模型) | 模型訓練數據報告、YOLO26 各版本比較、v8/v5 比較、v5.7 訓練評估與交付、開發週報 |
| [RAG向量資料庫](#rag向量資料庫) | 架構設計、提示詞、手機效能測試、SLM 微調與訓練資料集 |
| [系統測試與評估](#系統測試與評估) | 各模型 TFLite benchmark 報告、匯出參數與行動端延遲掃描、即時辨識採用門檻（含高階裝置） |
| [效能指標評估](#效能指標評估) | 影像辨識與 RAG/SLM 模組的效能指標定義 |
| [資料集分析](#資料集分析) | 資料集統計報告、標註一致性量測 |
| [階段性報告](#階段性報告) | 跨模組的階段總結：各期的更新、現況與下一步 |
| [TAAI2026](#taai2026) | TAAI 2026 國內論文中文版修訂稿（Word、LaTeX）與修訂說明 |
| [參考文獻與參考資料](#參考文獻與參考資料) | 論文文獻、開源專案參考 |

## 行動端應用程式開發

App 需求、UML、Flutter 實作與整合；模型與 RAG 的內部設計不放在本章。

本專題之使用者操作介面將部屬於行動裝置上。

並且使用 Flutter 作為軟體開發框架，開發 Android 和 IOS 平台的應用程式。 

[需求分析](mobile_app/requirements_analysis.md)

[UML](mobile_app/UML.md)

[Flutter 實作與模組整合](mobile_app/flutter_implementation.md)

[OneLeaf App 模組拆分與正式簽章](mobile_app/module_split_and_signing.md)

[OneLeaf App 品牌圖示與平板雙欄版面](mobile_app/branding_and_tablet_layout.md)

## 病蟲害辨識模型

偵測模型的訓練與版本比較：超參數、收斂曲線、mAP / PR / 混淆矩陣。資料集統計請見〈[資料集分析](#資料集分析)〉。

[模型訓練數據報告](detection_model/20260714_all_models_training_metrics.md)

[柑橘病蟲害 YOLO26n-P2 模型訓練成效技術報告](detection_model/20260729_yolo26n_p2_training_report.md)

[柑橘病蟲害 YOLO26n-P2 (v8) 模型訓練成效評估報告](detection_model/yolo26n_p2_v8_training_report.md)

[YOLO26 Nano P2 模型效能評測與對比報告 (v2 vs v3)](detection_model/yolo26n_p2_v2_vs_v3_comparison.md)

[v5 與 v8 訓練成效數據比較報告（YOLO26n_P2_Citrus_MuSGD_v5-2 vs YOLO26n_P2_Citrus_MuSGD_v8）](detection_model/yolo26n_p2_v5_vs_v8_comparison.md)

[柑橘病蟲害辨識階段性進度週報（2026-08-25）](detection_model/20260825_weekly_report.md)

[柑橘病蟲害辨識階段性進度週報（2026-09-07）](detection_model/20260907_weekly_report.md)

[柑橘病蟲害 YOLO26-nano-P2 v13 訓練評估與交付報告](detection_model/20260913_yolo26n_p2_training_report.md)

[柑橘病蟲害辨識階段性進度週報（2026-09-13）](detection_model/20260913_weekly_report.md)

## RAG向量資料庫

為 Android 裝置打造本地優先的向量資料庫與 RAG 系統，支援樹葉病蟲害辨識的語意搜尋、知識庫建立與離線使用。

使用的技術為 SQLite + FTS5 + sqlite-vec，並且搭配本地大語言模型（Qwen 2.5 0.5B  GGUF）推理，提供使用者病蟲害防治建議。

[架構設計](rag/architecture.md)

[提示詞](rag/prompts.md)

### SLM 模型微調

[使用 LLaMA-Factory 微調 Qwen2.5-0.5B 柑橘病蟲害專用模型](rag/slm_finetuning_manual.md)

[病蟲害知識訓練資料集](rag/pest_knowledge_training_dataset.md)

[探討 SLM 生成結果指標](rag/slm_generation_metrics.md)

## 系統測試與評估

所有實機實測數據：TFLite benchmark、行動端 RAG/LLM 實測、RAGAs 評估。

[柑橘病蟲害 RAGAs 評估實驗報告](system_testing/citrus_rag_ragas_evaluation.md)

[YOLO26-large FP16 TFLite 行動端實機基準測試報告](system_testing/yolo26l_fp16_benchmark.md)

[YOLO26-nano FP16 TFLite 行動端實機基準測試報告](system_testing/yolo26n_fp16_benchmark.md)

[YOLO26-nano+P2 FP16 TFLite 行動端實機基準測試報告](system_testing/yolo26n_p2_fp16_benchmark.md)

[全模型 TFLite Mobile Benchmark 效能測試報告](system_testing/all_models_tflite_benchmark.md)

[YOLO26-nano-P2 匯出參數與行動端延遲全面掃描報告](system_testing/yolo26n_p2_export_params_benchmark.md)

[YOLO26-nano-P2 即時辨識採用門檻實機測試報告](system_testing/yolo26n_p2_realtime_gate_benchmark.md)

[YOLO26-nano-P2 天璣 8300 即時辨識門檻實機測試報告](system_testing/yolo26n_p2_dimensity8300_benchmark.md)

[YOLO26-nano-P2 Snapdragon 8 Gen 2 即時辨識門檻實機測試報告](system_testing/yolo26n_p2_snapdragon8gen2_benchmark.md)

[YOLO26-nano-P2 三平台即時辨識實機測試整合報告](system_testing/yolo26n_p2_three_platforms_benchmark.md)

[行動端離線 RAG 與 LLM 效能測試報告 (含 4-Threads 與 6-Threads 完整數據)](system_testing/20260729_mobile_rag_benchmark.md)

[柑橘病蟲害端側 RAG 五階段累加式消融實驗報告](system_testing/20260924_citrus_rag_ablation_study.md)

[Qwen2.5-0.5B SFT v5 與 SFT v6 回答品質比較報告](system_testing/qwen25_05b_sft_v5_vs_v6_comparison.md)

[Qwen2.5-0.5B SFT v6 與 SFT v6.1 候選模型回答品質比較報告](system_testing/qwen25_05b_sft_v6_vs_v61_comparison.md)

[Qwen2.5-0.5B SFT v6 與 SFT v6.1 Q8_0 多種子驗收比較報告](system_testing/qwen25_05b_sft_v6_vs_v61_q8_comparison.md)

[Qwen2.5-0.5B SFT v6.1 Q8_0 與 RAG 檢索階段性評測報告](system_testing/qwen25_05b_sft_v61_q8_benchmark.md)

[Qwen2.5-0.5B SFT v6.1 與 Gemma 3 1B／Gemma 4 E2B 微調模型回答品質比較報告](system_testing/qwen25_05b_sft_v61_vs_gemma_sft_comparison.md)

[Gemma 3 1B／Gemma 4 E2B 緊急加測結果說明（Word）](system_testing/20261009_gemma_sft_emergency_test.docx)、[PDF](system_testing/20261009_gemma_sft_emergency_test.pdf)

[OneLeaf App 內含 Qwen2.5-0.5B SFT v6.1 Q8_0 之 APK 安裝與首次啟動複製實機測試報告](system_testing/qwen25_05b_sft_v61_q8_bundled_apk_benchmark.md)

[Qwen2.5-0.5B SFT v6.1 Q8_0 追問不帶記憶與帶最近一輪比較報告](system_testing/qwen25_05b_sft_v61_q8_no_memory_vs_last_turn_comparison.md)

[OneLeaf App 1.0.0（Qwen2.5-0.5B SFT v6.1 Q8_0）交付前回歸實機測試報告](system_testing/qwen25_05b_sft_v61_q8_app_v1_regression_benchmark.md)

[OneLeaf App 1.0.0（Qwen2.5-0.5B SFT v6.1 Q8_0）Snapdragon 662 手機回歸實機測試報告](system_testing/qwen25_05b_sft_v61_q8_app_v1_snapdragon662_benchmark.md)

[Qwen2.5-0.5B SFT v6.1 Q8_0 與 Gemma 4 E2B Q4_K_M 天璣 8300 平板回答品質比較報告](system_testing/qwen25_05b_sft_v61_q8_vs_gemma4_e2b_q4_dimensity8300_comparison.md)

## 效能指標評估

只放效能指標的定義：名稱、公式、單位、評測方法。實測數值請見〈[系統測試與評估](#系統測試與評估)〉。

[效能指標定義與評測方法](metrics/metric_definitions_and_methods.md)

## 資料集分析

資料集本身的規模、類別分佈、train/valid/test 劃分、增廣與標註品質統計。

[Datasets_YOLO26_v2 數據集全方位統計與分析報告](dataset_analysis/yolo26_v2_dataset_stats.md)

[Datasets_YOLO26_v5 資料集統計與工程規範報告](dataset_analysis/yolo26_v5_dataset_stats.md)

[Datasets_YOLO26_v5.7 資料集統計與標註一致性報告](dataset_analysis/yolo26_v5-7_dataset_stats.md)

## 階段性報告

跨模組的階段總結：一段期間內各工作線的更新、現況與下一步。只引用結論，完整數據留在各章原報告。

[一葉知病階段性進度報告（2026-10-14）：LLM、RAG 與 App](progress_reports/20261014_weekly_report.md)

[一葉知病階段性進度報告（2026-10-18）：App 0.9.5 至 1.0.0 交付](progress_reports/20261018_weekly_report.md)

## TAAI2026

TAAI 2026 國內論文的投稿稿件與修訂說明；論文引用的數據留在各章原報告，本章只引用。

[TAAI 2026 國內論文（中文版）修訂說明](TAAI2026/paper_revision_notes.md)

[中文版修訂稿（Word）](TAAI2026/taai2026-domestic-full-paper.docx)

[中文版修訂稿 LaTeX 原始檔](TAAI2026/taai2026-domestic-full-paper.tex)

## 參考文獻與參考資料

外部論文與開源專案參考，不放專題自身的產出。

[學術文獻回顧](references/literature_review.md)

[開源專案參考](references/open_source_references.md)

[一站式平臺服務應用規劃.pdf](references/%E4%B8%80%E7%AB%99%E5%BC%8F%E5%B9%B3%E8%87%BA%E6%9C%8D%E5%8B%99%E6%87%89%E7%94%A8%E8%A6%8F%E5%8A%83.pdf)
