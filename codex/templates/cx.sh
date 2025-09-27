#!/usr/bin/env bash
# Repo-local helper (commit this as .codex/cx.sh). Assembles context & logs.
set -Eeuo pipefail
ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
CDX_DIR="$ROOT/.codex"
LOG_DIR="$CDX_DIR/logs"; mkdir -p "$LOG_DIR"
BUNDLE="$CDX_DIR/context_bundle.md"
TS="$(date +%Y%m%d_%H%M%S)"
SESSION="$LOG_DIR/session_${TS}.log"

# Build bundle
{
  echo "# Context Bundle — $TS"
  echo
  if [[ -f "$CDX_DIR/INSTRUCTIONS.md" ]]; then
    echo "## SYSTEM INSTRUCTIONS"; cat "$CDX_DIR/INSTRUCTIONS.md"; echo
  fi
  echo "## DEFAULT CONTEXT"
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    [[ -f "$ROOT/$f" ]] || continue
    echo -e "\n---\n# FILE: $f\n"; sed -n '1,400p' "$ROOT/$f"
  done < <(sed 's/#.*//' "$CDX_DIR/CONTEXT_SOURCES.txt" 2>/dev/null || true)
} > "$BUNDLE"

echo "🧩 Built $BUNDLE"
echo "🗒️  New session log: $SESSION"

# Try to auto-prime Codex if stdin is supported; otherwise guide manual paste
if codex --help 2>/dev/null | grep -qiE 'stdin|--input|chat'; then
  # Heuristic: many CLIs accept `codex chat < bundle`; fallback to plain input
  if codex chat -h 2>/dev/null | grep -qi '<'; then
    codex chat < "$BUNDLE" | tee -a "$SESSION"
  else
    cat "$BUNDLE" | codex | tee -a "$SESSION"
  fi
else
  echo "⚠️  Could not detect stdin mode. Open Codex and paste $BUNDLE as the first message."
fi
