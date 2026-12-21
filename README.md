# sfomarchy

**Surface Go 10" Two-Thumb Touch UI Plugin for [Omarchy](https://omarchy.org) (Hyprland + Quickshell).**

Automatically transforms a 10-inch Microsoft Surface Go into a two-thumb Portrait & Landscape tablet UI whenever no physical keyboard is attached — following Hyprland's active accent and Omarchy theme colors (Tokyo Night default).

## Highlights
- **Auto Keyboard Detection**: Hides the Omarchy dock, switches to fullscreen monocle tiling + Low-Power Tablet Mode, and restores desktop mode when the Type Cover or any physical keyboard is attached.
- **Sensor-Driven Portrait & Landscape**: Adapts layout, split keyboard width, Exposé columns, and per-orientation thumb handle heights via `iio-sensor-proxy`.
- **4 Movable Edge Radials**: Vertically draggable along the left/right bezels; top radials feature a live **Next App** prime slot + icon & name on every slice; bottom radials summon the **Split Thumb Keyboard**.
- **Context-Reactive Split Keyboard**: Top symbol strip adapts automatically to active windows (Terminal & AI Agents share Bash/CLI shortcuts; Browser gets `https://`, `.com`, `Ctrl+L/T/W`, etc.) and auto-resizes fullscreen windows above the keyboard.
- **Double-Tap Window Exposé & Customizable macOS Gestures**: Double-tap any thumb handle (or 3-finger swipe up) for active-window Exposé with workspace move and per-card close (`×`), plus customizable multi-touch gestures and low-cost GPU-only animations.
- **Untouched Omarchy Top Bar**: Adds a single `TOUCH · CFG` widget for quick Brightness/Volume sliders, Reading Mode, Rotation Lock, and full shortcut customization.

## Repository Contents
- **Software Design Document**: [`docs/SDD.md`](docs/SDD.md)
- **Interactive HTML Mockup**: [`docs/mockup.html`](docs/mockup.html)
- **30s Feature Mockup Video (Tokyo Night)**: [`media/surface_go_touch_ui_demo.mp4`](media/surface_go_touch_ui_demo.mp4)
- **36s Animation Showcase Video**: [`media/surface_go_animations_demo.mp4`](media/surface_go_animations_demo.mp4)
