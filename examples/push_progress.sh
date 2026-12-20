#!/usr/bin/env bash
# Universal 5-line progress pusher for ContextParade (Cursor hooks, Codex, CI, or custom scripts).
#
# Usage:
#   ./push_progress.sh <progress_0_to_100_or_0_to_1> [label] [tokens] [steps]
# Examples:
#   ./push_progress.sh 45 "Cursor · Refactoring"
#   ./push_progress.sh 0.82 "Codex · 82%" 98000 24

set -euo pipefail

PROGRESS="${1:?Usage: $0 <progress> [label] [tokens] [steps]}"
LABEL="${2:-ContextParade}"
TOKENS="${3:-0}"
STEPS="${4:-0}"
OUT_FILE="${CONTEXTPARADE_PROGRESS_FILE:-$HOME/.config/contextparade/progress.json}"

mkdir -p "$(dirname "$OUT_FILE")"
/usr/bin/python3 - "$OUT_FILE" "$PROGRESS" "$LABEL" "$TOKENS" "$STEPS" <<'PY'
import json, os, sys, tempfile
out_file, prog, label, tokens, steps = sys.argv[1:6]
payload = {"progress": float(prog), "label": label, "tokens": int(tokens), "steps": int(steps)}
fd, tmp = tempfile.mkstemp(prefix=".progress_", suffix=".tmp", dir=os.path.dirname(out_file))
with os.fdopen(fd, "w", encoding="utf-8") as f:
    json.dump(payload, f, ensure_ascii=False)
os.replace(tmp, out_file)
PY
