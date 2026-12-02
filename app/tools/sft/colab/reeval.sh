#!/usr/bin/env bash
# 只評測、不訓練：開 Colab A100（用它的 CPU 跑 llama.cpp）→ 分段上傳既有模型 → 評測 → 下載 → 一定關機
# 用法（Windows）：wsl -d Ubuntu -- env MODELS="v6=/mnt/d/…/a.gguf,v6.1-q8_0=/mnt/d/…/b.gguf" EVAL_SET=固定 EVAL_SEEDS=1,2,3,4,5 \
#                  bash "/mnt/d/Claude Code/OneLeaf/APP/tools/sft/colab/reeval.sh" runs/<名稱>
# MODELS 以逗號分隔（wsl.exe 會把分號當成指令分隔），第一個是對照組；EVAL_SET、EVAL_SEEDS 見 step4_eval.py。輸出：<runs/名稱>/eval_out.jsonl、reeval.log
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"
W="$(cd "$(dirname "$0")/.." && pwd)"  # tools/sft
RUN="$W/${1:?要給 runs/<名稱>}"
mkdir -p "$RUN"
S="reeval-$(date +%H%M%S)"
LOG="$RUN/reeval.log"
: > "$LOG"
T0=$(date +%s)
say() { echo "[$(( $(date +%s) - T0 ))s] $*" | tee -a "$LOG"; }
stop() { say "關閉 $S"; colab stop -s "$S" < /dev/null >> "$LOG" 2>&1; colab sessions < /dev/null 2>&1 | tr -d '\0' | tee -a "$LOG"; }
trap stop EXIT
step() {  # 輸出要有行首的 STEP_OK、而且沒有 Traceback 才算成功
  local file="$1" timeout="$2"; shift 2
  say "執行 $file $*"
  local res
  res=$(colab exec -s "$S" -f "$W/colab/$file" --timeout "$timeout" "$@" < /dev/null 2>&1 | tr -d '\0')
  echo "$res" | tee -a "$LOG"
  if ! grep -q '^STEP_OK' <<< "$res" || grep -q 'Traceback' <<< "$res"; then say "失敗：$file"; exit 1; fi
}
up() {  # colab upload 一次 80 MB 以上會失敗，模型檔切 40 MB
  local res
  res=$(colab upload -s "$S" "$1" "$2" < /dev/null 2>&1 | tr -d '\0'); echo "$res" >> "$LOG"
  grep -q Uploaded <<< "$res" || { say "上傳失敗 $1"; exit 1; }
}

say "模型 ${MODELS:?要給 MODELS}；題組 ${EVAL_SET:-全部}；種子 ${EVAL_SEEDS:-42}"
say "開機 $S"
colab new -s "$S" --gpu A100 < /dev/null >> "$LOG" 2>&1
colab status -s "$S" < /dev/null 2>&1 | tr -d '\0' | tee -a "$LOG" | grep -q Hardware || { say "開機失敗"; exit 1; }
step step1_setup.py 900  # 背景編譯 llama.cpp，同時上傳模型
say "上傳"
up "$W/data/eval_prompts.jsonl" /content/eval_prompts.jsonl
SHAS=""; EVAL=""
P=$(mktemp -d)
IFS=';,' read -ra ITEMS <<< "$MODELS"
for item in "${ITEMS[@]}"; do
  name="${item%%=*}"; path="${item#*=}"
  SHAS="$SHAS${SHAS:+;}$name=$(sha256sum < "$path" | cut -d' ' -f1)"
  EVAL="$EVAL${EVAL:+;}$name=/content/work/$name.gguf"
  split -b 40M -d "$path" "$P/$name.part"
done
for f in "$P"/*.part*; do up "$f" "/content/$(basename "$f")"; done
rm -rf "$P"
step join_parts.py 300 --env "JOIN_MODELS=$SHAS"
step wait_build.py 1200
step step4_eval.py 5400 --env "EVAL_MODELS=$EVAL" --env "EVAL_SET=${EVAL_SET:-}" --env "EVAL_SEEDS=${EVAL_SEEDS:-42}"
say "下載"
colab download -s "$S" /content/work/eval_out.jsonl "$RUN/eval_out.jsonl" < /dev/null >> "$LOG" 2>&1
[ -s "$RUN/eval_out.jsonl" ] || { say "下載失敗"; exit 1; }
say "完成 $(wc -l < "$RUN/eval_out.jsonl") 則"
