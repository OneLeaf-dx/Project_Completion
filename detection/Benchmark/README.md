<a id="english"></a>

**English** | [中文](#zh-tw)

# Benchmark — on-phone TFLite inference performance

Measures the inference latency of `.tflite` models on physical Android devices, to answer a question this project had
**no way of answering** until now: does the model actually run on a phone?

**Deployment target: 30 FPS ±5, i.e. 28.6–40 ms per frame.**

---

## 0. Where this comes from

Merged from [`DreamOver9183/TFLite_Benchmark_skills`](https://github.com/DreamOver9183/TFLite_Benchmark_skills),
upstream commit `694b95f` (2026-07-21).

**Not a submodule**: the files were copied in as ordinary files, as requested ("keep it in the same repo from now on").
Later upstream updates have to be compared and merged by hand.

### What changed in the merge

| Upstream | This project | Reason |
| --- | --- | --- |
| `tools/` | **`Benchmark/platform-tools/`** | The project root already has `tools/` (19 Python scripts); **the names would collide** |
| `.agents/skills/tflite_mobile_benchmark/` | **`.claude/skills/tflite_mobile_benchmark/`** | Claude Code loads skills only from `.claude/skills/` |
| `.agents/AGENTS.md` | **`Benchmark/AGENTS.md`** | `.agents/` is in this project's `.gitignore` |
| Working root = benchmark repo root | **Project root** | One repo has only one root |

> These paths were rewritten in **115 places** across the skill and documents.
> If you still see `.\tools\adb.exe` anywhere, it was missed — **in this project it points to the wrong directory**.

`.gitignore` also has a whitelist for this (`.claude/*` + `!.claude/skills/`);
the comment is there, read it before changing anything.

(In the close-out snapshot, the agent files — `.claude/skills/` and `Benchmark/AGENTS.md` — are not included.)

---

## 1. Layout

```
Benchmark/
├── README.md                    ← this document
├── AGENTS.md                    ← agent boundaries (three tiers)
├── Benchmark_process.md         ← manual procedure (PowerShell / CMD versions)
├── platform-tools/              ← ADB toolkit, version-controlled, usable right after clone
│   ├── adb.exe
│   └── android_aarch64_benchmark_model.apk
├── export/                      ← Docker export pipeline .pt → .tflite (added by this project)
├── Model/                       ← .tflite files to test (*.tflite is gitignored)
└── report/                      ← measurement reports
    └── report_sample.md         ← format template (read-only)
```

The skill itself is in `.claude/skills/tflite_mobile_benchmark/`; saying
"run the benchmark" or "measure FPS" to Claude Code triggers it.

---

## 2. Pre-checks

```bash
./Benchmark/platform-tools/adb.exe devices -l
```

| Output | Meaning | What to do |
| --- | --- | --- |
| `<id> device` | Ready to start | — |
| `<id> unauthorized` | The phone has not accepted USB debugging | **Tap "Allow" on the phone screen and tick "Always allow"** |
| `<id> offline` | Connection problem | Unplug and replug USB |
| Header line only | No device detected | Make sure USB is in "file transfer" mode and USB debugging is on in developer options |

The authorization dialog appears only on an **unlocked** phone screen. After authorizing, run the command again to confirm it shows `device`.

---

## 3. This project's measurement protocol (differs from the upstream default)

The upstream skill measures **CPU only** by default. This project measures **two settings per model**, because the two numbers answer different questions:

| Setting | Parameters | What it answers |
| --- | --- | --- |
| **CPU-only 4T** | `--num_threads=4 --use_gpu=false --use_nnapi=false` | **Floor FPS.** Decision thresholds use this one, because it does not depend on any device-specific accelerator |
| **Delegate** | `--use_gpu=true` or `--use_nnapi=true` | **Deployment FPS.** The "node replacement ratio" is recorded as well |

Both use `--num_runs=25`.

> **Check the node replacement ratio; do not assume it.** YOLO26 is `end2end=True` (NMS-free) and its detection head contains topk.
> If such operators are not supported by the delegate, the whole segment falls back to the CPU — delegate FPS **can be worse than pure CPU**.
> This is a fact to be measured, not something that can be inferred.

Log parsing and the report format follow the upstream rules; see
[`.claude/skills/tflite_mobile_benchmark/references/log_parsing_guide.md`](../.claude/skills/tflite_mobile_benchmark/references/log_parsing_guide.md).

---

## 4. Where the models come from

`Model/` starts empty. This project's `.pt` weights must first be converted to `.tflite`:

see [`export/README.md`](export/README.md).

**Short version**: conversion fails on Windows (ultralytics' litert export has the platform check
`assert MACOS or (LINUX and not ARM64)`), so it runs in a
`linux/amd64` Docker image. **Do not take the ONNX → saved_model route**;
the reasons are in the comments of `export/requirements.txt`.

---

## 5. Known limitations

- Only **AArch64 (ARM64)** Android devices are supported
- Measurements are affected by device temperature and background apps. When several models are measured in a row, later ones are usually slower;
  models to be compared should be **re-run interleaved** rather than one after another
- Large models (>50 MB) take more than 60 seconds to give a result

---

## 6. Original upstream documentation

`README_upstream.md` keeps the original upstream README. **Its paths are wrong for this project**;
it is kept only to trace the source. For daily use, always follow this document.

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# Benchmark — 手機端 TFLite 推論效能量測

在實體 Android 裝置上量測 `.tflite` 模型的推論延遲，用來回答一個本專案到目前為止
**沒有能力回答**的問題：這個模型放到手機上跑得動嗎？

**部署目標：30 FPS ±5，即每張 28.6–40 ms。**

---

## 0. 這份東西從哪來

由 [`DreamOver9183/TFLite_Benchmark_skills`](https://github.com/DreamOver9183/TFLite_Benchmark_skills)
合併而來，上游 commit `694b95f`（2026-07-21）。

**不是 submodule**，是複製進來的一般檔案——依使用者要求「以後作為同 repo」。
上游後續若有更新，需手動比對合併。

### 合併時改了什麼

| 上游 | 本專案 | 原因 |
| --- | --- | --- |
| `tools/` | **`Benchmark/platform-tools/`** | 本專案根目錄已有 `tools/`（19 支 Python 腳本），**會撞名** |
| `.agents/skills/tflite_mobile_benchmark/` | **`.claude/skills/tflite_mobile_benchmark/`** | Claude Code 只從 `.claude/skills/` 載入 |
| `.agents/AGENTS.md` | **`Benchmark/AGENTS.md`** | `.agents/` 在本專案的 `.gitignore` 裡 |
| 工作根目錄 = benchmark repo 根 | **專案根目錄** | 同 repo 後只有一個根 |

> 上述路徑在 skill 與文件內共改寫 **115 處**。
> 若你看到任何地方還寫著 `.\tools\adb.exe`，那是漏網的，**它在本專案指向錯的目錄**。

`.gitignore` 也為此開了一個白名單（`.claude/*` ＋ `!.claude/skills/`）——
註解寫在那裡，改動前先讀。

---

## 1. 目錄

```
Benchmark/
├── README.md                    ← 本文件
├── AGENTS.md                    ← Agent 行為邊界（三層）
├── Benchmark_process.md         ← 手動執行流程（PowerShell / CMD 兩版）
├── platform-tools/              ← ADB 工具包，已進版控，clone 下來即可用
│   ├── adb.exe
│   └── android_aarch64_benchmark_model.apk
├── export/                      ← .pt → .tflite 的 Docker 匯出管線（本專案新增）
├── Model/                       ← 待測的 .tflite（*.tflite 已 gitignore）
└── report/                      ← 量測報告
    └── report_sample.md         ← 格式範本（唯讀）
```

Skill 本體在 `.claude/skills/tflite_mobile_benchmark/`，對 Claude Code 說
「跑 benchmark」「測 FPS」即會觸發。

---

## 2. 前置檢查

```bash
./Benchmark/platform-tools/adb.exe devices -l
```

| 輸出 | 意義 | 怎麼辦 |
| --- | --- | --- |
| `<id> device` | 可以開始 | — |
| `<id> unauthorized` | 手機沒有接受 USB 偵錯授權 | **在手機螢幕上按「允許」並勾選「一律允許」** |
| `<id> offline` | 連線異常 | 重新插拔 USB |
| 只有標題列 | 沒偵測到裝置 | 確認 USB 為「檔案傳輸」模式、開發者選項已開 USB 偵錯 |

授權對話框只會出現在**已解鎖**的手機螢幕上。授權後再跑一次上面的指令確認變成 `device`。

---

## 3. 本專案的量測協定（與上游預設不同）

上游 skill 的預設是**只量 CPU**。本專案**每個模型量兩組**，因為這兩個數字回答的是不同的問題：

| 設定 | 參數 | 回答什麼 |
| --- | --- | --- |
| **CPU-only 4T** | `--num_threads=4 --use_gpu=false --use_nnapi=false` | **保底 FPS**。決策門檻用這條，因為它不依賴任何裝置專屬的加速器 |
| **Delegate** | `--use_gpu=true` 或 `--use_nnapi=true` | **部署 FPS**。另外記錄「節點替換率」 |

兩組都用 `--num_runs=25`。

> **節點替換率要看，不能假設。** YOLO26 是 `end2end=True`（NMS-free），偵測頭裡含 topk。
> 這類算子若不被 delegate 支援，整段會退回 CPU 執行——delegate 的 FPS **有可能比純 CPU 更差**。
> 這是要量出來的事實，不是可以推論的。

Log 解析與報告格式沿用上游規範，見
[`.claude/skills/tflite_mobile_benchmark/references/log_parsing_guide.md`](../.claude/skills/tflite_mobile_benchmark/references/log_parsing_guide.md)。

---

## 4. 模型從哪來

`Model/` 一開始是空的。本專案的 `.pt` 權重要先轉成 `.tflite`：

見 [`export/README.md`](export/README.md)。

**簡短版**：Windows 上轉不出來（ultralytics 的 litert 匯出有
`assert MACOS or (LINUX and not ARM64)` 的平台檢查），所以走一個
`linux/amd64` 的 Docker 映像。**不要走 ONNX → saved_model 那條路**，
理由寫在 `export/requirements.txt` 的註解裡。

---

## 5. 已知限制

- 只支援 **AArch64 (ARM64)** 的 Android 裝置
- 量測值受機身溫度與背景程式影響。連續量多個模型時，後面的通常比較慢；
  要比較的模型建議**交錯重跑**而不是一次跑完一個
- 大模型（>50 MB）要等 60 秒以上才會出結果

---

## 6. 上游原始說明

`README_upstream.md` 保留了上游 README 的原文，**其中的路徑對本專案是錯的**，
僅供追溯出處時參考。日常使用一律以本文件為準。
