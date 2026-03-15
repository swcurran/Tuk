#!/bin/bash
set -euo pipefail

# ---------------------------------------------------------------------
# Load canonical video contract
# ---------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/tuk_video_contract.sh"

# ---------------------------------------------------------------------
# Usage
# ---------------------------------------------------------------------
if [[ $# -lt 2 ]]; then
  echo "Usage:" >&2
  echo "  $0 <output.mp4> <input1.mp4> [input2.mp4 ...]" >&2
  echo "  $0 <output.mp4> <input_list.txt>" >&2
  exit 1
fi

OUT="$1"
shift

# ---------------------------------------------------------------------
# Build concat input list (ABSOLUTE paths required)
# ---------------------------------------------------------------------
TMP_LIST="$(mktemp)"
trap 'rm -f "$TMP_LIST"' EXIT

if [[ $# -eq 1 && -f "$1" && "$1" == *.txt ]]; then
  # Text file with list of inputs
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    ABS="$(realpath "$line")"
    echo "file '$ABS'" >> "$TMP_LIST"
  done < "$1"
else
  # Inputs provided as arguments
  for f in "$@"; do
    ABS="$(realpath "$f")"
    echo "file '$ABS'" >> "$TMP_LIST"
  done
fi

# ---------------------------------------------------------------------
# Re-encode concatenated dashcam footage to canonical format
# ---------------------------------------------------------------------

echo "Re-encoding dashcam inputs to canonical format:"
echo "  Output: $OUT"
echo "  Inputs:"
sed "s|^file '||; s|'$||" "$TMP_LIST"

ffmpeg -y \
  -f concat -safe 0 -i "$TMP_LIST" \
  -vf "
    scale=${TUK_WIDTH}:${TUK_HEIGHT}:force_original_aspect_ratio=decrease,
    pad=${TUK_WIDTH}:${TUK_HEIGHT}:(ow-iw)/2:(oh-ih)/2,
    format=${TUK_PIX_FMT}
  " \
  "${TUK_COMMON_OUT_FLAGS[@]}" \
  "${TUK_ENCODER_FLAGS[@]}" \
  "$OUT"

echo "Re-encode complete."
