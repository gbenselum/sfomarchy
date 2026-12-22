#!/usr/bin/env bash
# Restores Omarchy's original Workspaces.qml from backup.
set -euo pipefail

TARGET="/usr/share/omarchy/shell/plugins/bar/widgets/Workspaces.qml"
BACKUP="/usr/share/omarchy/shell/plugins/bar/widgets/Workspaces.qml.sfomarchy.bak"

if [[ ! -f "$BACKUP" ]]; then
  echo "[sfomarchy] No backup found at $BACKUP; nothing to restore."
  exit 0
fi

if [[ ! -w "$TARGET" ]]; then
  exec sudo "$0" "$@"
fi

mv "$BACKUP" "$TARGET"
echo "[sfomarchy] Restored original $TARGET"
