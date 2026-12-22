import QtQuick
import Quickshell

// Native Wayland keystroke & snippet injector via `wtype` (preinstalled on Omarchy).
// Never steals window focus because SplitKeyboardLayer uses WlrKeyboardFocus.None.
QtObject {
    id: injector

    property bool shiftActive: false
    property bool capsLockActive: false
    property bool ctrlActive: false
    property bool altActive: false
    property bool superActive: false
    property bool nextTapRightClick: false

    readonly property bool isUpper: shiftActive || capsLockActive

    function runWtype(args) {
        Quickshell.execDetached(["wtype"].concat(args))
    }

    function sendText(text) {
        if (!text) return
        if (ctrlActive || altActive || superActive) {
            const args = []
            if (ctrlActive) args.push("-M", "ctrl")
            if (altActive) args.push("-M", "alt")
            if (superActive) args.push("-M", "logo")
            if (isUpper) args.push("-M", "shift")
            args.push("-k", text.toLowerCase())
            if (isUpper) args.push("-m", "shift")
            if (superActive) args.push("-m", "logo")
            if (altActive) args.push("-m", "alt")
            if (ctrlActive) args.push("-m", "ctrl")
            runWtype(args)
            clearModifiers()
            return
        }
        const out = (isUpper && text.length === 1) ? text.toUpperCase() : text
        runWtype(["--", out])
        if (shiftActive && !capsLockActive) shiftActive = false
    }

    function sendSpecialKey(keyName) {
        const map = {
            "Space": "space",
            "⌫": "BackSpace",
            "󰭜": "BackSpace",
            "BackSpace": "BackSpace",
            "DEL": "BackSpace",
            "↵": "Return",
            "󰌑": "Return",
            "Return": "Return",
            "RET": "Return",
            "Esc": "Escape",
            "Escape": "Escape",
            "Tab": "Tab",
            "󰌒": "Tab",
            "←": "Left",
            "󰁍": "Left",
            "→": "Right",
            "󰁔": "Right",
            "↑": "Up",
            "󰁝": "Up",
            "Up": "Up",
            "↓": "Down",
            "󰁅": "Down",
            "PgU": "Prior",
            "Prior": "Prior",
            "PgD": "Next",
            "Next": "Next",
            "Home": "Home",
            "End": "End",
            "F2": "F2"
        }
        const sym = map[keyName] || keyName
        const args = []
        if (ctrlActive) args.push("-M", "ctrl")
        if (altActive) args.push("-M", "alt")
        if (superActive) args.push("-M", "logo")
        if (shiftActive) args.push("-M", "shift")
        args.push("-k", sym)
        if (shiftActive) args.push("-m", "shift")
        if (superActive) args.push("-m", "logo")
        if (altActive) args.push("-m", "alt")
        if (ctrlActive) args.push("-m", "ctrl")
        runWtype(args)
        clearModifiers()
    }

    function sendCombo(spec) {
        // Handles "Ctrl+c", "Ctrl+l", "Alt+Left", "Tab", "Escape", or raw snippet like "https://"
        if (!spec) return
        if (spec.indexOf("+") !== -1) {
            const parts = spec.split("+")
            const key = parts[parts.length - 1]
            const mods = parts.slice(0, -1).map(m => {
                const lm = m.toLowerCase()
                if (lm === "ctrl") return "ctrl"
                if (lm === "alt") return "alt"
                if (lm === "super" || lm === "meta" || lm === "logo") return "logo"
                if (lm === "shift") return "shift"
                return lm
            })
            const args = []
            for (let i = 0; i < mods.length; i++) args.push("-M", mods[i])
            args.push("-k", key)
            for (let i = mods.length - 1; i >= 0; i--) args.push("-m", mods[i])
            runWtype(args)
            return
        }
        const specialKeys = ["Tab", "Escape", "Esc", "Up", "Down", "Left", "Right", "Return", "BackSpace", "Prior", "Next", "F2"]
        if (specialKeys.indexOf(spec) !== -1) {
            sendSpecialKey(spec)
        } else {
            sendText(spec)
        }
    }

    function clearModifiers() {
        shiftActive = false
        ctrlActive = false
        altActive = false
        superActive = false
    }
}
