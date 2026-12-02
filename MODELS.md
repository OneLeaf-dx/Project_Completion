# 模型檔

GitHub 單檔上限 100 MB，因此語言模型與 App 安裝檔不放在儲存庫內，改放在雲端硬碟，下載連結見 [Release `v1.0.0`](https://github.com/OneLeaf-dx/Project_Completion/releases/tag/v1.0.0)，以下列 SHA-256 核對。

## 語言模型（LLM）

| 檔案 | 大小 | 用途 | 取得位置 | SHA-256 |
| --- | --- | --- | --- | --- |
| `citrus-slm-v6.1-q8_0.gguf` | 531,067,872 B | App 1.0.0 預設模型 | 雲端硬碟 `02_models/LLM/` | `ef8e0a52ad78eeac496350192c63abaf34979ccc17119819e90b0b452c633869` |
| `citrus-slm-v6.1-q4_k_m.gguf` | 397,807,584 B | 同一次微調的 Q4_K_M 量化，對照用 | 雲端硬碟 `02_models/LLM/` | `00082065c06fc36c0c0ddda1b9c4b24d78e5edb10fbc21b9791aa4d0aa8302fc` |

底模型為 Qwen2.5-0.5B-Instruct，以 LoRA 微調後轉 GGUF，依原模型採 Apache 2.0 授權。訓練資料與流程見 [`app/tools/sft/`](app/tools/sft/)，摘要見 [`llm/README.md`](llm/README.md)。App 匯入模型時以 SHA-256 比對已知檔案（`app/lib/llm_models.dart`）。

## 影像辨識（v13）

儲存庫內 [`detection/weight/v13/`](detection/weight/v13/) 已含下列檔案；雲端硬碟 `02_models/detection_v13/` 另存一份。

| 檔案 | 說明 | SHA-256 |
| --- | --- | --- |
| `v13_last.pt` | 交付版 YOLO 權重（對外報告採用 last） | `8d6a2fd928d9544e9b24dc5aff73ddd3a7336199ccb3de0be7bf817268e6825d` |
| `v13_best.pt` | 同一次訓練的 best | `6c710f9ea0e8566fe07cc91ecd91e1480e577dd1efc37822881c5445c253a7fc` |
| `v13__fp32__i640__e2e1.tflite` | App 使用的 TFLite（fp32、640×640） | `2524602c1212e288f42b47d928facd0f828e9aa59b16e63e2ce232be19a3f297` |
| `v13__fp32__i320__e2e1.tflite` | fp32、320×320 | `0078731d3e9109afcaf99e7787184d610db6dfde07751404ef08afa3f91b8348` |
| `v13__w8a32__i640__e2e1.tflite` | 權重 int8、640×640 | `8bd6af93972011ace0fec79e73030a0f3a8f47631386ec39d099350b2bdcee84` |
| `v13__fp32__i640__e2e1.onnx` | ONNX、640×640 | `64f48dc346bdc83624b2df16082dbe6961271a0ac307c9bd669a2bbc6b599737` |
| `v13__fp32__i320__e2e1.onnx` | ONNX、320×320 | `a9caffab2245ed00950b5a2fc3034851190b668df95e463882bfc8282691456f` |

v8～v12 等開發期間的權重未放入本快照。以上權重以 Ultralytics YOLO 訓練，採 AGPL-3.0（見 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)）。

## App 安裝檔

| 檔案 | 大小 | 取得位置 | SHA-256 |
| --- | --- | --- | --- |
| `OneLeaf-1.0.0-with-model.apk` | 600,411,506 B | 雲端硬碟 `04_app_apk/` | `2bc05102c391ee1fa972d7fc258aa48b74fb4b6933a9e35f91aeefde09f48d43` |
| `OneLeaf-1.0.0.apk` | 69,343,481 B | 雲端硬碟 `04_app_apk/` | `c4b2c8978a56fedd944a5ff2cf3bebb27ada1751dba1eb08d9cf268c0098601e` |

APK 以正式金鑰簽章（CN=OneLeaf, O=OneLeaf-dx, C=TW），憑證 SHA-256 記在 [`app/tools/release/release_cert.sha256`](app/tools/release/release_cert.sha256)。金鑰不在儲存庫內。
