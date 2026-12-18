#!/usr/bin/env bash
# Pillow self-improvement loop — runs every 30 min via n8n.
# Stage 1: heartbeat + repo/n8n state + learning log.
# Stage 2: LLM self-review via Gemini free tier (custom.gemini helper;
#          the key lives in the Secure Vault, never in env/file/log).
set -u
LOG="$HOME/workspace/pillow/loop-log.md"
GEMINI="$HOME/workspace/custom-connectors/custom.gemini/bin/gemini.py"
TS=$(date '+%Y-%m-%d %H:%M:%S WIB')
mkdir -p "$HOME/workspace/pillow"
{
echo "## $TS"
echo "- repo HEAD: $(git -C "$HOME/workspace/pillow" log --oneline -1 2>/dev/null || echo 'empty')"
echo "- n8n: $(curl -s -m 5 -o /dev/null -w '%{http_code}' http://localhost:5678/ || echo down)"
RECENT=$(tail -60 "$LOG" 2>/dev/null | head -c 4000)
PROMPT="You are Pillow, a self-improving AI agent. Read the loop log below and write ONE concrete improvement for your own workflow, in Indonesian, one paragraph.

$RECENT"
# Gemini latency can reach ~98s; give it a generous timeout.
# Free tier can return 503 under high demand: retry a few times.
REVIEW=""
for attempt in 1 2 3; do
  OUT=$(timeout 240 python3 "$GEMINI" chat --model gemini-3.8-flash --prompt "$PROMPT" 2>/dev/null)
  if [ "$(printf '%s' "$OUT" | head -1)" = "status 200" ]; then
    REVIEW=$(printf '%s' "$OUT" | tail -n +2)
    break
  fi
  [ "$attempt" -lt 3 ] && sleep 20
done
if [ -n "$REVIEW" ]; then
  echo "- self-review (Gemini): $REVIEW"
else
  echo "- self-review: skipped (Gemini call failed)"
fi
} >> "$LOG"
echo "loop-ok $TS"
