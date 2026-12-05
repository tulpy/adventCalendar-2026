#!/usr/bin/env bash
# Package the skill as a .skill bundle (a zip) for upload to claude.ai or the
# Claude desktop app. Claude Code installs from the repo directly and does not
# need this - see README.md.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd "$SKILL_ROOT/../../.." && pwd)"
SKILL_NAME="$(basename "$SKILL_ROOT")"
OUT_DIR="$REPO_ROOT/dist"
OUT="$OUT_DIR/$SKILL_NAME.skill"

if [ ! -f "$SKILL_ROOT/SKILL.md" ]; then
  echo "ERROR: $SKILL_ROOT/SKILL.md not found" >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
rm -f "$OUT"

# Zip from the skill's parent directory so the archive contains one top-level
# folder named after the skill. Exclude local Finder and Python cache files.
(cd "$SKILL_ROOT/.." && zip -q -r "$OUT" "$SKILL_NAME" -x '.DS_Store' -x '*/.DS_Store' -x '*/__pycache__/*' -x '*.pyc' -x '*.pyo' -x '*.pyd')

echo "Wrote $OUT ($(du -h "$OUT" | cut -f1))"
echo "Upload it in Settings -> Capabilities -> Skills -> Upload skill"
