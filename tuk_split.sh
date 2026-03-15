#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------
# Canonical splitter — absolute timestamps, remainder preserved
# ---------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/tuk_video_contract.sh"

if [[ $# -ne 3 ]]; then
  echo "Usage: $0 <input.mp4> <output-prefix> <cuts.txt>" >&2
  exit 1
fi

INPUT="$1"
PREFIX="$2"
CUTS="$3"

[[ -f "$INPUT" ]] || { echo "Missing input video: $INPUT" >&2; exit 1; }
[[ -f "$CUTS" ]]  || { echo "Missing cuts file: $CUTS" >&2; exit 1; }

echo "Splitting normalized input:"
echo "  Input  : $INPUT"
echo "  Prefix : $PREFIX"
echo "  Cuts   : $CUTS"
echo

# ---------------------------------------------------------------------
# Get full duration (seconds, integer)
# ---------------------------------------------------------------------

TOTAL_DUR=$(ffprobe -v error \
  -show_entries format=duration \
  -of default=nw=1:nk=1 \
  "$INPUT" | awk '{ printf("%d\n", $1) }')

START=0
INDEX=0

emit_segment () {
  local start="$1"
  local dur="$2"
  local out
  out=$(printf "%s.%02d.mp4" "$PREFIX" "$INDEX")

  echo "  -> $out  (start=${start}s dur=${dur}s)"

  ffmpeg -y \
    -ss "$start" \
    -i "$INPUT" \
    -t "$dur" \
    -map 0:v:0 \
    -c copy \
    -copyinkf \
    -avoid_negative_ts make_zero \
    -video_track_timescale "$TUK_TIMESCALE" \
    "$out"

  INDEX=$((INDEX + 1))
}

# ---------------------------------------------------------------------
# Process absolute cut points
# ---------------------------------------------------------------------

while read -r CUT; do
  [[ -z "$CUT" || "$CUT" =~ ^# ]] && continue

  if (( CUT <= START )); then
    echo "⚠️  Skipping invalid cut: $CUT (<= previous)" >&2
    continue
  fi

  emit_segment "$START" $((CUT - START))
  START="$CUT"
done < "$CUTS"

# ---------------------------------------------------------------------
# Final remainder
# ---------------------------------------------------------------------

if (( START < TOTAL_DUR )); then
  emit_segment "$START" $((TOTAL_DUR - START))
fi

echo
echo "Done."
