#!/usr/bin/env bash
# Installs the sfomarchy Surface Go Touch UI plugin + native Hyprland `touch` workspace layout.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ID="gbenselum.sfomarchy"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
TARGET_DIR="$CONFIG_HOME/omarchy/plugins/$PLUGIN_ID"
USER_CFG="$CONFIG_HOME/omarchy/sfomarchy.json"
HYPR_LUA_DST="$CONFIG_HOME/hypr/sfomarchy-touch-mode.lua"
HYPR_MAIN="$CONFIG_HOME/hypr/hyprland.lua"
BIN_DIR="$HOME/.local/bin"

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
mkdir -p "$(dirname "$TARGET_DIR")" "$CONFIG_HOME/hypr" "$BIN_DIR"
chmod +x "$REPO_DIR/plugin/scripts/detect_keyboard.py" "$REPO_DIR/plugin/scripts/hypr_mode.sh" "$REPO_DIR/plugin/scripts/sfomarchy-layout-toggle"

# Copy plugin directory cleanly (Omarchy disallows symlinks inside plugin folders)
rm -rf "$TARGET_DIR"
cp -R "$REPO_DIR/plugin" "$TARGET_DIR"
chmod +x "$TARGET_DIR/scripts/detect_keyboard.py" "$TARGET_DIR/scripts/hypr_mode.sh" "$TARGET_DIR/scripts/sfomarchy-layout-toggle"

# Install sfomarchy-layout-toggle into ~/.local/bin
cp "$REPO_DIR/plugin/scripts/sfomarchy-layout-toggle" "$BIN_DIR/sfomarchy-layout-toggle"
chmod +x "$BIN_DIR/sfomarchy-layout-toggle"

# Install native Hyprland 0.57+ Lua `touch` workspace layout module
cp "$REPO_DIR/plugin/hypr/touch-mode.lua" "$HYPR_LUA_DST"
LUA_LINE='dofile((os.getenv("HOME") or "") .. "/.config/hypr/sfomarchy-touch-mode.lua")'
if [[ -f "$HYPR_MAIN" ]] && ! grep -Fq "sfomarchy-touch-mode.lua" "$HYPR_MAIN"; then
  printf '\n-- sfomarchy "touch" workspace layout (󰔴)\n%s\n' "$LUA_LINE" >> "$HYPR_MAIN"
  echo "[sfomarchy] Added touch-mode.lua loader to $HYPR_MAIN"
fi
# Hot-load into running Hyprland session immediately (no relogin needed)
if command -v hyprctl >/dev/null 2>&1; then
  hyprctl eval "$LUA_LINE" >/dev/null 2>&1 || true
fi

# Optionally integrate `touch` (󰔴) directly into Omarchy's built-in Workspaces bar icon
if [[ -f /usr/share/omarchy/shell/plugins/bar/widgets/Workspaces.qml ]]; then
  if ! grep -Fq 'if (mode === "touch") return "󰔴"' /usr/share/omarchy/shell/plugins/bar/widgets/Workspaces.qml; then
    if [[ -t 0 ]]; then
      read -r -p "[sfomarchy] Add 'touch' (󰔴) as the 4th mode directly in Omarchy's Workspaces bar icon? (uses sudo) [Y/n]: " patch_ans
      if [[ -z "$patch_ans" || "${patch_ans,,}" == "y" || "${patch_ans,,}" == "yes" ]]; then
        bash "$REPO_DIR/scripts/enable-4th-mode.sh" || true
      fi
    fi
  else
    echo "[sfomarchy] Omarchy Workspaces.qml already has 4th mode 'touch' (󰔴)."
  fi
fi

if [[ ! -f "$USER_CFG" ]]; then
  cp "$REPO_DIR/plugin/config.default.json" "$USER_CFG"
  echo "[sfomarchy] Created default user config at $USER_CFG"
fi

# Register and enable the 󰔴 Touch layout widget in the untouched Omarchy top bar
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

# Restart Omarchy shell so both Workspaces.qml (󰔴) and sfomarchy reload live
if command -v omarchy >/dev/null 2>&1; then
  echo "[sfomarchy] Restarting Omarchy shell..."
  omarchy restart shell >/dev/null 2>&1 || true
fi

echo "[sfomarchy] Done! Tap 󰔴 in the top bar (or detach your Type Cover) to toggle the Touch workspace layout."
