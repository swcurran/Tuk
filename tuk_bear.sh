#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------
# Contract
# ---------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/tuk_video_contract.sh"

# ---------------------------------------------------------------------
# Args
# ---------------------------------------------------------------------
OUT=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -o|--out)
      OUT="$2"
      shift 2
      ;;
    *)
      IN="$1"
      shift
      ;;
  esac
done

if [[ -z "${IN:-}" || -z "$OUT" ]]; then
  echo "Usage: $0 -o output.mp4 input.mp4" >&2
  exit 1
fi

[[ -f "$IN" ]] || { echo "Missing input video: $IN" >&2; exit 1; }

echo "Generating bear clip:"
echo "  Input : $IN"
echo "  Output: $OUT"

# ---------------------------------------------------------------------
# Duration → frames
# ---------------------------------------------------------------------
DUR=$(ffprobe -v error -show_entries format=duration \
      -of default=nw=1:nk=1 "$IN")

TOTAL_FRAMES=$(printf "%.0f" "$(echo "$DUR * $TUK_FPS" | bc)")

# Phases (seconds)
IN_SEC=5
HOLD_SEC=8
OUT_SEC=5

IN_FRAMES=$((IN_SEC * TUK_FPS))
HOLD_FRAMES=$((HOLD_SEC * TUK_FPS))
OUT_FRAMES=$((OUT_SEC * TUK_FPS))

# Zoom target (tweakable)
MAX_ZOOM=6
CX=$((TUK_WIDTH / 2))
CY=$((TUK_HEIGHT / 2))

# ---------------------------------------------------------------------
# Render
# ---------------------------------------------------------------------
ffmpeg -y \
  -i "$IN" \
  -vf "
zoompan=
z='if(lte(on\,${IN_FRAMES})\,
      1+(${MAX_ZOOM}-1)*(on/${IN_FRAMES})\,
      if(lte(on\,${IN_FRAMES}+${HOLD_FRAMES})\,
         ${MAX_ZOOM}\,
         ${MAX_ZOOM}-(${MAX_ZOOM}-1)*((on-${IN_FRAMES}-${HOLD_FRAMES})/${OUT_FRAMES})
      )
   )':
x='${CX}-(iw/zoom/2)':
y='${CY}-(ih/zoom/2)':
d=1,
scale=${TUK_WIDTH}:${TUK_HEIGHT},
format=${TUK_PIX_FMT}
" \
  "${TUK_COMMON_OUT_FLAGS[@]}" \
  "${TUK_ENCODER_FLAGS[@]}" \
  "$OUT"

echo "Done."
