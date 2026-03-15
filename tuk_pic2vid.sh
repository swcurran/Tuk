#!/usr/bin/env bash
set -euo pipefail

# Usage:
#   tuk_pic2vid.sh <image.(jpg|jpeg|png|heic)> [caption]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/tuk_video_contract.sh"

if (( $# < 1 || $# > 2 )); then
  echo "Usage: $0 <image.(jpg|jpeg|png|heic)> [caption]" >&2
  exit 1
fi

SRC="$1"
TEXT="${2:-}"

[[ -f "$SRC" ]] || { echo "Missing file: $SRC" >&2; exit 1; }

DIR="$(cd "$(dirname "$SRC")" && pwd)"
NAME="$(basename "$SRC")"
BASE="${NAME%.*}"
EXT="${NAME##*.}"
EXT_LC="$(echo "$EXT" | tr '[:upper:]' '[:lower:]')"

JPG="${DIR}/${BASE}.jpg"
OUT="${DIR}/${BASE}.mp4"

# ---------------------------------------------------------------------
# Convert HEIC -> JPG (macOS-native; keeps orientation)
# ---------------------------------------------------------------------
if [[ "$EXT_LC" == "heic" ]]; then
  if [[ ! -f "$JPG" ]]; then
    echo "Converting HEIC -> JPG: $JPG"
    sips -s format jpeg "$SRC" --out "$JPG" >/dev/null
  fi
  IMG="$JPG"
else
  IMG="$SRC"
fi

# ---------------------------------------------------------------------
# Build filter chain (contract geometry + safe caption)
# ---------------------------------------------------------------------

FONT="/System/Library/Fonts/Supplemental/Arial.ttf"
[[ -f "$FONT" ]] || FONT="/System/Library/Fonts/Supplemental/Verdana.ttf"

# Base video filter: scale/pad to contract resolution, force contract pix_fmt
VF="scale=${TUK_WIDTH}:${TUK_HEIGHT}:force_original_aspect_ratio=decrease,\
pad=${TUK_WIDTH}:${TUK_HEIGHT}:(ow-iw)/2:(oh-ih)/2,\
format=${TUK_PIX_FMT}"

# If caption provided, use a temp textfile (avoids drawtext escaping pain)
TMP_TXT=""
if [[ -n "$TEXT" ]]; then
  TMP_TXT="$(mktemp /tmp/tuk_pic_caption.XXXXXX.txt)"
  trap '[[ -n "${TMP_TXT:-}" ]] && rm -f "$TMP_TXT"' EXIT
  printf "%s" "$TEXT" > "$TMP_TXT"

  VF="${VF},drawtext=fontfile=${FONT}:textfile=${TMP_TXT}:reload=0:\
fontcolor=white:fontsize=42:box=1:boxcolor=black@0.5:\
boxborderw=16:x=(w-text_w)/2:y=h-140"
fi

# ---------------------------------------------------------------------
# Render (contract encoder + contract color metadata)
# ---------------------------------------------------------------------

DUR=3

echo "Generating pic clip: $OUT"

ffmpeg -y \
  -loop 1 -t "$DUR" -i "$IMG" \
  -vf "$VF" \
  "${TUK_COMMON_OUT_FLAGS[@]}" \
  "${TUK_ENCODER_FLAGS[@]}" \
  "$OUT"

echo "Done."
