import QtQuick
import Quickshell
import Quickshell.Io
import "./services"

// Central state machine for the per-workspace "touch" layout (`󰔴`).
// - Per-workspace: switching to a workspace in `touch` mode shows the 4 thumb radials;
//   Hyprland's native `touch-mode.lua` handles 0ms fullscreen tiling on window.open.
// - Keyboard detach/attach: automatically toggles the active workspace into/out of `touch` mode.
QtObject {
    id: ctrl

    readonly property string hyprScript: Qt.resolvedUrl("scripts/hypr_mode.sh").toString().replace("file://", "")
    readonly property string layoutScript: Qt.resolvedUrl("scripts/sfomarchy-layout-toggle").toString().replace("file://", "")
    readonly property string demoCmdFile: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/omarchy/sfomarchy-demo-cmd"

    // Zero-idle-cost command hook for scripts/record-real-demo.sh (automated hands-free video capture)
    property FileView demoCmdWatcher: FileView {
        path: ctrl.demoCmdFile
        watchChanges: true
        printErrors: false
        onFileChanged: {
            if (!ctrl.isPrimaryInstance) return
            demoCmdWatcher.reload()
            const raw = (demoCmdWatcher.text() || "").trim()
            if (!raw) return
            const parts = raw.split(":")
            const cmd = parts[0]
            const arg = parts.length > 1 ? parts[1] : ""
            if (cmd === "radial") {
                ctrl.activeRadialId = (arg === "close") ? "" : arg
            } else if (cmd === "keyboard") {
                ctrl.toggleSplitKeyboard(arg === "open")
            } else if (cmd === "expose") {
                ctrl.toggleExpose(arg === "open")
            } else if (cmd === "config") {
                ctrl.toggleConfigPanel(arg === "open")
            } else if (cmd === "dismiss") {
                ctrl.dismissAllOverlays()
            }
        }
    }

    property ConfigStore config: ConfigStore {}
    property ThemeSync theme: ThemeSync {}
    property KeyboardDetector keyboard: KeyboardDetector {
        property bool initialized: false
        onKeyboardAttachedChanged: {
            if (!ctrl.isPrimaryInstance || ctrl.config.mode !== "auto") return
            if (!initialized) {
                initialized = true
                if (!keyboardAttached) {
                    ctrl.setWorkspaceTouch(ctrl.context.activeWorkspaceId, true)
                }
                return
            }
            ctrl.setWorkspaceTouch(ctrl.context.activeWorkspaceId, !keyboardAttached)
        }
    }
    property ActiveContextTracker context: ActiveContextTracker {
        configStore: ctrl.config
        active: ctrl.isPrimaryInstance
        onActiveWorkspaceIsTouchChanged: {
            if (!ctrl.isPrimaryInstance) return
            if (!activeWorkspaceIsTouch) {
                if (ctrl.config.mode === "force_on") {
                    ctrl.config.setField("mode", "auto")
                }
                ctrl.dismissAllOverlays()
            }
        }
    }
    property KeyInjector injector: KeyInjector {}
    property GestureBridge gestures: GestureBridge {
        controller: ctrl
        configStore: ctrl.config
        keyInjector: ctrl.injector
    }

    // Only the primary/target monitor's BarWidget instance drives Hyprland state & touch overlays.
    property bool isPrimaryInstance: true

    // Widescreen-only tablet layout
    readonly property string orientation: "landscape"

    // Touch UI follows the active workspace's `touch` layout (with Force ON / Force OFF overrides)
    readonly property bool touchModeActive: {
        if (config.mode === "force_on") return true
        if (config.mode === "force_off") return false
        return context.activeWorkspaceIsTouch
    }

    // Overlay visibility flags (driven lazily via Loaders for 0% idle GPU cost)
    property bool splitKeyboardOpen: false
    property bool exposeOpen: false
    property bool configPanelOpen: false
    property string activeRadialId: ""   // "", "tl", "tr", "bl", "br"

    property int splitKeyboardHeightPx: 316

    onTouchModeActiveChanged: {
        if (!isPrimaryInstance) return
        if (touchModeActive) {
            enterTouchChrome()
        } else {
            exitTouchChrome()
        }
    }

    function runModeScript(args) {
        Quickshell.execDetached(["bash", ctrl.hyprScript].concat(args))
    }

    function setWorkspaceTouch(wsId, enabled) {
        Quickshell.execDetached(["bash", ctrl.layoutScript, "set", String(wsId || 1), enabled ? "on" : "off"])
        context.refresh()
    }

    function toggleCurrentWorkspaceTouch() {
        Quickshell.execDetached(["bash", ctrl.layoutScript, "toggle", String(context.activeWorkspaceId || 1)])
        context.refresh()
    }

    function validAddress(address) {
        return typeof address === "string" && /^0x[0-9a-fA-F]+$/.test(address)
    }

    function enterTouchChrome() {
        // Hide dock + apply low-power/scale (fullscreen tiling is handled natively by touch-mode.lua!)
        runModeScript([
            "enter",
            config.monitorName,
            config.lowPowerMode ? "1" : "0",
            String(config.touchDisplayScale),
            "0"
        ])
        context.refresh()
        theme.refresh()
    }

    function exitTouchChrome() {
        dismissAllOverlays()
        runModeScript(["exit", config.monitorName])
    }

    function toggleSplitKeyboard(force) {
        const next = (typeof force === "boolean") ? force : !splitKeyboardOpen
        if (next) {
            activeRadialId = ""
            exposeOpen = false
        }
        splitKeyboardOpen = next
    }

    function toggleExpose(force) {
        const next = (typeof force === "boolean") ? force : !exposeOpen
        if (next) {
            activeRadialId = ""
            if (splitKeyboardOpen) toggleSplitKeyboard(false)
            context.refresh()
        }
        exposeOpen = next
    }

    function toggleConfigPanel(force) {
        const next = (typeof force === "boolean") ? force : !configPanelOpen
        if (next) {
            activeRadialId = ""
            exposeOpen = false
        }
        configPanelOpen = next
    }

    function dismissAllOverlays() {
        activeRadialId = ""
        exposeOpen = false
        configPanelOpen = false
        if (splitKeyboardOpen) toggleSplitKeyboard(false)
    }

    function launchCommand(cmdStr) {
        if (!cmdStr) return
        if (cmdStr === "__sfomarchy_config__") {
            toggleConfigPanel(true)
            return
        }
        Quickshell.execDetached(["bash", "-lc", cmdStr])
    }

    function focusWindow(address) {
        if (!validAddress(address)) return
        let lua = "hl.dispatch(hl.dsp.focus({ window = \"address:" + address + "\" }))"
        if (touchModeActive && config.fullscreenTiling) {
            lua += "; hl.dispatch(hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"set\" }))"
        }
        Quickshell.execDetached(["hyprctl", "eval", lua])
        context.refresh()
    }

    function focusNextApp() {
        if (context.nextApp && validAddress(context.nextApp.address)) {
            focusWindow(context.nextApp.address)
        } else {
            Quickshell.execDetached(["hyprctl", "eval", "hl.dispatch(hl.dsp.window.cycle_next())"])
        }
    }

    function closeWindow(address) {
        if (!validAddress(address)) return
        Quickshell.execDetached([
            "hyprctl", "eval",
            "hl.dispatch(hl.dsp.window.close({ window = \"address:" + address + "\" }))"
        ])
        context.refresh()
    }

    function moveWindowToWorkspace(address, wsNum) {
        if (!validAddress(address)) return
        const ws = Math.max(1, Math.floor(Number(wsNum) || 1))
        Quickshell.execDetached([
            "hyprctl", "eval",
            "hl.dispatch(hl.dsp.window.move({ workspace = " + ws + ", window = \"address:" + address + "\", follow = false }))"
        ])
        context.refresh()
    }
}
