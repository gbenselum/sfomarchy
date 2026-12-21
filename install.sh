#!/usr/bin/env bash
# Installs the sfomarchy Surface Go Touch UI plugin into Omarchy (~/.config/omarchy/plugins/)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ID="gbenselum.sfomarchy"
TARGET_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/$PLUGIN_ID"
USER_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/sfomarchy.json"

echo "[sfomarchy] Installing plugin to $TARGET_DIR ..."
mkdir -p "$(dirname "$TARGET_DIR")"
chmod +x "$REPO_DIR/plugin/scripts/detect_keyboard.py" "$REPO_DIR/plugin/scripts/hypr_mode.sh"

# Copy plugin directory cleanly (Omarchy disallows symlinks for plugin folders)
rm -rf "$TARGET_DIR"
cp -R "$REPO_DIR/plugin" "$TARGET_DIR"
chmod +x "$TARGET_DIR/scripts/detect_keyboard.py" "$TARGET_DIR/scripts/hypr_mode.sh"

if [[ ! -f "$USER_CFG" ]]; then
  cp "$REPO_DIR/plugin/config.default.json" "$USER_CFG"
  echo "[sfomarchy] Created default user config at $USER_CFG"
fi

# Register and enable the TOUCH · CFG pill in the untouched Omarchy top bar
if command -v omarchy >/dev/null 2>&1; then
  omarchy plugin validate "$TARGET_DIR"
  sleep 1
  if omarchy bar put "$PLUGIN_ID" --section right 2>/dev/null || omarchy plugin enable "$PLUGIN_ID" 2>/dev/null; then
    echo "[sfomarchy] Enabled $PLUGIN_ID on the Omarchy bar."
  else
    echo "[sfomarchy] Note: run 'omarchy bar put $PLUGIN_ID --section right' once inside an active Omarchy session."
  fi
fi

# Check recommended runtime dependencies
echo "[sfomarchy] Checking optional/recommended dependencies:"
for bin in wtype hyprctl jq monitor-sensor; do
  if command -v "$bin" >/dev/null 2>&1; then
    echo "  [OK] $bin"
  else
    echo "  [MISSING] $bin (install iio-sensor-proxy for monitor-sensor, wtype for Wayland key injection)"
  fi
done

echo "[sfomarchy] Done! Detach your Surface Type Cover (or tap TOUCH · CFG in the top bar) to activate."
