#!/usr/bin/env bash
# Atomic Hyprland (0.57+ Lua IPC) + Omarchy Touch UI mode controller for Surface Go.
# Saves desktop settings before entering Touch Mode and restores them cleanly on exit.
set -euo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy"
STATE_FILE="$STATE_DIR/sfomarchy-saved-desktop.json"
mkdir -p "$STATE_DIR"

cmd="${1:-status}"
shift || true

sanitize_monitor() {
  local m="${1:-eDP-1}"
  if [[ "$m" =~ ^[A-Za-z0-9._-]+$ ]]; then
    printf '%s' "$m"
  else
    printf 'eDP-1'
  fi
}

sanitize_number() {
  local v="${1:-0}"
  local fallback="${2:-0}"
  if [[ "$v" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
    printf '%s' "$v"
  else
    printf '%s' "$fallback"
  fi
}

sanitize_int() {
  local v="${1:-0}"
  local fallback="${2:-0}"
  if [[ "$v" =~ ^[0-9]+$ ]]; then
    printf '%s' "$v"
  else
    printf '%s' "$fallback"
  fi
}

# Hyprland 0.57+ returns {"css":"5 5 5 5"} for gaps, {"bool":true} for booleans, {"int":2} for ints.
get_opt_int() {
  local opt="$1"
  local fallback="${2:-0}"
  hyprctl -j getoption "$opt" 2>/dev/null | jq -r --argjson fb "$fallback" '
    if has("int") then .int
    elif has("css") then ((.css | split(" ")[0] | tonumber?) // $fb)
    elif has("bool") then (if .bool then 1 else 0 end)
    else $fb
    end
  ' 2>/dev/null || echo "$fallback"
}

get_opt_bool() {
  local opt="$1"
  local fallback="${2:-false}"
  hyprctl -j getoption "$opt" 2>/dev/null | jq -r --argjson fb "$fallback" '
    if has("bool") then .bool
    elif has("int") then (.int != 0)
    else $fb
    end
  ' 2>/dev/null || echo "$fallback"
}

hypr_eval() {
  hyprctl eval "$1" >/dev/null 2>&1 || true
}

save_desktop_state() {
  if [[ -f "$STATE_FILE" ]]; then
    return 0
  fi
  local monitor dock_vis gaps_in gaps_out border_size blur_en shadow_en on_focus_fs scale transform
  monitor="$(sanitize_monitor "${1:-eDP-1}")"
  dock_vis="$(omarchy dock visibility 2>/dev/null | tr -d '\r\n' || echo "always")"
  [[ -n "$dock_vis" ]] || dock_vis="always"
  gaps_in="$(get_opt_int general:gaps_in 5)"
  gaps_out="$(get_opt_int general:gaps_out 10)"
  border_size="$(get_opt_int general:border_size 2)"
  blur_en="$(get_opt_bool decoration:blur:enabled false)"
  shadow_en="$(get_opt_bool decoration:shadow:enabled true)"
  on_focus_fs="$(get_opt_int misc:on_focus_under_fullscreen 1)"

  local mon_json
  mon_json="$(hyprctl -j monitors 2>/dev/null || echo '[]')"
  scale="$(printf '%s' "$mon_json" | jq -r --arg m "$monitor" '(.[] | select(.name == $m) | .scale) // 1' 2>/dev/null || echo "1")"
  transform="$(printf '%s' "$mon_json" | jq -r --arg m "$monitor" '(.[] | select(.name == $m) | .transform) // 0' 2>/dev/null || echo "0")"
  scale="$(sanitize_number "$scale" "1")"
  transform="$(sanitize_int "$transform" "0")"

  jq -n \
    --arg dock "$dock_vis" \
    --arg monitor "$monitor" \
    --argjson scale "$scale" \
    --argjson transform "$transform" \
    --argjson gaps_in "${gaps_in:-5}" \
    --argjson gaps_out "${gaps_out:-10}" \
    --argjson border_size "${border_size:-2}" \
    --argjson blur "${blur_en:-false}" \
    --argjson shadow "${shadow_en:-true}" \
    --argjson on_focus_fs "${on_focus_fs:-1}" \
    '{dock: $dock, monitor: $monitor, scale: $scale, transform: $transform, gaps_in: $gaps_in, gaps_out: $gaps_out, border_size: $border_size, blur: $blur, shadow: $shadow, on_focus_fs: $on_focus_fs}' \
    > "$STATE_FILE"
}

enter_touch() {
  local monitor low_power touch_scale fullscreen
  monitor="$(sanitize_monitor "${1:-eDP-1}")"
  low_power="${2:-1}"
  touch_scale="$(sanitize_number "${3:-1.5}" "1.5")"
  fullscreen="${4:-1}"

  save_desktop_state "$monitor"

  # Hide Omarchy dock (keep Omarchy top bar completely untouched)
  omarchy dock visibility off >/dev/null 2>&1 || true

  # Low-Power Tablet Profile (disable expensive GPU blur/shadows/gaps)
  if [[ "$low_power" == "1" ]]; then
    hypr_eval 'hl.config({ general = { gaps_in = 0, gaps_out = 0, border_size = 1 }, decoration = { blur = { enabled = false }, shadow = { enabled = false } } })'
  fi

  # Apply touch-friendly display scale while preserving monitor mode & position
  if [[ "$touch_scale" != "0" ]]; then
    hypr_eval "hl.monitor({ output = \"$monitor\", scale = $touch_scale })"
  fi

  # Force tiling + maximized monocle below top bar via Hyprland Lua IPC
  if [[ "$fullscreen" == "1" ]]; then
    hypr_eval 'hl.config({ misc = { on_focus_under_fullscreen = 1 } })'
    while IFS= read -r addr; do
      if [[ "$addr" =~ ^0x[0-9a-fA-F]+$ ]]; then
        hypr_eval "hl.dispatch(hl.dsp.window.float({ action = \"tile\", window = \"address:$addr\" }))"
      fi
    done < <(hyprctl -j clients 2>/dev/null | jq -r '.[] | select(.mapped == true and .floating == true and (.workspace.id // 0) > 0) | .address' 2>/dev/null || true)
    hypr_eval 'hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "set" }))'
  fi
}

exit_touch() {
  local monitor
  monitor="$(sanitize_monitor "${1:-eDP-1}")"

  # Clear bottom keyboard reserved space & reset touch transform
  hypr_eval "hl.monitor({ output = \"$monitor\", reserved = { top = 0, bottom = 0, left = 0, right = 0 } }); hl.config({ input = { touchdevice = { transform = 0 } } })"

  # Restore active window out of forced monocle maximize
  hypr_eval 'hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset" }))'

  if [[ -f "$STATE_FILE" ]]; then
    local dock_vis gaps_in gaps_out border_size blur shadow on_focus_fs scale transform saved_mon
    dock_vis="$(jq -r '.dock // "always"' "$STATE_FILE")"
    gaps_in="$(sanitize_int "$(jq -r '.gaps_in // 5' "$STATE_FILE")" "5")"
    gaps_out="$(sanitize_int "$(jq -r '.gaps_out // 10' "$STATE_FILE")" "10")"
    border_size="$(sanitize_int "$(jq -r '.border_size // 2' "$STATE_FILE")" "2")"
    blur="$(jq -r 'if .blur == true or .blur == 1 then "true" else "false" end' "$STATE_FILE")"
    shadow="$(jq -r 'if .shadow == true or .shadow == 1 then "true" else "false" end' "$STATE_FILE")"
    on_focus_fs="$(sanitize_int "$(jq -r '.on_focus_fs // 1' "$STATE_FILE")" "1")"
    scale="$(sanitize_number "$(jq -r '.scale // 1' "$STATE_FILE")" "1")"
    transform="$(sanitize_int "$(jq -r '.transform // 0' "$STATE_FILE")" "0")"
    saved_mon="$(sanitize_monitor "$(jq -r '.monitor // "eDP-1"' "$STATE_FILE")")"

    omarchy dock visibility "$dock_vis" >/dev/null 2>&1 || true
    hypr_eval "hl.config({ general = { gaps_in = $gaps_in, gaps_out = $gaps_out, border_size = $border_size }, decoration = { blur = { enabled = $blur }, shadow = { enabled = $shadow } }, misc = { on_focus_under_fullscreen = $on_focus_fs } }); hl.monitor({ output = \"$saved_mon\", scale = $scale, transform = $transform, reserved = { top = 0, bottom = 0, left = 0, right = 0 } })"
    rm -f "$STATE_FILE"
  else
    hypr_eval "hl.monitor({ output = \"$monitor\", transform = 0 })"
    omarchy dock visibility always >/dev/null 2>&1 || true
  fi
}

set_rotation() {
  local monitor transform scale
  monitor="$(sanitize_monitor "${1:-eDP-1}")"
  transform="$(sanitize_int "${2:-0}" "0")"
  scale="$(sanitize_number "${3:-1.5}" "1.5")"
  hypr_eval "hl.monitor({ output = \"$monitor\", scale = $scale, transform = $transform }); hl.config({ input = { touchdevice = { transform = $transform } } })"
}

set_keyboard_reserve() {
  local monitor bottom_px
  monitor="$(sanitize_monitor "${1:-eDP-1}")"
  bottom_px="$(sanitize_int "${2:-0}" "0")"
  hypr_eval "hl.monitor({ output = \"$monitor\", reserved = { top = 0, bottom = $bottom_px, left = 0, right = 0 } })"
}

case "$cmd" in
  enter)   enter_touch "$@" ;;
  exit)    exit_touch "$@" ;;
  rotate)  set_rotation "$@" ;;
  reserve) set_keyboard_reserve "$@" ;;
  *)       echo "Usage: $0 {enter|exit|rotate|reserve} [args...]" >&2; exit 2 ;;
esac
