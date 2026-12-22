#!/usr/bin/env bash
# Hands-free automated real-UI video recorder for sfomarchy on Omarchy.
# Uses Omarchy's built-in `omarchy capture screenrecording --fullscreen` + `wtype`
# + sfomarchy's zero-overhead FileView demo command hook to record a ~28s real demo.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy"
CMD_FILE="$STATE_DIR/sfomarchy-demo-cmd"
LAYOUT_BIN="$HOME/.local/bin/sfomarchy-layout-toggle"
OUT_MP4="$REPO_DIR/media/sfomarchy_v1_real.mp4"

mkdir -p "$STATE_DIR" "$REPO_DIR/media"
: > "$CMD_FILE"

send_demo() {
  printf '%s\n' "$1" > "$CMD_FILE"
}

cleanup() {
  send_demo "dismiss"
  omarchy capture screenrecording --stop-recording >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "[sfomarchy] Starting hands-free real-UI demo recording in 3 seconds (hands off!)..."
sleep 3

# Record timestamp before starting so we can find the newly recorded file
MARKER="$(mktemp)"
omarchy capture screenrecording --fullscreen >/dev/null 2>&1 &
sleep 1.2

# 1. Cycle workspace layout into Touch mode (󰔴)
WS="$(hyprctl -j activeworkspace 2>/dev/null | jq -r '.id // 1')"
"$LAYOUT_BIN" set "$WS" off >/dev/null 2>&1 || true
sleep 1.0
"$LAYOUT_BIN" set "$WS" on >/dev/null 2>&1 || true
sleep 2.2

# 2. Show Top-Left (SYS) and Top-Right (WIN) action radials
send_demo "radial:tl"
sleep 2.2
send_demo "radial:close"
sleep 0.5
send_demo "radial:tr"
sleep 2.2
send_demo "radial:close"
sleep 0.6

# 3. Open Split Keyboard + Center Launcher Dashboard and type live
send_demo "keyboard:open"
sleep 2.0
if command -v wtype >/dev/null 2>&1; then
  wtype -d 75 -- "echo 'sfomarchy v1.0.0 live'" || true
  sleep 0.6
  wtype -k Return || true
fi
sleep 1.8
send_demo "keyboard:close"
sleep 0.8

# 4. Show Window Exposé (double-tap overlay)
send_demo "expose:open"
sleep 2.4
send_demo "expose:close"
sleep 0.7

# 5. Show Top-Bar Config & Center Launcher Drawer
send_demo "config:open"
sleep 2.4
send_demo "config:close"
sleep 0.7

# 6. Cycle back to Tiling (󱓻) to show clean exit
"$LAYOUT_BIN" cycle next >/dev/null 2>&1 || true
sleep 1.8

# Stop recording
omarchy capture screenrecording --stop-recording >/dev/null 2>&1 || true
sleep 2.0
trap - EXIT

# Find the newest recorded video in ~/Videos or ~/Pictures/Screenshots
RECORDED="$(find "$HOME/Videos" "$HOME/Pictures" -maxdepth 2 -type f \( -name '*.mp4' -o -name '*.mkv' \) -newer "$MARKER" 2>/dev/null | head -n 1 || true)"
rm -f "$MARKER"

if [[ -n "$RECORDED" && -f "$RECORDED" ]]; then
  echo "[sfomarchy] Optimizing $RECORDED -> $OUT_MP4 ..."
  ffmpeg -y -i "$RECORDED" -c:v libx264 -pix_fmt yuv420p -crf 23 -movflags +faststart -an "$OUT_MP4" >/dev/null 2>&1
  echo "[sfomarchy] Real-UI demo saved to: $OUT_MP4"
else
  echo "[sfomarchy] Recording finished! Check ~/Videos/ for the captured file."
fi
