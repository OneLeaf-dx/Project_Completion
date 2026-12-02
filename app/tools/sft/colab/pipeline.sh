#!/usr/bin/env bash
# citrus-slm 一鍵流程（在 WSL Ubuntu 跑）：開 Colab GPU → 上傳 → 訓練一或多個候選 → GGUF → 和對照模型一起評測 → 下載 → 一定關機
# 用法（Windows）：wsl -d Ubuntu -- bash "/mnt/d/Claude Code/OneLeaf/APP/tools/sft/colab/pipeline.sh" <名稱>
# 設定（環境變數，都有預設值）：
#   TRAIN_FILE   訓練資料，相對 tools/sft（預設 data/train.jsonl）
#   BASE_GGUF    對照模型的 GGUF（預設 v5）；BASE_LABEL 它的標籤（預設 v5）；BASE_SHA256 給了就核對
#   CANDIDATES   空白分隔的「名稱:Hugging Face 底模型:量化格式,…[:訓練設定,…]」（預設 v6:Qwen/Qwen2.5-0.5B-Instruct:Q4_K_M）
#                模型檔叫 citrus-slm-<名稱>-<格式小寫>.gguf；評測標籤 Q4_K_M 用<名稱>，其他格式用<名稱>-<格式小寫>
#                訓練設定是 step2 的環境變數，例如 SFT_TEMPLATE=hf,SFT_MICRO=4（Gemma 用自己的對話格式；評測也會跟著用）
#   DL_SKIP      空白分隔、不下載的模型檔名（只評測；例如手機跑不動的大檔）
#   RESUME_SESSION  接回已上傳、已跑完 step0 的工作階段，從 step1 繼續（colab exec 用戶端卡住、流程被強制結束時用）
#   SKIP_TRAIN=1    和 RESUME_SESSION 一起用：模型檔已經在 VM 上，跳過 step1～3，直接評測與下載
# 輸出：runs/<名稱>/（eval_out.jsonl、模型檔、pipeline.log）
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"
W="$(cd "$(dirname "$0")/.." && pwd)"  # tools/sft
OUT="$W/runs/${1:-run}"
TRAIN_FILE="${TRAIN_FILE:-data/train.jsonl}"
BASE_GGUF="${BASE_GGUF:-/mnt/d/Downloads/citrus-slm-v5-q4_k_m.gguf}"
BASE_LABEL="${BASE_LABEL:-v5}"
BASE_SHA256="${BASE_SHA256:-}"
CANDIDATES="${CANDIDATES:-v6:Qwen/Qwen2.5-0.5B-Instruct:Q4_K_M}"
DL_SKIP="${DL_SKIP:-}"
S="${RESUME_SESSION:-sft-$(date +%H%M%S)}"
CHUNK=40M  # colab upload 一次 80 MB 以上會回 400／500
mkdir -p "$OUT"
LOG="$OUT/pipeline.log"
[ -n "${RESUME_SESSION:-}" ] || : > "$LOG"
T0=$(date +%s)
say() { echo "[$(( $(date +%s) - T0 ))s] $*" | tee -a "$LOG"; }
c() { colab "$@" < /dev/null 2>&1 | tr -d '\0' | tee -a "$LOG"; }
stop() { say "關閉 $S"; colab stop -s "$S" < /dev/null >> "$LOG" 2>&1; colab sessions < /dev/null 2>&1 | tr -d '\0' | tee -a "$LOG"; }
trap stop EXIT

step() {  # step <檔名> <逾時秒數> [--env K=V ...]：輸出要有行首的 STEP_OK、而且沒有 Traceback 才算成功
  local file="$1" timeout="$2"; shift 2
  # colab exec 用戶端偶爾送不出去、一直卡著，VM 上什麼都沒執行（2026-10-08 step1、step4 各一次）。
  # 所以每個步驟第一行先在 VM 寫開始記號；2 分鐘內用 colab ls 看不到記號就結束用戶端重送一次
  local res out pid tries started mark code
  out=$(mktemp)
  for tries in 1 2 3; do
    say "執行 $file $*"
    mark="started-$file-$(date +%s)"
    code="$out.py"
    { echo "import os; os.makedirs('/content/work', exist_ok=True); open('/content/work/$mark', 'w').close()"
      cat "$W/colab/$file"; } > "$code"
    timeout $((timeout + 300)) colab exec -s "$S" -f "$code" --timeout "$timeout" "$@" < /dev/null > "$out" 2>&1 &
    pid=$!
    started=0
    for _ in $(seq 12); do
      sleep 10
      if ! kill -0 "$pid" 2> /dev/null; then started=1; break; fi
      if timeout 60 colab ls -s "$S" /content/work < /dev/null 2> /dev/null | tr -d '\0' | grep -q "$mark"; then started=1; break; fi
    done
    [ "$started" = 1 ] && break
    say "VM 沒有收到 $file，重送"
    kill "$pid" 2> /dev/null; wait "$pid" 2> /dev/null
  done
  wait "$pid"
  res=$(tr -d '\0' < "$out")
  rm -f "$out" "$code"
  echo "$res" | tee -a "$LOG"
  if ! grep -q '^STEP_OK' <<< "$res" || grep -q 'Traceback' <<< "$res"; then say "失敗：$file"; exit 1; fi
}
up() {  # up <本機> <遠端>
  local res
  res=$(colab upload -s "$S" "$1" "$2" < /dev/null 2>&1 | tr -d '\0')
  echo "$res" >> "$LOG"
  grep -q "Uploaded" <<< "$res" || { say "上傳失敗 $1"; exit 1; }
}
down() {  # down <遠端> <本機>
  local res
  res=$(colab download -s "$S" "$1" "$2" < /dev/null 2>&1 | tr -d '\0')
  echo "$res" >> "$LOG"
  [ -s "$2" ] || { say "下載失敗 $1"; exit 1; }
}

say "訓練資料 $TRAIN_FILE；對照 $BASE_LABEL；候選 $CANDIDATES"
c usage
if [ -n "${RESUME_SESSION:-}" ]; then
say "接回 $S，從 step1 繼續"
else
say "開機 $S"
res=$(colab new -s "$S" --gpu A100 < /dev/null 2>&1 | tr -d '\0'); echo "$res" >> "$LOG"
if ! colab status -s "$S" < /dev/null 2>&1 | grep -q "Hardware"; then
  say "A100 開不到，改用 L4"; colab new -s "$S" --gpu L4 < /dev/null >> "$LOG" 2>&1
fi
c status -s "$S"

say "上傳"
up "$W/$TRAIN_FILE" /content/train.jsonl
up "$W/data/eval_prompts.jsonl" /content/eval_prompts.jsonl
P=$(mktemp -d)
split -b "$CHUNK" -d "$BASE_GGUF" "$P/base.part"
for f in "$P"/base.part*; do up "$f" "/content/$(basename "$f")"; done
rm -rf "$P"
step step0_files.py 120 --env "BASE_SHA256=$BASE_SHA256"
fi
[ "${SKIP_TRAIN:-}" = 1 ] || step step1_setup.py 900

EVAL="$BASE_LABEL=/content/work/base.gguf"
TEMPLATES=""
FILES=""
for cand in $CANDIDATES; do
  IFS=: read -r name hf quants opts <<< "$cand"
  merged="/content/work/merged-$name"
  envs=()
  for kv in ${opts//,/ }; do envs+=(--env "$kv"); done
  [ "${SKIP_TRAIN:-}" = 1 ] || step step2_train.py 3600 --env "SFT_BASE=$hf" --env "SFT_MERGED=$merged" "${envs[@]}"
  [ "${SKIP_TRAIN:-}" = 1 ] || step step3_gguf.py 1800 --env "SFT_MERGED=$merged" --env "SFT_NAME=$name" --env "SFT_QUANTS=$quants"
  for q in ${quants//,/ }; do
    file="citrus-slm-$name-${q,,}.gguf"
    label="$name"; [ "$q" = "Q4_K_M" ] || label="$name-${q,,}"
    EVAL="$EVAL;$label=/content/work/$file"
    [[ ",$opts," == *",SFT_TEMPLATE=hf,"* ]] && TEMPLATES="${TEMPLATES:+$TEMPLATES;}$label=$merged"
    [[ " $DL_SKIP " == *" $file "* ]] || FILES="${FILES:+$FILES;}$file"
  done
done
tenv=(); [ -n "$TEMPLATES" ] && tenv=(--env "EVAL_TEMPLATES=$TEMPLATES")
step step4_eval.py 10800 --env "EVAL_MODELS=$EVAL" "${tenv[@]}"

say "下載"
down /content/work/eval_out.jsonl "$OUT/eval_out.jsonl"
step step5_split.py 600 --env "DL_FILES=$FILES"
while read -r _ file parts; do
  rm -f "$OUT/$file"
  for p in $parts; do
    down "/content/work/dl/$file/$p" "$OUT/$file.$p"
    cat "$OUT/$file.$p" >> "$OUT/$file" && rm "$OUT/$file.$p"
  done
  say "$file sha256 $(sha256sum "$OUT/$file" | cut -c1-64)"
done < <(grep -a '^PARTS' "$LOG" | tail -n "$(tr ';' '\n' <<< "$FILES" | wc -l)")
ls -la "$OUT" | tee -a "$LOG"
say "完成"
c usage
