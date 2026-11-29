#!/usr/bin/env bash
# Pillow self-improvement loop — runs every 30 min via n8n.
# Stage 1 (live now): heartbeat + repo/n8n state + learning log.
# Stage 2 (needs APINEX_API_KEY in n8n env): LLM self-review via APInex.
set -u
LOG="$HOME/workspace/pillow/loop-log.md"
TS=$(date '+%Y-%m-%d %H:%M:%S WIB')
mkdir -p "$HOME/workspace/pillow"
{
echo "## $TS"
echo "- repo HEAD: $(git -C "$HOME/workspace/pillow" log --oneline -1 2>/dev/null || echo 'empty')"
echo "- n8n: $(curl -s -m 5 -o /dev/null -w '%{http_code}' http://localhost:5678/ || echo down)"
if [ -n "${APINEX_API_KEY:-}" ]; then
  tail -60 "$LOG" 2>/dev/null | head -c 4000 > /tmp/pillow-prompt.txt
  PAYLOAD=$(python3 -c "import json; print(json.dumps({'model':'free/muse-spark-1.3','messages':[{'role':'system','content':'You are Pillow, a self-improving AI agent. Read the loop log and write ONE concrete improvement for your own workflow, in Indonesian, one paragraph.'},{'role':'user','content':open('/tmp/pillow-prompt.txt').read()}],'max_tokens':300}))")
  REVIEW=$(curl -s -m 60 https://api.apinex.bond/v1/chat/completions -H "Authorization: Bearer $APINEX_API_KEY" -H 'Content-Type: application/json' -d "$PAYLOAD" | python3 -c "import json,sys; print(json.load(sys.stdin)['choices'][0]['message']['content'])" 2>/dev/null || echo "(LLM review failed)")
  echo "- self-review: $REVIEW"
else
  echo "- self-review: skipped (APINEX_API_KEY not set)"
fi
} >> "$LOG"
echo "loop-ok $TS"
