#!/bin/bash
# Canonical video contract — DO NOT DIVERGE

# Geometry
TUK_WIDTH=1920
TUK_HEIGHT=1080

# Timing
TUK_FPS=30
TUK_FPS_MODE=cfr
TUK_TIMESCALE=120000

# Codec
TUK_VCODEC=libx265
TUK_VTAG=hvc1
TUK_PROFILE=main

# Pixel / color (THIS IS CRITICAL)
TUK_PIX_FMT=yuv420p
TUK_COLOR_RANGE=tv
TUK_COLOR_SPACE=bt709
TUK_COLOR_TR=bt709
TUK_COLOR_PRIM=bt709

# GOP (concat-safe)
TUK_KEYINT=30
TUK_SCENECUT=0

# x265 params (identical everywhere)
TUK_X265_PARAMS="\
keyint=${TUK_KEYINT}:\
min-keyint=${TUK_KEYINT}:\
scenecut=${TUK_SCENECUT}:\
repeat-headers=1"

# FFmpeg output flags
TUK_COMMON_OUT_FLAGS=(
  -r "$TUK_FPS"
  -fps_mode "$TUK_FPS_MODE"
  -video_track_timescale "$TUK_TIMESCALE"
  -pix_fmt "$TUK_PIX_FMT"
  -color_range "$TUK_COLOR_RANGE"
  -colorspace "$TUK_COLOR_SPACE"
  -color_trc "$TUK_COLOR_TR"
  -color_primaries "$TUK_COLOR_PRIM"
  -movflags +faststart
  -an
)

# FFmpeg encoder flags
TUK_ENCODER_FLAGS=(
  -c:v "$TUK_VCODEC"
  -tag:v "$TUK_VTAG"
  -profile:v "$TUK_PROFILE"
  -preset veryfast
  -x265-params "$TUK_X265_PARAMS"
)
