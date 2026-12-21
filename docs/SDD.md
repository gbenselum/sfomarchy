# Software Design Document: Surface Go Touch UI (`omarchy-touch-radials`)

> [!NOTE]
> **Status:** Draft for Review — No plugin code has been written yet. Review this SDD alongside the [Interactive Mockup](./mockup.html) and note any changes you want before implementation begins.

---

## 1. Overview & Goals

Transform a **10-inch Microsoft Surface Go** running **Omarchy (Hyprland + Quickshell)** into a comfortable, two-thumb tablet in **both Portrait and Landscape orientations** whenever no physical keyboard is attached.

### Core Requirements
1. **Automatic Activation**: Detect when no physical keyboard (Surface Type Cover, USB, or Bluetooth) is attached and automatically switch into **Touch UI Mode** (hiding the standard Omarchy dock and showing the edge radials). Restore the desktop layout automatically when a keyboard is reattached.
2. **Sensor-Driven Portrait & Landscape Ergonomics**: Uses the Surface Go's hardware accelerometer (`iio-sensor-proxy`) to rotate Hyprland and dynamically adapt the 4 thumb radials, split keyboard proportions, and Exposé grid for both **Portrait** (`1200×1800` / `1280×1920`) and **Landscape** (`1800×1200` / `1920×1280`) grips, with a quick Rotation Lock toggle.
3. **Fullscreen Tiling & Low-Power Mode**: In Touch UI Mode, Omarchy defaults to **fullscreen tiling (maximized monocle)** and optionally disables heavy Hyprland compositor effects (blur, shadows, gaps) for smoother performance and longer battery life on the Surface Go's iGPU. Normal Hyprland tiling and effects restore automatically when a keyboard is attached.
4. **Four Edge Radial Menus** (2 Left, 2 Right) — **Icon + Name on Every Item**:
   - **Top-Left & Top-Right Radials**: Launch **Most Used / Pinned Apps** (replacing the Omarchy dock), with the **first, most-reachable thumb slot** dynamically showing the **Next App** (with its live icon and name). Every radial item displays both the **app icon** and **app name underneath**.
   - **Bottom-Left & Bottom-Right Radials**: Tapping either brings up a **Split Thumb Keyboard** anchored to the bottom-left and bottom-right corners.
   - **Double-Tap Any Thumb Handle → Window Exposé**: Double-tapping any of the 4 edge handles opens an interactive **Exposé** grid of all active windows with per-thumbnail **Close (`✕`)** buttons and **drag-to-move** window/workspace management.
5. **Native Hyprland & Omarchy Theming**: Built as a Quickshell QML plugin in `~/.config/omarchy/plugins/<user>.surface-touch/`, dynamically following **Hyprland's active accent color, border palette, rounding, and Omarchy theme colors** (`hyprctl getoption general:col.active_border` + `~/.config/omarchy/current/theme/colors.toml`) with instant live reload on theme switches.

---

## 2. Ergonomics & Adaptive Layout (Portrait + Landscape)

On a 10" Surface Go (~140 mm × 210 mm active area), a thumb comfortably reaches ~55–65 mm inward from the left/right bezels in **either** orientation. Because the screen width changes significantly between Portrait (`140 mm`) and Landscape (`210 mm`), the UI adapts automatically when the accelerometer rotates the display:

| UI Element | Portrait Mode (`2:3`) | Landscape Mode (`3:2`) |
| :--- | :--- | :--- |
| **Split Thumb Keyboard** | `~46%` width per half (`~8%`–`12%` center gap) | `~36%` width per half (`~28%` open center gap so thumbs never over-stretch) |
| **Window Exposé Grid** | **2 columns** of window thumbnails | **3 columns** of window thumbnails |
| **Movable Thumb Handles** | Saves independent `portraitHandleY` (`tl/tr/bl/br`) | Saves independent `landscapeHandleY` (`tl/tr/bl/br`) |
| **Radial Fan Radius** | `~118–130 px` | `~125–140 px` |

```
┌──────────────────────────────────┐  ← Top Bar (Clock, Battery, Wi-Fi, Mode Pill + ⚙ Config Menu)
│                                  │
│         Active Window /          │
│         App Content Area         │
│                                  │
╭───╮                          ╭───╮  ← Upper Thumb Zone (~38–45% from top)
│TL │  Most Used Apps (Left)   │TR │    Most Used Apps (Right)
╰───╯                          ╰───╯
│                                  │
│                                  │
╭───╮                          ╭───╮  ← Lower Thumb Zone (~72–80% from top)
│BL │  Tap → Split Keyboard    │BR │    Tap → Split Keyboard
╰───╯                          ╰───╯
│                                  │
└──────────────────────────────────┘  (Standard Omarchy Dock is hidden in Touch Mode)
```

### Touch Target & Visual Specifications
- **Resting State (Edge Handles)**: Subtle translucent pill/tab handles (`28 px` wide × `72 px` tall, snapped flush to left/right edges, `~40%` opacity when idle) so they never obstruct reading or touch scrolling, with an enlarged invisible hit-box (`48 × 88 px`) for forgiving thumb taps.
- **Vertically Movable (Not Fixed)**: All 4 thumb handles (`TL`, `TR`, `BL`, `BR`) can be **slid up and down directly along the screen edge** to match however you're holding the tablet:
  - **Gesture**: Tap (`< 8 px` travel) opens the radial / toggles the split keyboard; **vertical drag along the edge** (`>= 8 px` Y-travel, or hold-and-slide) repositions the handle smoothly and saves its new Y-offset to `config.json`.
  - **Safe Bounds & Anti-Overlap**: Clamped between `14%` (below top bar) and `90%` (above bottom bezel), maintaining a minimum `14%` vertical gap between the upper and lower handle on the same edge.
  - **Symmetry Lock (Configurable)**: Toggleable in the Top Bar Config Menu — when enabled (default), sliding `TL` mirrors `TR` (and `BL` mirrors `BR`); when disabled, each of the 4 handles moves independently for asymmetric grips.
- **Expanded Radial Menu**: Semi-circular **180° inward fan** (`radius: 118–135 px`) with **5–6 wedge/pill items** (`>= 48 × 48 px` touch targets) curving naturally along the thumb's sweep arc.
- **Backdrop Dimmer**: Light scrim (`rgba(0,0,0,0.22)`) when a radial is open; tapping anywhere outside dismisses it immediately.

---

## 3. Interaction Design

### 3.1 Top Radials — Most Used Apps & Live "Next App" Slot (Dock Replacement)
Instead of a bottom dock that is hard to reach with thumbs while holding the tablet mid-height, the two top radials split your app switcher and launcher cleanly between both hands. **Every radial item displays both the app icon and the app name on the bottom.**

- **Prime Most-Reachable Slot (`0°` straight inward along natural thumb rest)**: Dynamically displays the **Next Active App** in the Hyprland window stack (with a subtle `NEXT` pill, the app's **icon**, and its **name**, e.g. `Chromium` or `Ghostty`), so a single short thumb flick cycles straight into the next app without guessing what's next.
- **Surrounding Radial Slots**:

| Radial | Prime Slot (Most Reachable) | Remaining Slots (Apps with Icon + Name) | Center Hub |
| :--- | :--- | :--- | :--- |
| **Top-Left (TL)** | **Next App** (live icon + name from window stack) | Top Pinned / Primary Apps (e.g., Browser, Ghostty, Notes, Files, Code) | Open full Omarchy App Launcher |
| **Top-Right (TR)** | **Next App** (or Previous App in stack, live icon + name) | Auto-ranked Most Used / Recent Apps & AI Agents (e.g., Agent, Chat, Music, Clip, Config) | Open Window Exposé |

### 3.2 Double-Tap Any Thumb Handle — Interactive Window Exposé
**Double-tapping any of the 4 edge handles** (`TL`, `TR`, `BL`, or `BR`, within `320 ms`) opens a full-screen touch **Exposé** overview of all active windows:
- **Window Thumbnails**: Displays live preview cards (via Hyprland `screencopy` / window snapshot) in a portrait 2-column grid, each showing the **app icon**, **app name**, and **workspace badge**.
- **Per-Thumbnail Close Icon (`✕`)**: Every thumbnail has a dedicated touch-sized close button (`36 × 36 px`) in its top-right corner (`hyprctl dispatch closewindow address:<addr>`) to dismiss apps quickly without focusing them first.
- **Tap to Focus**: Tapping any thumbnail brings that window to fullscreen focus and closes Exposé.
- **Drag to Move**: Pressing and dragging a window thumbnail lets you **move the selected window** to another workspace pill (`WS 1`, `WS 2`, `WS 3`, `+ New WS` along the bottom/top strip) or reorder it in the window stack (`hyprctl dispatch movetoworkspacesilent`).

**Data Source for "Most Used Apps"**:
- Seeded from `omarchy dock pinned` (so your existing pinned apps appear immediately).
- Augmented by a lightweight local launch-frequency counter (`~/.local/state/omarchy/touch-radials-usage.json`) tracking launches via Hyprland `openwindow` events so genuinely most-used apps bubble into the slots automatically (with an option to pin/lock specific slots).

**Interaction Modes (Both Supported)**:
- **Tap-to-Open, Tap-to-Launch**: Tap the edge tab to fan out the radial, then tap an app icon.
- **Press-Drag-Release (Flick)**: Touch the edge tab, slide thumb onto an app slice, and lift to launch in one fluid motion.

### 3.2 Bottom Radials — Split Thumb Keyboard
- **Primary Action (Tap BL or BR)**: Toggles the **Split Thumb Keyboard** on/off. Both halves slide/morph out from the bottom-left and bottom-right edges simultaneously.
- **Layout**:
  - **Left Half** (~42% width, anchored bottom-left): `Q W E R T` / `A S D F G` / `Shift Z X C V` / `123  Mod  Space`.
  - **Right Half** (~42% width, anchored bottom-right): `Y U I O P` / `H J K L ⌫` / `B N M , . ↵` / `Space  ←→  Hide`.
  - **Center Gap** (~16% width): Open, transparent pass-through so you can still see content between your thumbs (or optionally host a compact floating utility strip: Clipboard / Undo / Dictation).
- **Layers**:
  1. `ABC` (Primary QWERTY + Shift/Caps)
  2. `123 / SYM` (Numbers, brackets, Linux shell punctuation `| / ~ - _ $ \`)
  3. `NAV / MOD` (Sticky `Ctrl`, `Alt`, `Super`, `Esc`, `Tab`, `PgUp/PgDn`, Arrow cluster — essential for Omarchy / terminal use!)
- **Top "Reactive" Context Strip (Per-App Smart Symbols)**:
  - Docked directly along the **top edge of both split keyboard halves** (4–5 compact chips on the left half + 4–5 on the right half), so both thumbs can tap high-frequency symbols, snippets, or key-combos without switching layers.
  - Driven live by Hyprland's `activewindow` IPC event (`class` + `title` regex matching), with full user customization in the Top Bar Config Menu.
  - **Built-in Reactive Presets**:

  | Context | Matched Apps (Examples) | Left Thumb Top Strip | Right Thumb Top Strip |
  | :--- | :--- | :--- | :--- |
  | **Terminal & AI Agents** *(shared)* | Ghostty, Alacritty, Kitty, Foot, Claude Code, Codex, OpenCode, Antigravity, Pi | `\|`, `&&`, `~/`, `./`, `--` | `>`, `$( )`, `Tab`, `Ctrl+C`, `↑` |
  | **Browser** | Chromium, Firefox, Brave, Zen, Qutebrowser | `https://`, `www.`, `.com`, `.dev`, `Ctrl+L` | `Ctrl+T`, `Ctrl+W`, `←`, `→`, `/` |
  | **Notes & Markdown** | Obsidian, Omawrite, Plain, Neovim (`*.md`) | `# `, `- [ ] `, `` ``` ``, `[[ ]]`, `**` | `> `, `Ctrl+B`, `Ctrl+Z`, `Tab`, `Esc` |
  | **Code Editor / IDE** | Neovim, Zed, VS Code, Cursor | `=>`, `!=`, `{ }`, `( )`, `[ ]` | `//`, `;`, `Ctrl+P`, `Ctrl+/`, `Esc` |
  | **Chat & Email** | Slack, Discord, Signal, Mail, Element | `@`, `#`, `Shift+↵`, `Ctrl+K`, `👍` | `✅`, `🚀`, `Ctrl+Z`, `Ctrl+V`, `↵` |
  | **Files & PDF Reader** | Yazi, Thunar, Nautilus, Zathura, Evince | `/`, `~`, `Ctrl+F`, `F2`, `Space` | `PgUp`, `PgDn`, `+`, `-`, `Esc` |
  | **General (Fallback)** | Any other window | `Ctrl+C`, `Ctrl+V`, `Ctrl+Z`, `@`, `.com` | `( )`, `-`, `_`, `Tab`, `Esc` |

- **Optional Hold/Drag on Bottom Radials** *(configurable)*:
  - Holding & dragging on **BL** before releasing can trigger quick text/nav actions (Paste, Undo, Select All, Copy) without opening the full keyboard.
  - Holding & dragging on **BR** can trigger system quick actions (Enter, Backspace, Rotation Lock, Close Window).

### 3.4 Top Bar Configuration & Quick Controls Menu
The built-in **Omarchy top bar remains untouched** — this plugin simply registers a single **`TOUCH ⚙` widget** via `omarchy bar put`, giving one-tap access to a touch-friendly **Configuration & Quick Controls Panel**:
- **Quick Hardware Sliders**: Compact **Brightness** (`omarchy brightness display`) and **Volume / Mute** (`wpctl`) sliders right at the top of the panel (replacing detached Type Cover function keys), plus a 1-tap **Rotation Lock** and **Reading Mode** toggle.
- **Mode & Hardware**: Switch between `Auto (Keyboard Detect)`, `Force Touch UI`, and `Force Desktop`; toggle Low-Power Mode and dock auto-hiding.
- **Radials & App Shortcuts**: Customize every slot on **Top-Left**, **Top-Right**, **Bottom-Left**, and **Bottom-Right** radials (pick apps, shell commands, or Hyprland keybinds, and toggle Pinned vs. Auto-MRU ranking).
- **Reactive Keyboard Rules**: Edit the symbol/snippet chips for each context (`Terminal & Agents`, `Browser`, `Notes`, `Code`, `Chat`, `Reader`, or create new custom window-class rules).
- **Gestures**: Remap every 1-, 2-, 3-, and 4-finger gesture from a curated action dropdown (or custom Hyprland/shell command), disable individual gestures, or tune swipe threshold sensitivity.
- **Ergonomics & Motion**: Toggle **Symmetry Lock** (linked vs. independent left/right handle heights), reset handle positions, adjust Touch Mode display scaling, tune radial fan radius / split keyboard gap, and toggle **Reduce Motion**.

### 3.5 Tablet Safeguards & Quality-of-Life Details
1. **Auto-Resize Above Split Keyboard (Zero Prompt Occlusion)**: Opening the split keyboard applies a Wayland `exclusiveZone` (or Hyprland `monitor ..., addreserved, 0, <kbdHeight>, 0, 0`) so fullscreen terminals, AI agents, and chat apps automatically shrink above the keyboard — keeping bottom input prompts 100% visible while typing — and restore full height immediately when the keyboard closes.
2. **Palm Rejection & Reading Mode**: Edge handles ignore wide-area palm/multi-touch contacts and require a deliberate tap-release or vertical edge-drag. A 1-tap **Reading Mode** toggle in `TOUCH ⚙` collapses all 4 handles to minimal 3 px translucent slivers while reading PDFs or books.
3. **Automatic Touch Display Scaling**: Optionally bumps Hyprland monitor scale (e.g., `1.5×`–`1.75×`, configurable) or `omarchy display text size` when entering Touch Mode so small desktop buttons and browser tabs are thumb-friendly, and restores your desktop scale when the Type Cover reattaches.
4. **Lock Screen (`hyprlock`) Without a Physical Keyboard**: Supports a configurable Touch Mode idle-lock grace period and an optional lock-screen OSK fallback trigger so you are never locked out of `hyprlock` when detached.
5. **One-Shot Right-Click & Clipboard Helpers**: Includes `Copy` / `Paste` / `Undo` in both the `NAV` keyboard layer and Bottom-Left hold-drag radial, plus a one-shot **`R-Click`** modifier key in `NAV` so the next screen tap dispatches a right-click.

### 3.6 Tactile Low-Cost Animations & Hyprland Accent Reactions
Designed to make every interaction feel responsive and alive at 60 fps on the Surface Go's iGPU by animating **GPU-only properties** (`scale`, `x`/`y` translation, `opacity`, `color`, `border.color`, `110–220 ms OutCubic`) and **explicitly avoiding** live Kawase blur, drop shadows, and continuous idle loops (**0% idle GPU**):
- **Handles & Radials**: Tap squish (`0.93×`) + accent flash (`100 ms`), 18 ms staggered radial slice spring, `1.12×` hover pop + accent glow on active slice, launch pulse, and smooth live height badge during vertical drags.
- **Split Keyboard & Reactive Strip**: Corner slide-in (`180 ms`), per-keycap press dip (`0.93×`) + `120 ms` accent flash, and 4 px vertical slide + cross-fade + accent border flash when the active app switches reactive contexts.
- **Hyprland Windows & Exposé**: 160 ms horizontal fullscreen app slide, brief `180 ms` focus border flash, smooth window auto-resize above the split keyboard, Exposé card scale-in (`0.88 → 1.0`), target workspace pill accent flash on move, and red-flash shrink + smooth remaining-card glide on window close (`x`).
- **Config Drawer**: Smooth drop-down from the untouched Omarchy top bar with a gliding accent tab underline; includes a **Reduce Motion** toggle in `TOUCH ⚙`.

### 3.7 Customizable Multi-Touch Gestures (macOS-Style Defaults)
Every multi-touch and edge gesture is **fully customizable** in the `TOUCH ⚙` → **Gestures** tab (backed by `hyprgrass` on Hyprland or lightweight `lisgd` fallback for 3-/4-finger touch gestures, plus native Quickshell QML for 1-finger edge swipes). Native **1-finger scrolling** and **2-finger pinch-to-zoom** inside apps always pass through untouched.

| Gesture Slot | Default (macOS-Style) | Selectable Built-In Options |
| :--- | :--- | :--- |
| **3-Finger Swipe Up** | **Window Exposé** | `Window Exposé`, `Open App Launcher`, `Toggle Split Keyboard`, `Fullscreen / Tiled`, `Close Active Window`, `Custom`, `Disabled` |
| **3-Finger Swipe Down** | **Dismiss Exposé / Hide Keyboard** | `Dismiss Overlay / Keyboard`, `Minimize / Hide`, `Toggle Reading Mode`, `Close Active Window`, `Custom`, `Disabled` |
| **3-Finger Swipe Left / Right** | **Switch Workspaces** | `Next / Prev Workspace`, `Next / Prev App`, `Browser Back / Forward`, `Move Window to Next / Prev WS`, `Custom`, `Disabled` |
| **4-Finger Pinch In** | **Open App Launcher** | `Open App Launcher`, `Window Exposé`, `Toggle Reading Mode`, `Lock Screen`, `Custom`, `Disabled` |
| **4-Finger Swipe Left / Right** | **Cycle Next / Prev App** | `Next / Prev App`, `Next / Prev Workspace`, `Move Window to Next / Prev WS`, `Brightness +/-`, `Volume +/-`, `Custom`, `Disabled` |
| **2-Finger Edge Swipe (L/R)** | **Back / Forward (`Alt+←/→`)** | `Browser Back / Forward`, `Next / Prev App`, `Undo / Redo`, `Switch Workspaces`, `Custom`, `Disabled` |
| **1-Finger Top-Right Pull-Down** | **Open `TOUCH ⚙` Quick Controls** | `Open TOUCH ⚙ Panel`, `Toggle Rotation Lock`, `Toggle Reading Mode`, `Volume / Brightness OSD`, `Custom`, `Disabled` |
| **1-Finger Bottom-Center Pull-Up** | **Toggle Split Keyboard** | `Toggle Split Keyboard`, `Window Exposé`, `Open App Launcher`, `Custom`, `Disabled` |
| **Double-Tap Any Thumb Handle** | **Window Exposé** | `Window Exposé`, `Next App`, `Toggle Split Keyboard`, `Open App Launcher`, `Toggle Reading Mode`, `Custom`, `Disabled` |

- **Custom Action Support**: Any gesture can also be bound to an arbitrary Hyprland dispatcher (`hyprctl dispatch ...`), shell command, or keystroke combo (e.g., `Ctrl+Shift+T`).
- **Sensitivity & Scope**: Configurable swipe-distance threshold (`Short / Medium / Long`) and automatic disable when a physical keyboard is attached.

---

## 4. Automatic Detection & State Machine

```mermaid
stateDiagram-v2
    [*] --> Evaluating
    Evaluating --> DesktopMode : Physical Keyboard Detected
    Evaluating --> TouchMode : No Physical Keyboard
    DesktopMode --> TouchMode : Keyboard Detached (debounced 800ms)
    TouchMode --> DesktopMode : Keyboard Attached (debounced 400ms)
    DesktopMode --> TouchMode : Manual Override (Bar Pill)
    TouchMode --> DesktopMode : Manual Override (Bar Pill)
```

### Keyboard Detection Strategy
Surface Go and Linux input devices include several "fake" keyboards (power button, volume rocker, video bus, ACPI WMI keys) that must **not** falsely trigger Desktop Mode.

1. **Primary Signal**: Monitor Hyprland / `libinput` / `udev` input devices (`hyprctl -j devices` + `udevadm monitor --subsystem-match=input` or `/sys/class/input/event*`).
2. **Smart Filtering**:
   - Count a device as a **real physical keyboard** only if it exposes standard alphanumeric keycaps (`KEY_A`..`KEY_Z` + `KEY_SPACE`) via `/sys/class/input/eventX/device/capabilities/key`, AND is **not** our own virtual keyboard (`wvkbd` / `quickshell-vkbd` / `uinput`).
   - Specifically handles the **Surface Go Type Cover** (which detaches/attaches over the magnetic Pogo-pin USB/HID interface cleanly as a `udev` remove/add event) as well as any external USB or Bluetooth keyboard.
3. **Debounce**: `800 ms` delay on detach (avoids flicker if the magnetic Type Cover briefly loses contact) and `400 ms` on attach.

### Actions on Mode Transition

| Transition | Actions Taken |
| :--- | :--- |
| **Desktop → Touch Mode** | 1. Save current `omarchy dock visibility`, Hyprland tiling layout, monitor scale, and decoration settings.<br>2. Set `omarchy dock visibility off` (keeping the Omarchy top bar untouched).<br>3. Enable **Fullscreen Tiling** (monocle/maximized below top bar), optional **Touch Display Scale** (`1.5×`–`1.75×`), and **Low-Power Tablet Profile** (`gaps 0`, `border_size 0`, `blur/shadow off`, configurable).<br>4. Enable **Sensor Auto-Rotation** via `iio-sensor-proxy` (D-Bus `net.hadess.SensorProxy` → maps `normal`/`right-up`/`bottom-up`/`left-up` to Hyprland `transform 0/1/2/3` + synced touch input transform).<br>5. Show the 4 movable radial edge handles (layer-shell `Overlay`). |
| **Touch → Desktop Mode** | 1. Hide split keyboard (clearing bottom `addreserved`), Exposé, and all 4 radial overlays (unloaded via QML `Loader`).<br>2. Restore saved `omarchy dock visibility`, monitor scale, Hyprland tiling, and blur/shadow/gap settings.<br>3. Pause sensor auto-rotation and restore standard landscape orientation (`transform, 0`). |

---

## 5. Technical Architecture

### Plugin Structure
Located at `~/.config/omarchy/plugins/gabriel.surface-touch/`:

```text
~/.config/omarchy/plugins/gabriel.surface-touch/
├── plugin.json                  # Omarchy shell plugin manifest
├── config.json                  # User preferences (positions, apps, auto-rotate, split width)
├── TouchPlugin.qml              # Entry point: bar status/override pill + overlay loader
├── services/
│   ├── KeyboardDetector.qml     # udev / hyprctl physical-keyboard watcher (debounced)
│   ├── OrientationWatcher.qml   # iio-sensor-proxy D-Bus watcher → Hyprland transform + UI layout
│   ├── GestureBridge.qml        # hyprgrass / lisgd + edge gesture dispatcher (user-customizable)
│   ├── AppUsageTracker.qml      # Tracks most-used apps + reads omarchy dock pinned apps
│   ├── ActiveContextTracker.qml # Watches Hyprland activewindow for reactive keyboard rules
│   ├── ThemeSync.qml            # Reads Hyprland accent/rounding + watches current theme live
│   └── KeyInjector.qml          # Sends keystrokes & text snippets via virtual-keyboard / wtype
├── overlays/
│   ├── RadialHandle.qml         # Movable edge pill + 180° fan (Next App + icon/name) + double-tap
│   ├── TouchRadialsLayer.qml    # Wayland PanelWindow hosting TL, TR, BL, BR radials
│   ├── ExposeOverlay.qml        # Double-tap active-window Exposé (drag-to-move + close button)
│   ├── SplitKeyboardLayer.qml   # Left & Right split thumb keyboard + reactive top strip
│   └── ConfigPanel.qml          # Top-bar triggered touch Config & Shortcuts editor
└── components/
    ├── RadialSlice.qml          # Individual icon/action wedge with touch ripple
    └── KeyCap.qml               # Tactile keycap with press popup & key-repeat timer
```

### Key Technical Details (Wayland / Hyprland)
- **Click-Through Overlay**: The `TouchRadialsLayer` uses Quickshell `PanelWindow` on `WlrLayer.Overlay` with a dynamic `Region` input mask (`mask: Region { ... }`) covering **only** the 4 edge handles when closed, and expanding to the full screen only while a radial is open. This ensures 100% normal touch scrolling, pinching, and tapping in underlying apps.
- **Non-Focusing Split Keyboard**: `SplitKeyboardLayer` sets `WlrKeyboardFocus.None` (`focusable: false`) so tapping keys **never steals focus** from the active text field or terminal.
- **Keystroke Injection**: Uses Wayland `zwp_virtual_keyboard_v1` (via `wtype` / lightweight helper or Quickshell virtual keyboard bridge) so keystrokes work natively across Wayland apps (Chromium, Firefox, Ghostty/Alacritty, GTK, Qt) without needing XWayland.
- **Hyprland Accent & Live Theme Synchronization (`ThemeSync.qml`)**:
  - Reads Hyprland's live runtime options via `hyprctl -j getoption`:
    - `general:col.active_border` → primary radial handle glow, active keycap highlight, reactive symbol border/tint, and top-bar `TOUCH ⚙` pill accent.
    - `general:col.inactive_border` → resting handle & keycap borders.
    - `decoration:rounding` → radial pill, keycap, and config drawer corner radii.
  - Reads `~/.config/omarchy/current/theme/colors.toml` (and Quickshell's Omarchy theme tokens) for `background`, `foreground`, `accent`, `color0`–`color15`, and surface glass alpha.
  - Subscribes to Hyprland's `configreloaded` IPC event and watches `~/.config/omarchy/current/theme/` so switching themes (`omarchy theme set <name>`) or tweaking Hyprland borders updates all 4 radials, the split keyboard, and the config drawer immediately with zero restart.

---

## 6. Verification Plan (Post-Approval)
1. Validate QML syntax & bar widget rendering via `omarchy agent look plugin ~/.config/omarchy/plugins/gabriel.surface-touch/`.
2. Test `KeyboardDetector` against simulated detach/attach and live Surface Go Type Cover connect/disconnect.
3. Verify click-through `Region` masking so underlying apps receive all touch events outside the 4 handles.
4. Verify non-focusing keystroke injection into terminal, browser, and native Qt/GTK text inputs.

---

## 7. Open Design Questions for Your Review

Before we start building, please try the [Interactive Mockup](./mockup.html) and let me know your preferences on:

1. **Top-Left vs. Top-Right App Split**:
   - **Option A (Recommended)**: Top-Left = Pinned / Favorite apps (5 slots) + Launcher; Top-Right = Auto-ranked Most Used / Recent apps (5 slots) + Window Switcher.
   - **Option B**: Both radials split the top 10 Most Used apps (odd ranks left, even ranks right).
2. **Bottom Radials Behavior**:
   - **Option A (Recommended)**: Tap = Toggle Split Keyboard; Press-and-drag = Quick radial shortcuts (Copy/Paste/Undo on Left; Esc/Enter/Close/Rotate on Right).
   - **Option B**: Pure single-purpose Split Keyboard toggle (no drag slices, simpler & accidental-drag proof).
3. **Auto-Rotation**:
   - Should detaching the keyboard automatically rotate the screen to portrait (`transform 1` / `3`), or rely on the Surface Go's accelerometer (`iio-sensor-proxy`)?
4. **Vertical Placement**:
   - Use the sliders in the mockup to check if **~40% (top radials)** and **~76% (bottom radials)** feel right for how you hold the 10" Surface Go, or if you'd like them higher/lower.
5. **Split Keyboard Layout & Reactive Presets**:
   - Standard QWERTY split, or do you use another layout (e.g., Colemak, Spanish/Portuguese accents)?
   - Which of the extra reactive presets (Notes/Markdown, Code Editor, Chat/Email, Files/PDF) should be enabled by default alongside **Terminal/Agents** and **Browser**?
