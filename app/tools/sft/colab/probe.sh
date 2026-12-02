#!/usr/bin/env bash
# 逐 token 機率探測：開 Colab CPU → 分段上傳模型與 probe_cases.json → probe.py → 下載 probe_out.json → 一定關機
# 用法（Windows）：wsl -d Ubuntu -- env PROBE_MODELS="qwen3=/mnt/d/…/a.gguf,q8_0=/mnt/d/…/b.gguf" \
#                  bash "/mnt/d/Claude Code/OneLeaf/APP/tools/sft/colab/probe.sh" runs/<名稱>
# PROBE_MODELS 以逗號分隔（wsl.exe 會把分號當成指令分隔）
# 輸入：<runs/名稱>/probe_cases.json（python probe_cases.py build 產生）；輸出：<runs/名稱>/probe_out.json
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"
W="$(cd "$(dirname "$0")/.." && pwd)"  # tools/sft
RUN="$W/${1:?要給 runs/<名稱>}"
S="probe-$(date +%H%M%S)"
LOG="$RUN/probe.log"
: > "$LOG"
T0=$(date +%s)
say() { echo "[$(( $(date +%s) - T0 ))s] $*" | tee -a "$LOG"; }
stop() { say "關閉 $S"; colab stop -s "$S" < /dev/null >> "$LOG" 2>&1; colab sessions < /dev/null 2>&1 | tr -d '\0' | tee -a "$LOG"; }
trap stop EXIT
up() {  # colab upload 一次 80 MB 以上會失敗，模型檔切 40 MB
  local res
  res=$(colab upload -s "$S" "$1" "$2" < /dev/null 2>&1 | tr -d '\0'); echo "$res" >> "$LOG"
  grep -q Uploaded <<< "$res" || { say "上傳失敗 $1"; exit 1; }
}

say "開機 $S（CPU）"
colab new -s "$S" < /dev/null >> "$LOG" 2>&1
colab status -s "$S" < /dev/null 2>&1 | tr -d '\0' | tee -a "$LOG" | grep -q Hardware || { say "開機失敗"; exit 1; }
say "上傳"
up "$RUN/probe_cases.json" /content/probe_cases.json
SHAS=""
P=$(mktemp -d)
IFS=';,' read -ra ITEMS <<< "${PROBE_MODELS:?要給 PROBE_MODELS}"
for item in "${ITEMS[@]}"; do
  name="${item%%=*}"; path="${item#*=}"
  SHAS="$SHAS${SHAS:+;}$name=$(sha256sum < "$path" | cut -d' ' -f1)"
  split -b 40M -d "$path" "$P/$name.part"
done
for f in "$P"/*.part*; do up "$f" "/content/$(basename "$f")"; done
rm -rf "$P"
echo "import os, shutil; os.makedirs('/content/work', exist_ok=True); shutil.move('/content/probe_cases.json', '/content/work/probe_cases.json'); print('STEP_OK move')" > /tmp/probe_move.py
colab exec -s "$S" -f /tmp/probe_move.py --timeout 60 < /dev/null 2>&1 | tr -d '\0' >> "$LOG"
say "探測中 $SHAS"
res=$(colab exec -s "$S" -f "$W/colab/probe.py" --timeout 5400 --env "PROBE_MODELS=$SHAS" < /dev/null 2>&1 | tr -d '\0')
echo "$res" | tee -a "$LOG"
if ! grep -q '^STEP_OK' <<< "$res" || grep -q 'Traceback' <<< "$res"; then say "探測失敗"; exit 1; fi
colab download -s "$S" /content/work/probe_out.json "$RUN/probe_out.json" < /dev/null >> "$LOG" 2>&1
[ -s "$RUN/probe_out.json" ] || { say "下載失敗"; exit 1; }
say "完成"
