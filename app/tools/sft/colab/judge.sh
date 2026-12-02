#!/usr/bin/env bash
# NLI 裁判忠實度（Qwen2.5-7B，prompt 沿用 citrus-ragas-eval）：開 Colab A100 → 上傳 judge_items.jsonl → 裁判 → 下載 judge_out.jsonl → 一定關機
# 用法（Windows）：wsl -d Ubuntu -- bash "/mnt/d/Claude Code/OneLeaf/APP/tools/sft/colab/judge.sh" runs/<名稱>
# 輸入：<runs/名稱>/judge_items.jsonl（python judge_items.py 產生）；輸出：<runs/名稱>/judge_out.jsonl
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"
W="$(cd "$(dirname "$0")/.." && pwd)"  # tools/sft
RUN="$W/${1:?要給 runs/<名稱>}"
S="judge-$(date +%H%M%S)"
LOG="$RUN/judge.log"
: > "$LOG"
T0=$(date +%s)
say() { echo "[$(( $(date +%s) - T0 ))s] $*" | tee -a "$LOG"; }
stop() { say "關閉 $S"; colab stop -s "$S" < /dev/null >> "$LOG" 2>&1; colab sessions < /dev/null 2>&1 | tr -d '\0' | tee -a "$LOG"; }
trap stop EXIT

say "開機 $S"
colab new -s "$S" --gpu A100 < /dev/null >> "$LOG" 2>&1
colab status -s "$S" < /dev/null 2>&1 | tr -d '\0' | tee -a "$LOG" | grep -q Hardware || { say "開機失敗"; exit 1; }
res=$(colab upload -s "$S" "$RUN/judge_items.jsonl" /content/judge_items.jsonl < /dev/null 2>&1 | tr -d '\0'); echo "$res" >> "$LOG"
grep -q Uploaded <<< "$res" || { say "上傳失敗"; exit 1; }
echo "import os, shutil; os.makedirs('/content/work', exist_ok=True); shutil.move('/content/judge_items.jsonl', '/content/work/judge_items.jsonl'); print('STEP_OK move')" > /tmp/judge_move.py
res=$(colab exec -s "$S" -f /tmp/judge_move.py --timeout 60 < /dev/null 2>&1 | tr -d '\0'); echo "$res" >> "$LOG"
say "裁判中"
res=$(colab exec -s "$S" -f "$W/colab/judge_faithfulness.py" --timeout 5400 < /dev/null 2>&1 | tr -d '\0')
echo "$res" | tee -a "$LOG"
if ! grep -q '^STEP_OK' <<< "$res" || grep -q 'Traceback' <<< "$res"; then say "裁判失敗"; exit 1; fi
colab download -s "$S" /content/work/judge_out.jsonl "$RUN/judge_out.jsonl" < /dev/null >> "$LOG" 2>&1
[ -s "$RUN/judge_out.jsonl" ] || { say "下載失敗"; exit 1; }
say "完成 $(wc -l < "$RUN/judge_out.jsonl") 筆"
