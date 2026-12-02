#!/usr/bin/env bash
# 階段性評測（App 0.8.10）：開 Colab A100 → 上傳 metrics_items.py 的輸出 → 7B 補判手機忠實度（judge_faithfulness.py）
# → 7B 判三個新指標與端到端向量指標（judge_metrics.py）→ 下載 → 一定關機
# 用法（Windows）：wsl -d Ubuntu -- bash "/mnt/d/Claude Code/OneLeaf/APP/tools/sft/colab/metrics.sh" runs/stage_0810
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"
W="$(cd "$(dirname "$0")/.." && pwd)"  # tools/sft
RUN="$W/${1:?要給 runs/<名稱>}"
S="metrics-$(date +%H%M%S)"
LOG="$RUN/metrics.log"
: > "$LOG"
T0=$(date +%s)
say() { echo "[$(( $(date +%s) - T0 ))s] $*" | tee -a "$LOG"; }
stop() { say "關閉 $S"; colab stop -s "$S" < /dev/null >> "$LOG" 2>&1; colab sessions < /dev/null 2>&1 | tr -d '\0' | tee -a "$LOG"; }
trap stop EXIT

say "開機 $S"
colab new -s "$S" --gpu A100 < /dev/null >> "$LOG" 2>&1
colab status -s "$S" < /dev/null 2>&1 | tr -d '\0' | tee -a "$LOG" | grep -q Hardware || { say "開機失敗"; exit 1; }
have() { [ -s "$RUN/$1.jsonl" ]; }  # 沒有題目的指標整段跳過（例如只換語言模型時，檢索類與 Context Recall 不必重判）
for f in faith_items rel_items ans_items rec_items e2e_pairs; do
  have "$f" || { say "略過 $f（沒有題目）"; continue; }
  res=$(colab upload -s "$S" "$RUN/$f.jsonl" "/content/$f.jsonl" < /dev/null 2>&1 | tr -d '\0'); echo "$res" >> "$LOG"
  grep -q Uploaded <<< "$res" || { say "上傳 $f 失敗"; exit 1; }
done
cat > /tmp/metrics_move.py <<'EOF'
import os, shutil
os.makedirs('/content/work', exist_ok=True)
for f in ['rel_items', 'ans_items', 'rec_items', 'e2e_pairs']:
    if os.path.exists(f'/content/{f}.jsonl'):
        shutil.move(f'/content/{f}.jsonl', f'/content/work/{f}.jsonl')
if os.path.exists('/content/faith_items.jsonl'):
    shutil.move('/content/faith_items.jsonl', '/content/work/judge_items.jsonl')
print('STEP_OK move')
EOF
res=$(colab exec -s "$S" -f /tmp/metrics_move.py --timeout 60 < /dev/null 2>&1 | tr -d '\0'); echo "$res" >> "$LOG"
steps=()
have faith_items && steps+=(judge_faithfulness)
steps+=(judge_metrics)
for step in "${steps[@]}"; do
  say "$step"
  # colab exec 用戶端偶爾送不出去、一直卡著（見 pipeline.sh）；多等 5 分還沒回來就算失敗
  res=$(timeout 5700 colab exec -s "$S" -f "$W/colab/$step.py" --timeout 5400 < /dev/null 2>&1 | tr -d '\0')
  echo "$res" | tail -20 | tee -a "$LOG"
  if ! grep -q '^STEP_OK' <<< "$res" || grep -q 'Traceback' <<< "$res"; then say "$step 失敗"; exit 1; fi
done
if have faith_items; then
  colab download -s "$S" /content/work/judge_out.jsonl "$RUN/faith_7b_out.jsonl" < /dev/null >> "$LOG" 2>&1
fi
for pair in rel_items:rel_7b_out ans_items:ans_7b_out rec_items:rec_7b_out e2e_pairs:e2e_model_out; do
  IFS=: read -r src f <<< "$pair"
  have "$src" || continue
  colab download -s "$S" "/content/work/$f.jsonl" "$RUN/$f.jsonl" < /dev/null >> "$LOG" 2>&1
  [ -s "$RUN/$f.jsonl" ] || { say "下載 $f 失敗"; exit 1; }
done
say "完成"
