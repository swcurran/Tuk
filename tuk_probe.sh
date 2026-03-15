#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------
# TUK video contract probe
# ---------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/tuk_video_contract.sh"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <video.mp4> [video2.mp4 ...]" >&2
  exit 1
fi

# ---------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------

norm() {
  # Strip commas, whitespace, newlines
  echo "$1" | tr -d ',[:space:]'
}

lower() {
  echo "$1" | tr '[:upper:]' '[:lower:]'
}

probe() {
  local file="$1"
  local field="$2"

  ffprobe -v error -select_streams v:0 \
    -show_entries "stream=${field}" \
    -of default=nw=1:nk=1 \
    "$file"
}

pass() { echo "  ✅ $1 $2"; }
fail() { echo "  ❌ $1 $2"; CONTRACT_FAIL=1; }

# ---------------------------------------------------------------------
# Expected (normalized)
# ---------------------------------------------------------------------

EXP_CODEC="$(norm hevc)"
EXP_PROFILE="$(lower "$(norm "$TUK_PROFILE")")"
EXP_PIX_FMT="$(norm "$TUK_PIX_FMT")"
EXP_WIDTH="$(norm "$TUK_WIDTH")"
EXP_HEIGHT="$(norm "$TUK_HEIGHT")"
EXP_FPS="$(norm "$TUK_FPS/1")"
EXP_TBASE="$(norm "1/$TUK_TIMESCALE")"

echo "TUK VIDEO CONTRACT CHECK"
echo "------------------------"
echo "codec_name : $EXP_CODEC"
echo "profile    : $EXP_PROFILE"
echo "pix_fmt    : $EXP_PIX_FMT"
echo "resolution : ${EXP_WIDTH}x${EXP_HEIGHT}"
echo "fps        : ${EXP_FPS}"
echo "time_base  : ${EXP_TBASE}"
echo

CONTRACT_FAIL=0

# ---------------------------------------------------------------------
# Per-file checks
# ---------------------------------------------------------------------

for FILE in "$@"; do
  [[ -f "$FILE" ]] || { echo "Missing file: $FILE" >&2; CONTRACT_FAIL=1; continue; }

  echo "File: $FILE"

  codec="$(norm "$(probe "$FILE" codec_name)")"
  profile="$(lower "$(norm "$(probe "$FILE" profile)")")"
  pix_fmt="$(norm "$(probe "$FILE" pix_fmt)")"
  width="$(norm "$(probe "$FILE" width)")"
  height="$(norm "$(probe "$FILE" height)")"
  fps="$(norm "$(probe "$FILE" r_frame_rate)")"
  tbase="$(norm "$(probe "$FILE" time_base)")"

  [[ "$codec" == "$EXP_CODEC" ]] \
    && pass "codec     " "$codec" \
    || fail "codec     " "$codec (expected $EXP_CODEC)"

  [[ "$profile" == "$EXP_PROFILE" ]] \
    && pass "profile   " "$profile" \
    || fail "profile   " "$profile (expected $EXP_PROFILE)"

  [[ "$pix_fmt" == "$EXP_PIX_FMT" ]] \
    && pass "pix_fmt   " "$pix_fmt" \
    || fail "pix_fmt   " "$pix_fmt (expected $EXP_PIX_FMT)"

  [[ "$width" == "$EXP_WIDTH" ]] \
    && pass "width     " "$width" \
    || fail "width     " "$width (expected $EXP_WIDTH)"

  [[ "$height" == "$EXP_HEIGHT" ]] \
    && pass "height    " "$height" \
    || fail "height    " "$height (expected $EXP_HEIGHT)"

  [[ "$fps" == "$EXP_FPS" ]] \
    && pass "fps       " "$fps" \
    || fail "fps       " "$fps (expected $EXP_FPS)"

  [[ "$tbase" == "$EXP_TBASE" ]] \
    && pass "tbase     " "$tbase" \
    || fail "tbase     " "$tbase (expected $EXP_TBASE)"

  echo
done

# ---------------------------------------------------------------------
# Final result
# ---------------------------------------------------------------------

if [[ "$CONTRACT_FAIL" -ne 0 ]]; then
  echo "🔴 CONTRACT FAIL"
  exit 1
else
  echo "🟢 CONTRACT PASS"
fi
