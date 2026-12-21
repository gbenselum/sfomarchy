# sfomarchy

**Surface Go 10" Two-Thumb Touch UI Plugin for [Omarchy](https://omarchy.org) (Hyprland + Quickshell).**

Automatically transforms a 10-inch Microsoft Surface Go into a two-thumb Portrait & Landscape tablet UI whenever no physical keyboard is attached — following Hyprland's active accent and Omarchy theme colors (Tokyo Night default).

## Quick Install on Your Surface Go Host
```bash
git clone https://github.com/gbenselum/sfomarchy.git
cd sfomarchy
./install.sh
```
> `./install.sh` copies `plugin/` into `~/.config/omarchy/plugins/gbenselum.sfomarchy`, creates `~/.config/omarchy/sfomarchy.json`, validates the manifest, and enables the `TOUCH · CFG` widget in your untouched Omarchy top bar. To update later, run `git pull && ./install.sh`.

### Optional Surface Go Packages
- `wtype` — native Wayland keystroke injection for the split keyboard (preinstalled on Omarchy)
- `iio-sensor-proxy` — provides `monitor-sensor` for automatic Portrait ↔ Landscape rotation

## Highlights
- **Auto Keyboard Detection**: Event-driven sysfs/udev watcher (`plugin/scripts/detect_keyboard.py`) ignores fake ACPI/power/virtual keyboards; detaching the Type Cover hides the Omarchy dock, enables fullscreen monocle tiling + Low-Power Tablet Mode, and restores everything on reattach.
- **Sensor-Driven Portrait & Landscape**: Adapts split keyboard width, Exposé grid columns (2 vs. 3), and per-orientation thumb handle heights via `iio-sensor-proxy`.
- **4 Movable Edge Radials**: Vertically draggable along the left/right bezels; top radials feature a live **Next App** prime slot + icon & name on every slice; bottom radials summon the **Split Thumb Keyboard**.
- **Context-Reactive Split Keyboard**: Top symbol strip adapts automatically to active windows (Terminal & AI Agents share Bash/CLI shortcuts; Browser gets `https://`, `.com`, `Ctrl+L/T/W`, etc.) and auto-resizes fullscreen windows above the keyboard (`addreserved`).
- **Double-Tap Window Exposé & Customizable macOS Gestures**: Double-tap any thumb handle (or 3-finger swipe up) for active-window Exposé with workspace move and per-card close (`x`), plus customizable gestures and GPU-only low-cost animations.
- **Untouched Omarchy Top Bar**: Adds a single `TOUCH · CFG` widget for quick Brightness/Volume controls, Reading Mode, Rotation Lock, and full shortcut customization.

## Documentation & Demos
- **Software Design Document**: [`docs/SDD.md`](docs/SDD.md)
- **Interactive HTML Mockup**: [`docs/mockup.html`](docs/mockup.html)
- **30s Feature Mockup Video (Tokyo Night)**: [`media/surface_go_touch_ui_demo.mp4`](media/surface_go_touch_ui_demo.mp4)
- **36s Animation Showcase Video**: [`media/surface_go_animations_demo.mp4`](media/surface_go_animations_demo.mp4)
