#!/usr/bin/env bash
# Atomic Hyprland + Omarchy Touch UI mode controller for Surface Go.
# Saves desktop settings before entering Touch Mode and restores them cleanly on exit.
set -euo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy"
STATE_FILE="$STATE_DIR/sfomarchy-saved-desktop.json"
mkdir -p "$STATE_DIR"

cmd="${1:-status}"
shift || true

get_opt_int() {
  hyprctl -j getoption "$1" 2>/dev/null | jq -r '.int // 0' 2>/dev/null || echo "0"
}

save_desktop_state() {
  if [[ -f "$STATE_FILE" ]]; then
    return 0
  fi
  local dock_vis gaps_in gaps_out border_size blur_en shadow_en scale monitor
  dock_vis="$(omarchy dock visibility 2>/dev/null | tr -d '\r\n' || echo "always")"
  gaps_in="$(get_opt_int general:gaps_in)"
  gaps_out="$(get_opt_int general:gaps_out)"
  border_size="$(get_opt_int general:border_size)"
  blur_en="$(get_opt_int decoration:blur:enabled)"
  shadow_en="$(get_opt_int decoration:shadow:enabled)"
  monitor="${1:-eDP-1}"
  scale="$(hyprctl -j monitors 2>/dev/null | jq -r --arg m "$monitor" '.[] | select(.name == $m) | .scale // 1' 2>/dev/null || echo "1")"

  jq -n \
    --arg dock "$dock_vis" \
    --arg monitor "$monitor" \
    --arg scale "$scale" \
    --argjson gaps_in "${gaps_in:-4}" \
    --argjson gaps_out "${gaps_out:-8}" \
    --argjson border_size "${border_size:-2}" \
    --argjson blur "${blur_en:-1}" \
    --argjson shadow "${shadow_en:-1}" \
    '{dock: $dock, monitor: $monitor, scale: $scale, gaps_in: $gaps_in, gaps_out: $gaps_out, border_size: $border_size, blur: $blur, shadow: $shadow}' \
    > "$STATE_FILE"
}

enter_touch() {
  local monitor="${1:-eDP-1}"
  local low_power="${2:-1}"
  local touch_scale="${3:-1.5}"
  local fullscreen="${4:-1}"

  save_desktop_state "$monitor"

  # Hide Omarchy dock (keep Omarchy top bar completely untouched!)
  omarchy dock visibility off >/dev/null 2>&1 || true

  # Low-Power Tablet Profile (disable expensive GPU blur/shadows/gaps)
  if [[ "$low_power" == "1" ]]; then
    hyprctl --batch "\
      keyword general:gaps_in 0;\
      keyword general:gaps_out 0;\
      keyword general:border_size 1;\
      keyword decoration:blur:enabled false;\
      keyword decoration:shadow:enabled false;\
      keyword animations:enabled true;\
      keyword animation windows,1,2.5,default,slide;\
      keyword animation workspaces,1,2.5,default,slide" >/dev/null 2>&1 || true
  fi

  # Apply touch-friendly display scale if requested
  if [[ -n "$touch_scale" && "$touch_scale" != "0" ]]; then
    hyprctl keyword monitor "$monitor,preferred,auto,$touch_scale" >/dev/null 2>&1 || true
  fi

  # Default active window to fullscreen monocle (below top bar: fullscreenstate 1)
  if [[ "$fullscreen" == "1" ]]; then
    hyprctl dispatch fullscreen 1 >/dev/null 2>&1 || true
  fi
}

exit_touch() {
  local monitor="${1:-eDP-1}"
  # Clear any bottom keyboard reserved space
  hyprctl keyword monitor "$monitor,addreserved,0,0,0,0" >/dev/null 2>&1 || true
  hyprctl keyword monitor "$monitor,preferred,auto,auto,transform,0" >/dev/null 2>&1 || true
  hyprctl keyword input:touchdevice:transform 0 >/dev/null 2>&1 || true

  if [[ -f "$STATE_FILE" ]]; then
    local dock_vis gaps_in gaps_out border_size blur shadow scale saved_mon
    dock_vis="$(jq -r '.dock // "always"' "$STATE_FILE")"
    gaps_in="$(jq -r '.gaps_in // 4' "$STATE_FILE")"
    gaps_out="$(jq -r '.gaps_out // 8' "$STATE_FILE")"
    border_size="$(jq -r '.border_size // 2' "$STATE_FILE")"
    blur="$(jq -r '.blur // 1' "$STATE_FILE")"
    shadow="$(jq -r '.shadow // 1' "$STATE_FILE")"
    scale="$(jq -r '.scale // 1' "$STATE_FILE")"
    saved_mon="$(jq -r '.monitor // "eDP-1"' "$STATE_FILE")"

    omarchy dock visibility "$dock_vis" >/dev/null 2>&1 || true
    hyprctl --batch "\
      keyword general:gaps_in $gaps_in;\
      keyword general:gaps_out $gaps_out;\
      keyword general:border_size $border_size;\
      keyword decoration:blur:enabled $blur;\
      keyword decoration:shadow:enabled $shadow;\
      keyword monitor $saved_mon,preferred,auto,$scale,transform,0" >/dev/null 2>&1 || true
    rm -f "$STATE_FILE"
  else
    omarchy dock visibility always >/dev/null 2>&1 || true
  fi
}

set_rotation() {
  local monitor="${1:-eDP-1}"
  local transform="${2:-0}"
  local scale="${3:-1.5}"
  hyprctl --batch "\
    keyword monitor $monitor,preferred,auto,$scale,transform,$transform;\
    keyword input:touchdevice:transform $transform" >/dev/null 2>&1 || true
}

set_keyboard_reserve() {
  local monitor="${1:-eDP-1}"
  local bottom_px="${2:-0}"
  # addreserved: TOP, BOTTOM, LEFT, RIGHT
  hyprctl keyword monitor "$monitor,addreserved,0,$bottom_px,0,0" >/dev/null 2>&1 || true
}

case "$cmd" in
  enter)   enter_touch "$@" ;;
  exit)    exit_touch "$@" ;;
  rotate)  set_rotation "$@" ;;
  reserve) set_keyboard_reserve "$@" ;;
  *)       echo "Usage: $0 {enter|exit|rotate|reserve} [args...]" >&2; exit 2 ;;
esac
