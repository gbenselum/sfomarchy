#!/usr/bin/env bash
# Idempotently integrates `touch` (󰔴) as the 4th workspace layout inside Omarchy's
# built-in Workspaces.qml widget (dwindle 󱓻 -> floating 󰔶 -> scrolling 󰝥 -> touch 󰔴).
# Safe to re-run after `omarchy update`; cleanly reversible with scripts/disable-4th-mode.sh.
set -euo pipefail

TARGET="/usr/share/omarchy/shell/plugins/bar/widgets/Workspaces.qml"
BACKUP="/usr/share/omarchy/shell/plugins/bar/widgets/Workspaces.qml.sfomarchy.bak"

if [[ ! -f "$TARGET" ]]; then
  echo "[sfomarchy] $TARGET not found; skipping built-in bar 4th-mode patch." >&2
  exit 1
fi

if [[ ! -w "$TARGET" ]]; then
  echo "[sfomarchy] Re-running with sudo to patch $TARGET ..."
  exec sudo "$0" "$@"
fi

if [[ ! -f "$BACKUP" ]]; then
  cp -a "$TARGET" "$BACKUP"
fi

python3 - "$TARGET" <<'PY'
import sys
p = sys.argv[1]
s = open(p, "r", encoding="utf-8").read()

# 1. Add touch glyph (󰔴 = down-facing triangle)
if 'if (mode === "touch") return "󰔴"' not in s:
    old = '    if (mode === "floating") return "󰔶"\n'
    new = '    if (mode === "floating") return "󰔶"\n    if (mode === "touch") return "󰔴"\n'
    assert old in s, "Could not find modeGlyph floating line in Workspaces.qml"
    s = s.replace(old, new, 1)

# 2. Read current layout via sfomarchy-layout-toggle (falls back to omarchy-hyprland-workspace-layout-current)
old_read = 'modeProc.command = ["omarchy-hyprland-workspace-layout-current", String(id)]'
new_read = 'modeProc.command = ["bash", "-lc", "if [ -x \\"$HOME/.local/bin/sfomarchy-layout-toggle\\" ]; then \\"$HOME/.local/bin/sfomarchy-layout-toggle\\" current " + String(id) + "; else omarchy-hyprland-workspace-layout-current " + String(id) + "; fi"]'
if old_read in s:
    s = s.replace(old_read, new_read, 1)

# 3. Click on workspace layout icon cycles all 4 modes (dwindle -> floating -> scrolling -> touch)
old_cycle = 'var command = "omarchy-hyprland-workspace-layout-toggle"'
new_cycle = 'var command = "[ -x \\"$HOME/.local/bin/sfomarchy-layout-toggle\\" ] && \\"$HOME/.local/bin/sfomarchy-layout-toggle\\" cycle next || omarchy-hyprland-workspace-layout-toggle"'
if old_cycle in s:
    s = s.replace(old_cycle, new_cycle, 1)

open(p, "w", encoding="utf-8").write(s)
print("[sfomarchy] Patched Workspaces.qml with 4th workspace layout: touch (󰔴)")
PY
