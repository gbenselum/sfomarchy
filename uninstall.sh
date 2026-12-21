#!/usr/bin/env bash
# Cleanly removes the sfomarchy Omarchy plugin and restores desktop dock/Hyprland state.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ID="gbenselum.sfomarchy"
TARGET_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/$PLUGIN_ID"

echo "[sfomarchy] Restoring desktop mode..."
bash "$REPO_DIR/plugin/scripts/hypr_mode.sh" exit || true

if [[ -L "$TARGET_DIR" || -d "$TARGET_DIR" ]]; then
  rm -rf "$TARGET_DIR"
  echo "[sfomarchy] Removed $TARGET_DIR"
fi

echo "[sfomarchy] Uninstalled. User config kept at ~/.config/omarchy/sfomarchy.json (delete manually if desired)."
