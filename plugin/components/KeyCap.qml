import QtQuick

// Tactile split-keyboard keycap with GPU-only 0.93x press dip + Hyprland accent flash
// and optional key-repeat timer for Backspace / arrows.
Rectangle {
    id: keycap

    property var theme: null
    property bool reduceMotion: false
    property string label: ""
    property bool isModifier: false
    property bool isReactive: false
    property bool isToggled: false
    property bool repeatable: false

    signal keyTapped()

    height: isReactive ? 32 : 44
    radius: isReactive ? 8 : 10
    scale: ma.pressed ? 0.93 : 1.0

    color: {
        if (!theme) return "#24283b"
        if (ma.pressed) return Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.45)
        if (isToggled) return Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.34)
        if (isReactive) return Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.18)
        return isModifier ? Qt.rgba(theme.surfaceHi.r, theme.surfaceHi.g, theme.surfaceHi.b, 0.95)
                          : Qt.rgba(theme.surface.r, theme.surface.g, theme.surface.b, 0.94)
    }

    border.width: (ma.pressed || isToggled) ? 2 : 1
    border.color: {
        if (!theme) return "#7aa2f7"
        if (ma.pressed || isToggled) return theme.cyan
        if (isReactive) return Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.55)
        return Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.26)
    }

    Behavior on scale {
        enabled: !keycap.reduceMotion
        NumberAnimation { duration: 85; easing.type: Easing.OutCubic }
    }
    Behavior on color {
        enabled: !keycap.reduceMotion
        ColorAnimation { duration: 120 }
    }

    readonly property bool isIconKey: ["󰌑", "󰭜", "󰘶", "󰁍", "󰁝", "󰁔", "󰁅", "↵", "⌫", "←", "↑", "→", "↓"].indexOf(keycap.label) !== -1

    Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: keycap.label
        font.pixelSize: keycap.isIconKey ? 18 : (keycap.isReactive ? 12 : (keycap.isModifier ? 12 : 14))
        font.bold: keycap.isModifier || keycap.isReactive || keycap.isToggled
        font.family: (keycap.isReactive || keycap.isIconKey) ? "JetBrainsMono Nerd Font" : "Noto Sans"
        color: {
            if (!keycap.theme) return "#c0caf5"
            if (keycap.isModifier && !keycap.isToggled && !ma.pressed) return keycap.theme.accent
            return keycap.theme.fg
        }
    }

    Timer {
        id: repeatDelay
        interval: 380
        repeat: false
        onTriggered: repeatTick.start()
    }

    Timer {
        id: repeatTick
        interval: 65
        repeat: true
        onTriggered: keycap.keyTapped()
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        onPressed: {
            keycap.keyTapped()
            if (keycap.repeatable) repeatDelay.start()
        }
        onReleased: {
            repeatDelay.stop()
            repeatTick.stop()
        }
        onCanceled: {
            repeatDelay.stop()
            repeatTick.stop()
        }
    }
}
