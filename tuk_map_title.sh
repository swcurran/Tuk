#!/bin/bash
set -euo pipefail

# ---------------------------------------------------------------------
# Contract
# ---------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/tuk_video_contract.sh"

# ---------------------------------------------------------------------
# Args
# ---------------------------------------------------------------------
if [ "$#" -ne 4 ]; then
  echo "Usage:"
  echo "  $0 map.png \"BIG_TEXT\" \"SMALL_TEXT\" duration_seconds"
  exit 1
fi

MAP="$1"
BIG_RAW="$2"
SMALL_RAW="$3"
DUR="$4"

[ -f "$MAP" ] || { echo "Map image not found: $MAP"; exit 1; }

# Output filename = input basename + .mp4
OUT="${MAP%.*}.mp4"

# ---------------------------------------------------------------------
# Normalize text (ASS-safe)
# ---------------------------------------------------------------------
normalize() {
  printf "%s" "$1" \
    | sed 's/\\n/\\N/g' \
    | perl -pe 's/\r\n|\r|\n/\\N/g'
}

BIG_TEXT=$(normalize "$BIG_RAW")
SMALL_TEXT=$(normalize "$SMALL_RAW")

# ---------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------
MAP_W=$(( TUK_WIDTH * 60 / 100 ))

# ---------------------------------------------------------------------
# ASS subtitles
# ---------------------------------------------------------------------
TMP_ASS="$(mktemp /tmp/tuk_title.XXXXXX.ass)"
trap 'rm -f "$TMP_ASS"' EXIT

cat > "$TMP_ASS" <<EOF
[Script Info]
ScriptType: v4.00+
PlayResX: $TUK_WIDTH
PlayResY: $TUK_HEIGHT

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, Alignment, MarginL, MarginR, MarginV
Style: TitleBig,Arial,56,&H00FFFFFF,5,$MAP_W,40,180
Style: TitleSmall,Arial,36,&H00FFFFFF,5,$MAP_W,40,80

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.00,0:00:${DUR}.00,TitleBig,,0,0,0,,$BIG_TEXT
Dialogue: 1,0:00:00.00,0:00:${DUR}.00,TitleSmall,,0,0,0,,$SMALL_TEXT
EOF

# ---------------------------------------------------------------------
# Render
# ---------------------------------------------------------------------
echo "Generating map title:"
echo "  Input : $MAP"
echo "  Output: $OUT"

ffmpeg -y \
  -loop 1 -i "$MAP" \
  -f lavfi -i "color=c=black:s=${TUK_WIDTH}x${TUK_HEIGHT}:r=${TUK_FPS}:d=${DUR}" \
  -filter_complex "
    [0:v]scale=${MAP_W}:${TUK_HEIGHT}:force_original_aspect_ratio=decrease,
          pad=${MAP_W}:${TUK_HEIGHT}:(ow-iw)/2:(oh-ih)/2[map];
    [1:v][map]overlay=0:0[base];
    [base]subtitles='${TMP_ASS}'
  " \
  -t "$DUR" \
  "${TUK_COMMON_OUT_FLAGS[@]}" \
  "${TUK_ENCODER_FLAGS[@]}" \
  "$OUT"

echo "Done."
