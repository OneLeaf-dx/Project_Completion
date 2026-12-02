<a id="english"></a>

**English** | [中文](#zh-tw)

# Licenses and third-party notices

## Licenses of this repository

| What | License | File |
| --- | --- | --- |
| Source code, scripts, configuration and everything not listed below | MIT | [`LICENSE`](LICENSE) |
| Documents and figures written by the project team: [`docs/`](docs/), [`detection/docs/`](detection/docs/), [`detection/Benchmark/report/`](detection/Benchmark/report/) | CC BY 4.0 | [`LICENSE-docs`](LICENSE-docs) |
| Detection model weights and the Ultralytics architecture file (see below) | AGPL-3.0 | — |
| Excerpts from external sources inside the knowledge base (see below) | Terms of each source | — |

When reusing material under CC BY 4.0, please credit: OneLeaf-dx (Cheng-Yan Cai, You-Jia Huang, Chen-En Chien, Yuan-Chin Tu), *OneLeaf: Offline Citrus Pest and Disease Recognition with Control Advice*, 2026, with a link to this repository.

## Third-party material

### Ultralytics YOLO (AGPL-3.0)

- [`detection/Train Code/yolo26-p2.yaml`](detection/Train%20Code/yolo26-p2.yaml) is a copy of the official Ultralytics architecture file and keeps its AGPL-3.0 license header.
- The detection model was trained with Ultralytics YOLO26 (`ultralytics==8.4.121`). Ultralytics states that models trained with its software fall under AGPL-3.0 unless an enterprise license is held, so the v13 weights are provided under **AGPL-3.0**: [`detection/weight/v13/`](detection/weight/v13/) (`.pt`, `.onnx`, `.tflite`) and [`app/assets/models/`](app/assets/models/) (`.tflite`). The release APKs contain these `.tflite` files; their complete source is this repository.
- License text: <https://www.gnu.org/licenses/agpl-3.0.html>; Ultralytics licensing: <https://www.ultralytics.com/license>.
- Scripts in this repository that import `ultralytics` do not include its code; installing it is the user's step and subject to its license.

### Qwen2.5-0.5B-Instruct (Apache 2.0)

The language model `citrus-slm` v6.1 (GGUF, distributed through GitHub Releases and Google Drive, not in this repository; the `-with-model` APK also contains it) is a LoRA fine-tune of [Qwen/Qwen2.5-0.5B-Instruct](https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct), which is licensed under the Apache License 2.0 (<https://www.apache.org/licenses/LICENSE-2.0>). The fine-tuned model is distributed under the same license, with this notice: *based on Qwen2.5-0.5B-Instruct, Copyright Alibaba Cloud; modified by fine-tuning on the project's citrus pest and disease Q&A data.*

### Knowledge base excerpts

The knowledge base files (`app/assets/knowledge/`, `rag/knowledge-base-eval/data/knowledge/`, `rag/mobile-prototype/assets/knowledge/`) and the training and evaluation data derived from them (`app/tools/sft/`, `rag/knowledge-base-eval/data/`) summarize and quote material from Taiwanese agricultural agencies and other publications. Every source is listed with its publisher and URL in `sources.json`.

- The chunks' own wording, structure and selection are the team's work under CC BY 4.0.
- Quoted excerpts remain under the terms of their sources and are not relicensed here. The Agriculture Knowledge Portal (農業知識入口網) publishes under CC BY 4.0; for other agencies' documents and the University of Florida IFAS Extension publications, check each source's terms before reuse.
- Pesticide information reflects the registrations checked in September–October 2026; always follow the current registration and product label.

### Dataset

The image dataset (including images provided by the Ministry of Agriculture) is **not** in this repository and is not licensed by it; see [`DATA.md`](DATA.md).

### Other

- Flutter platform folders (`android/`, `ios/`, `web/`, etc. under `app/` and `rag/mobile-prototype/`) start from Flutter's project templates (BSD-3-Clause, <https://github.com/flutter/flutter/blob/HEAD/LICENSE>).
- The app's third-party packages (`pubspec.yaml`), the llama.cpp library built by `llama_flutter_android` (MIT) and Python dependencies are not vendored; they keep their own licenses.

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# 授權與第三方聲明

## 本儲存庫的授權

| 內容 | 授權 | 檔案 |
| --- | --- | --- |
| 原始碼、腳本、設定檔，以及下方未列出的所有內容 | MIT | [`LICENSE`](LICENSE) |
| 專題團隊撰寫的文件與圖表：[`docs/`](docs/)、[`detection/docs/`](detection/docs/)、[`detection/Benchmark/report/`](detection/Benchmark/report/) | CC BY 4.0 | [`LICENSE-docs`](LICENSE-docs) |
| 偵測模型權重與 Ultralytics 架構檔（見下方） | AGPL-3.0 | — |
| 知識庫中引用的外部來源摘錄（見下方） | 依各來源規定 | — |

再利用 CC BY 4.0 的內容時，請標示：OneLeaf-dx（Cheng-Yan Cai、You-Jia Huang、Chen-En Chien、Yuan-Chin Tu），《一葉知病 OneLeaf：柑橘病蟲害離線辨識與防治諮詢》，2026，並附上本儲存庫連結。

## 第三方內容

### Ultralytics YOLO（AGPL-3.0）

- [`detection/Train Code/yolo26-p2.yaml`](detection/Train%20Code/yolo26-p2.yaml) 是 Ultralytics 官方架構檔的複本，保留其 AGPL-3.0 授權標頭。
- 偵測模型以 Ultralytics YOLO26（`ultralytics==8.4.121`）訓練。Ultralytics 表示，以其軟體訓練的模型除非取得企業授權，否則適用 AGPL-3.0，因此 v13 權重以 **AGPL-3.0** 提供：[`detection/weight/v13/`](detection/weight/v13/)（`.pt`、`.onnx`、`.tflite`）與 [`app/assets/models/`](app/assets/models/)（`.tflite`）。發布的 APK 內含這些 `.tflite`，完整原始碼即本儲存庫。
- 授權全文：<https://www.gnu.org/licenses/agpl-3.0.html>；Ultralytics 授權說明：<https://www.ultralytics.com/license>。
- 本儲存庫中 import `ultralytics` 的腳本不包含其程式碼；安裝該套件由使用者自行進行，並受其授權約束。

### Qwen2.5-0.5B-Instruct（Apache 2.0）

語言模型 `citrus-slm` v6.1（GGUF，經 GitHub Releases 與 Google 雲端硬碟發布，不在本儲存庫；`-with-model` APK 也內含此模型）是 [Qwen/Qwen2.5-0.5B-Instruct](https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct) 的 LoRA 微調，原模型採 Apache License 2.0（<https://www.apache.org/licenses/LICENSE-2.0>）。微調後的模型以相同授權發布，並附聲明：*以 Qwen2.5-0.5B-Instruct（Copyright Alibaba Cloud）為基礎，經本專題的柑橘病蟲害問答資料微調修改。*

### 知識庫摘錄

知識庫檔案（`app/assets/knowledge/`、`rag/knowledge-base-eval/data/knowledge/`、`rag/mobile-prototype/assets/knowledge/`）及由其衍生的訓練與評測資料（`app/tools/sft/`、`rag/knowledge-base-eval/data/`）整理並引用了臺灣農業機關與其他出版品的資料，每個來源的發布單位與網址都列在 `sources.json`。

- 切片本身的文字、結構與選材是團隊的著作，採 CC BY 4.0。
- 引用的原文摘錄仍依各來源的規定，本儲存庫不重新授權。農業知識入口網採 CC BY 4.0；其他機關的文件與美國佛羅里達大學 IFAS Extension 的出版品，再利用前請確認各來源的規定。
- 農藥資訊為 2026 年 9～10 月查核的登記內容；實際用藥請以最新登記與藥劑標示為準。

### 資料集

影像資料集（含農業部提供的影像）**不在**本儲存庫，也不受本儲存庫的授權涵蓋；見 [`DATA.md`](DATA.md)。

### 其他

- Flutter 平台資料夾（`app/` 與 `rag/mobile-prototype/` 下的 `android/`、`ios/`、`web/` 等）源自 Flutter 的專案樣板（BSD-3-Clause，<https://github.com/flutter/flutter/blob/HEAD/LICENSE>）。
- App 的第三方套件（`pubspec.yaml`）、由 `llama_flutter_android` 編譯的 llama.cpp（MIT）與 Python 相依套件都沒有放進本儲存庫，各自依其授權。
