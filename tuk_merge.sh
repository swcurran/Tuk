#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------
# Canonical concat-only merge (FAST, NO RE-ENCODE)
# ---------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/tuk_video_contract.sh"

PROBE="$SCRIPT_DIR/tuk_probe.sh"
[[ -x "$PROBE" ]] || { echo "Missing tuk_probe.sh beside script"; exit 1; }

if [[ $# -lt 2 ]]; then
  echo "Usage:"
  echo "  $0 <output.mp4> <filelist.txt>"
  echo "  $0 <output.mp4> <clip1.mp4> <clip2.mp4> ..."
  exit 1
fi

OUT="$1"
shift

INPUTS=()

# ---------------------------------------------------------------------
# Collect inputs
# ---------------------------------------------------------------------

if [[ $# -eq 1 && -f "$1" ]]; then
  # File list
  while read -r line; do
    [[ -z "$line" || "$line" =~ ^# ]] && continue
    INPUTS+=("$line")
  done < "$1"
else
  # CLI list
  INPUTS=("$@")
fi

if [[ ${#INPUTS[@]} -eq 0 ]]; then
  echo "No input videos supplied"
  exit 1
fi

echo "Merging into: $OUT"
echo "Validating inputs..."

# ---------------------------------------------------------------------
# Contract validation
# ---------------------------------------------------------------------

FAIL=0
for f in "${INPUTS[@]}"; do
  if [[ ! -f "$f" ]]; then
    echo "Missing file: $f"
    FAIL=1
    continue
  fi

  if ! "$PROBE" "$f"; then
    FAIL=1
  fi
done

if [[ $FAIL -ne 0 ]]; then
  echo
  echo "🔴 CONTRACT FAIL — merge aborted"
  exit 1
fi

echo
echo "🟢 CONTRACT PASS"
echo

# ---------------------------------------------------------------------
# Build concat list with ABSOLUTE paths (CRITICAL)
# ---------------------------------------------------------------------

TMP_LIST="$(mktemp /tmp/tuk_merge.XXXXXX.txt)"
trap 'rm -f "$TMP_LIST"' EXIT

for f in "${INPUTS[@]}"; do
  ABS="$(cd "$(dirname "$f")" && pwd)/$(basename "$f")"
  echo "file '$ABS'" >> "$TMP_LIST"
done

# ---------------------------------------------------------------------
# Concat (stream copy, zero re-encode)
# ---------------------------------------------------------------------

ffmpeg -y \
  -f concat -safe 0 \
  -i "$TMP_LIST" \
  -map 0:v:0 \
  -c copy \
  -movflags +faststart \
  "$OUT"

echo
echo "Done → $OUT"
