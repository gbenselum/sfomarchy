import QtQuick
import Quickshell

// Dispatches customizable multi-touch & edge gesture actions configured in TOUCH · CFG -> Gestures.
QtObject {
    id: bridge

    property var controller: null
    property var configStore: null
    property var keyInjector: null

    readonly property var availableActions: [
        { id: "expose", label: "Window Exposé" },
        { id: "dismiss", label: "Dismiss Overlay / Keyboard" },
        { id: "workspace_next", label: "Next Workspace" },
        { id: "workspace_prev", label: "Previous Workspace" },
        { id: "app_next", label: "Next Fullscreen App" },
        { id: "app_prev", label: "Previous Fullscreen App" },
        { id: "launcher", label: "Open App Launcher" },
        { id: "toggle_keyboard", label: "Toggle Split Keyboard" },
        { id: "open_config", label: "Open TOUCH · CFG Panel" },
        { id: "browser_back", label: "Browser Back (Alt+←)" },
        { id: "browser_forward", label: "Browser Forward (Alt+→)" },
        { id: "toggle_reading", label: "Toggle Reading Mode" },
        { id: "toggle_rotation_lock", label: "Toggle Rotation Lock" },
        { id: "close_active", label: "Close Active Window" },
        { id: "disabled", label: "Disabled" }
    ]

    function triggerGesture(gestureKey) {
        if (!configStore || !configStore.data || !configStore.data.gestures) return
        const actionId = configStore.data.gestures[gestureKey] || "disabled"
        executeAction(actionId)
    }

    function runShell(cmdArgs) {
        Quickshell.execDetached(cmdArgs)
    }

    function executeAction(actionId) {
        if (!actionId || actionId === "disabled") return
        if (actionId === "expose" && controller) {
            controller.toggleExpose()
        } else if (actionId === "dismiss" && controller) {
            controller.dismissAllOverlays()
        } else if (actionId === "toggle_keyboard" && controller) {
            controller.toggleSplitKeyboard()
        } else if (actionId === "open_config" && controller) {
            controller.toggleConfigPanel()
        } else if (actionId === "toggle_reading" && configStore) {
            configStore.setField("readingMode", !configStore.readingMode)
        } else if ((actionId === "toggle_rotation_lock" || actionId === "internal:toggleRotationLock") && configStore) {
            configStore.setField("rotationLocked", !configStore.rotationLocked)
        } else if (actionId === "workspace_next") {
            runShell(["hyprctl", "eval", "hl.dispatch(hl.dsp.focus({ workspace = \"m+1\" }))"])
        } else if (actionId === "workspace_prev") {
            runShell(["hyprctl", "eval", "hl.dispatch(hl.dsp.focus({ workspace = \"m-1\" }))"])
        } else if (actionId === "app_next" && controller) {
            controller.focusNextApp()
        } else if (actionId === "app_prev") {
            runShell(["hyprctl", "eval", "hl.dispatch(hl.dsp.window.cycle_next({ next = false }))"])
        } else if (actionId === "launcher") {
            runShell(["bash", "-lc", "omarchy menu toggle || omarchy-menu || omarchy-launch-walker || walker || fuzzel"])
        } else if (actionId === "browser_back" && keyInjector) {
            keyInjector.sendCombo("Alt+Left")
        } else if (actionId === "browser_forward" && keyInjector) {
            keyInjector.sendCombo("Alt+Right")
        } else if (actionId === "close_active") {
            runShell(["hyprctl", "eval", "hl.dispatch(hl.dsp.window.close())"])
        } else if (actionId.startsWith("key:") && keyInjector) {
            keyInjector.sendCombo(actionId.slice(4))
        } else if (actionId.startsWith("hypr:")) {
            const sub = actionId.slice(5).trim()
            if (sub === "killactive") {
                runShell(["hyprctl", "eval", "hl.dispatch(hl.dsp.window.close())"])
            } else if (sub.startsWith("hl.")) {
                runShell(["hyprctl", "eval", sub])
            } else {
                runShell(["hyprctl", "dispatch", sub])
            }
        } else if (actionId.startsWith("cmd:")) {
            runShell(["bash", "-lc", actionId.slice(4)])
        }
    }
}
