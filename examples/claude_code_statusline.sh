#!/usr/bin/env bash
# ContextParade bridge for Claude Code statusLine.
# Reads Claude Code's statusLine JSON from stdin, atomically updates
# ~/.config/contextparade/progress.json, and echoes a compact status line.
#
# Setup (add to ~/.claude/settings.json):
#   {
#     "statusLine": {
#       "type": "command",
#       "command": "~/.config/contextparade/claude_code_statusline.sh"
#     }
#   }
# Then switch ContextParade menu bar -> Data Source -> JSON File.

set -euo pipefail

OUT_FILE="${CONTEXTPARADE_PROGRESS_FILE:-$HOME/.config/contextparade/progress.json}"
mkdir -p "$(dirname "$OUT_FILE")"

/usr/bin/python3 -c '
import json, os, sys, tempfile

out_file = sys.argv[1]
raw = sys.stdin.read().strip()
if not raw:
    sys.exit(0)

try:
    data = json.loads(raw)
except Exception:
    sys.exit(0)

cw = data.get("context_window") or {}
pct = cw.get("used_percentage")

if pct is None:
    size = cw.get("context_window_size") or 0
    usage = cw.get("current_usage") or {}
    used = (
        (usage.get("input_tokens") or 0)
        + (usage.get("cache_creation_input_tokens") or 0)
        + (usage.get("cache_read_input_tokens") or 0)
    )
    pct = (used / size * 100.0) if size > 0 else 0.0

pct = max(0.0, min(100.0, float(pct)))
tokens = int(
    cw.get("total_input_tokens")
    or (cw.get("current_usage") or {}).get("input_tokens")
    or 0
)
model = (data.get("model") or {}).get("display_name") or "Claude Code"
label = f"{model} · {pct:.0f}%"

payload = {
    "progress": round(pct / 100.0, 4),
    "tokens": tokens,
    "label": label,
}

dir_name = os.path.dirname(out_file)
fd, tmp_path = tempfile.mkstemp(prefix=".progress_", suffix=".tmp", dir=dir_name)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        json.dump(payload, f, ensure_ascii=False)
    os.replace(tmp_path, out_file)
finally:
    if os.path.exists(tmp_path):
        os.unlink(tmp_path)

print(f"ContextParade {pct:.0f}% · {model}")
' "$OUT_FILE"
