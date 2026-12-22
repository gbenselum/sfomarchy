#!/usr/bin/env bash
# Installs the sfomarchy Surface Go Touch UI plugin into Omarchy (~/.config/omarchy/plugins/)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ID="gbenselum.sfomarchy"
TARGET_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/$PLUGIN_ID"
USER_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/sfomarchy.json"

if [[ -f "$USER_CFG" ]]; then
  if [[ "${1:-}" == "--reset-config" ]]; then
    rm -f "$USER_CFG"
    echo "[sfomarchy] Removed existing config ($USER_CFG); will install fresh defaults."
  elif [[ -t 0 ]]; then
    read -r -p "[sfomarchy] Existing config found at $USER_CFG. Remove and reset to defaults? [y/N]: " reset_ans
    if [[ "${reset_ans,,}" == "y" || "${reset_ans,,}" == "yes" ]]; then
      rm -f "$USER_CFG"
      echo "[sfomarchy] Removed $USER_CFG; fresh defaults will be installed."
    else
      echo "[sfomarchy] Keeping existing $USER_CFG."
    fi
  fi
fi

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

# Check runtime dependencies
echo "[sfomarchy] Checking dependencies:"
for bin in wtype hyprctl jq; do
  if command -v "$bin" >/dev/null 2>&1; then
    echo "  [OK] $bin"
  else
    echo "  [MISSING] $bin"
  fi
done

echo "[sfomarchy] Done! Detach your Surface Type Cover (or tap TOUCH · CFG in the top bar) to activate."
