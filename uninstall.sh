#!/usr/bin/env bash
# Cleanly removes the sfomarchy Omarchy plugin + Hyprland touch workspace layout.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ID="gbenselum.sfomarchy"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
TARGET_DIR="$CONFIG_HOME/omarchy/plugins/$PLUGIN_ID"
HYPR_LUA_DST="$CONFIG_HOME/hypr/sfomarchy-touch-mode.lua"
HYPR_MAIN="$CONFIG_HOME/hypr/hyprland.lua"

echo "[sfomarchy] Restoring desktop mode..."
bash "$REPO_DIR/plugin/scripts/hypr_mode.sh" exit || true

rm -rf "$TARGET_DIR" "$HYPR_LUA_DST" "$HOME/.local/bin/sfomarchy-layout-toggle"
if [[ -f "$HYPR_MAIN" ]]; then
  sed -i '/sfomarchy-touch-mode\.lua/d; /sfomarchy "touch" workspace layout/d' "$HYPR_MAIN"
fi

echo "[sfomarchy] Uninstalled. User config kept at ~/.config/omarchy/sfomarchy.json (delete manually if desired)."
