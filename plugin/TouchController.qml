import QtQuick
import Quickshell
import "./services"

// Central state machine coordinating keyboard detection, orientation sensors,
// Hyprland fullscreen/low-power mode, auto-resize above split keyboard, and overlays.
QtObject {
    id: ctrl

    readonly property string hyprScript: Qt.resolvedUrl("scripts/hypr_mode.sh").toString().replace("file://", "")

    property ConfigStore config: ConfigStore {}
    property ThemeSync theme: ThemeSync {}
    property KeyboardDetector keyboard: KeyboardDetector {}
    property OrientationWatcher sensor: OrientationWatcher {
        enabled: ctrl.isPrimaryInstance && ctrl.touchModeActive && ctrl.config.autoRotate
        locked: ctrl.config.rotationLocked
        monitorName: ctrl.config.monitorName
        onRotationRequested: (newOrient, tf) => {
            if (ctrl.isPrimaryInstance) ctrl.applyRotation(tf)
        }
    }
    property ActiveContextTracker context: ActiveContextTracker {
        configStore: ctrl.config
        active: ctrl.isPrimaryInstance && ctrl.touchModeActive
    }
    property KeyInjector injector: KeyInjector {}
    property GestureBridge gestures: GestureBridge {
        controller: ctrl
        configStore: ctrl.config
        keyInjector: ctrl.injector
    }

    // Only the primary/target monitor's BarWidget instance drives Hyprland state & touch overlays.
    property bool isPrimaryInstance: true

    // Derived Touch UI active state
    readonly property bool touchModeActive: {
        if (config.mode === "force_on") return true
        if (config.mode === "force_off") return false
        return !keyboard.keyboardAttached
    }

    readonly property string orientation: sensor.orientation

    // Overlay visibility flags (driven lazily via Loaders for 0% idle GPU cost)
    property bool splitKeyboardOpen: false
    property bool exposeOpen: false
    property bool configPanelOpen: false
    property string activeRadialId: ""   // "", "tl", "tr", "bl", "br"

    property int splitKeyboardHeightPx: 290

    onTouchModeActiveChanged: {
        if (!isPrimaryInstance) return
        if (touchModeActive) {
            enterTouchMode()
        } else {
            exitTouchMode()
        }
    }

    function runModeScript(args) {
        Quickshell.execDetached(["bash", ctrl.hyprScript].concat(args))
    }

    function validAddress(address) {
        return typeof address === "string" && /^0x[0-9a-fA-F]+$/.test(address)
    }

    function enterTouchMode() {
        runModeScript([
            "enter",
            config.monitorName,
            config.lowPowerMode ? "1" : "0",
            String(config.touchDisplayScale),
            config.fullscreenTiling ? "1" : "0"
        ])
        context.refresh()
        theme.refresh()
    }

    function exitTouchMode() {
        dismissAllOverlays()
        runModeScript(["exit", config.monitorName])
    }

    function applyRotation(transformVal) {
        runModeScript([
            "rotate",
            config.monitorName,
            String(transformVal),
            String(config.touchDisplayScale)
        ])
    }

    function updateKeyboardReserve(open) {
        runModeScript([
            "reserve",
            config.monitorName,
            open ? String(splitKeyboardHeightPx) : "0"
        ])
    }

    function toggleSplitKeyboard(force) {
        const next = (typeof force === "boolean") ? force : !splitKeyboardOpen
        if (next) {
            activeRadialId = ""
            exposeOpen = false
        }
        splitKeyboardOpen = next
        updateKeyboardReserve(next)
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
        if (config.fullscreenTiling) {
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
