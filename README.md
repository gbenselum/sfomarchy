# sfomarchy

**Widescreen Two-Thumb Touch Workspace Layout (`󰔴`) for 10-inch Microsoft Surface Go on [Omarchy](https://omarchy.org) (Hyprland 0.57+ & Quickshell).**

Adds **`touch` (`󰔴`)** as a native 4th per-workspace layout alongside Omarchy's **Tiling (`󱓻`)**, **Floating (`󰔶`)**, and **Scrolling (`󰝥`)** modes — synced live with Hyprland's accent and Omarchy theme colors (Tokyo Night default).

## Quick Install
```bash
git clone https://github.com/gbenselum/sfomarchy.git
cd sfomarchy
./install.sh
```
`install.sh` will:
1. Ask if you want to reset `~/.config/omarchy/sfomarchy.json` to fresh defaults (when upgrading).
2. Install the Quickshell plugin to `~/.config/omarchy/plugins/gbenselum.sfomarchy` and validate it via `omarchy plugin validate`.
3. Install the native Hyprland Lua module (`~/.config/hypr/sfomarchy-touch-mode.lua`) and `sfomarchy-layout-toggle` (`~/.local/bin/`).
4. Optionally add `touch` (`󰔴`) directly into Omarchy's built-in `Workspaces.qml` bar icon (reversible via `./scripts/disable-4th-mode.sh`).
5. Restart the Omarchy shell so everything activates live.

## Features (v1.0.0)
- **4th Omarchy Workspace Layout (`󰔴`)**: Cycle per-workspace layouts via `SUPER + L` or the top-bar workspace icon (`Tiling 󱓻 → Floating 󰔶 → Scrolling 󰝥 → Touch 󰔴`). Entering a `touch` workspace shows the 4 thumb handles; switching to any other mode hides them cleanly.
- **Native Hyprland 0.57+ Lua Fullscreen Tiling**: `touch-mode.lua` hooks directly into `hl.on("window.open")` and `hl.on("window.move_to_workspace")` to tile and maximize every new window with 0 ms latency — no polling and zero double-tap needed.
- **Auto Keyboard Detection**: Event-driven sysfs/udev watcher (`detect_keyboard.py`) filters out fake ACPI/power/virtual devices; detaching the Type Cover automatically toggles the active workspace into `touch` mode, hides the dock, and enables Low-Power Tablet Mode (`blur`/`shadow`/`gaps` off).
- **Ergonomic Split Thumb Keyboard + Center Launcher Dashboard**:
  - Wide widescreen split halves with standard Backspace (`󰭜`) and Enter (`󰌑`) placement, lifted key-press preview popup, slide-off cancel, double-tap Caps Lock, and auto-return to `ABC` after Space in `123`/`SYM`.
  - **Long-Press Alternates** (`1–0` and common symbols right on `ABC` keys) plus a **Context-Reactive Top Strip** (Terminal/AI Agents: `Tab | ~/ ./` & `$ > 󰁅 󰁝`; Browser: `https:// www. .com .dev` & `Ctrl+L/T/W /`; plus Notes, Code, Chat, Files).
  - **Configurable Center Launcher Dashboard** between the split halves with running-app indicators and per-tile close (`󰅖`) buttons, editable live under `󰒓` → **Launcher**.
- **4 Vertically Movable Edge Radials**:
  - Upper radials (`SYS` / `WIN`): Omarchy Menu, Screenshot, Screen Record, Clipboard, Mute, Exposé, Close, Workspace Prev/Next, Config, plus a live **`NEXT`** active-window switcher slot.
  - Lower radials (`KBD`): Tap to summon/dismiss the split keyboard; **Double-Tap any handle** to open **Window Exposé** (3-column grid with workspace move & per-card close).
- **Hyprland Theme & Accent Sync**: Follows `general:col.active_border` and `~/.config/omarchy/current/theme/colors.toml` live.

## Uninstall
```bash
./uninstall.sh
./scripts/disable-4th-mode.sh   # if you enabled the built-in Workspaces.qml patch
```

## Documentation & Demos
- **Software Design Document**: [`docs/SDD.md`](docs/SDD.md)
- **Interactive HTML Mockup**: [`docs/mockup.html`](docs/mockup.html)
- **30s Feature Mockup Video (Tokyo Night)**: [`media/surface_go_touch_ui_demo.mp4`](media/surface_go_touch_ui_demo.mp4)
- **36s Animation Showcase Video**: [`media/surface_go_animations_demo.mp4`](media/surface_go_animations_demo.mp4)
