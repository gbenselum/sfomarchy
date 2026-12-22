import QtQuick

// Tactile split-keyboard keycap:
// - Floating lifted press-preview popup above thumb
// - Long-press alternate character (subLabel) after 320ms hold (eliminates layer switching!)
// - Fire-on-release with slide-off cancel for regular keys; immediate fire + repeat for Backspace/arrows
// - GPU-only 0.93x press dip + Hyprland accent flash
Rectangle {
    id: keycap

    property var theme: null
    property bool reduceMotion: false
    property string label: ""
    property string subLabel: ""          // Optional long-press alternate (e.g. "1" on "q", "?" on ".")
    property bool isModifier: false
    property bool isReactive: false
    property bool isToggled: false
    property bool repeatable: false

    signal keyTapped()
    signal alternateTapped(string altValue)

    property bool longPressTriggered: false

    height: isReactive ? 34 : 46
    radius: isReactive ? 8 : 10
    z: ma.pressed ? 50 : 1
    scale: ma.pressed ? 0.93 : 1.0

    color: {
        if (!theme) return "#24283b"
        if (ma.pressed) return Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.48)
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
        NumberAnimation { duration: 80; easing.type: Easing.OutCubic }
    }
    Behavior on color {
        enabled: !keycap.reduceMotion
        ColorAnimation { duration: 110 }
    }

    readonly property bool isIconKey: ["󰌑", "󰭜", "󰘶", "󰌒", "󰁍", "󰁝", "󰁔", "󰁅", "↵", "⌫", "←", "↑", "→", "↓"].indexOf(keycap.label) !== -1
    readonly property bool showPopup: ma.pressed && !isReactive && !isModifier && label.length > 0

    // Subtle corner sub-label for long-press alternate
    Text {
        visible: keycap.subLabel.length > 0
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 2
        anchors.rightMargin: 5
        textFormat: Text.PlainText
        text: keycap.subLabel
        font.pixelSize: 9
        font.family: "JetBrainsMono Nerd Font"
        color: keycap.longPressTriggered && keycap.theme
            ? keycap.theme.cyan
            : (keycap.theme ? Qt.rgba(keycap.theme.subtle.r, keycap.theme.subtle.g, keycap.theme.subtle.b, 0.72) : "#7f89b0")
    }

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: keycap.subLabel.length > 0 ? 3 : 0
        textFormat: Text.PlainText
        text: keycap.label
        font.pixelSize: keycap.isIconKey ? 19 : (keycap.isReactive ? 12 : (keycap.isModifier ? 12 : 16))
        font.bold: keycap.isModifier || keycap.isReactive || keycap.isToggled
        font.family: (keycap.isReactive || keycap.isIconKey) ? "JetBrainsMono Nerd Font" : "Noto Sans"
        color: {
            if (!keycap.theme) return "#c0caf5"
            if (keycap.isModifier && !keycap.isToggled && !ma.pressed) return keycap.theme.accent
            return keycap.theme.fg
        }
    }

    // Lifted Floating Key-Press Preview Popup (visible above thumb!)
    Rectangle {
        visible: keycap.showPopup
        width: Math.max(keycap.width + 10, 48)
        height: 46
        radius: 12
        anchors.horizontalCenter: parent.horizontalCenter
        y: -height - 8
        color: keycap.theme ? Qt.rgba(keycap.theme.surfaceHi.r, keycap.theme.surfaceHi.g, keycap.theme.surfaceHi.b, 0.98) : "#313650"
        border.width: 2
        border.color: keycap.longPressTriggered && keycap.theme ? keycap.theme.cyan : (keycap.theme ? keycap.theme.accent : "#7aa2f7")

        Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: (keycap.longPressTriggered && keycap.subLabel.length > 0) ? keycap.subLabel : keycap.label
            font.pixelSize: 22
            font.bold: true
            font.family: keycap.longPressTriggered ? "JetBrainsMono Nerd Font" : "Noto Sans"
            color: keycap.longPressTriggered && keycap.theme ? keycap.theme.cyan : (keycap.theme ? keycap.theme.fg : "#c0caf5")
        }
    }

    Timer {
        id: longPressTimer
        interval: 320
        repeat: false
        onTriggered: {
            if (ma.pressed && keycap.subLabel.length > 0) {
                keycap.longPressTriggered = true
            }
        }
    }

    Timer {
        id: repeatDelay
        interval: 340
        repeat: false
        onTriggered: repeatTick.start()
    }

    Timer {
        id: repeatTick
        interval: 60
        repeat: true
        onTriggered: keycap.keyTapped()
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        onPressed: {
            keycap.longPressTriggered = false
            if (keycap.repeatable) {
                keycap.keyTapped()
                repeatDelay.start()
            } else if (keycap.subLabel.length > 0) {
                longPressTimer.start()
            }
        }
        onReleased: mouse => {
            longPressTimer.stop()
            repeatDelay.stop()
            repeatTick.stop()
            if (keycap.repeatable) return
            // Slide-off cancel: only fire if thumb released within generous margin of keycap
            const inside = mouse.x >= -10 && mouse.x <= width + 10 && mouse.y >= -10 && mouse.y <= height + 10
            if (!inside) {
                keycap.longPressTriggered = false
                return
            }
            if (keycap.longPressTriggered && keycap.subLabel.length > 0) {
                keycap.longPressTriggered = false
                keycap.alternateTapped(keycap.subLabel)
            } else {
                keycap.keyTapped()
            }
        }
        onCanceled: {
            longPressTimer.stop()
            repeatDelay.stop()
            repeatTick.stop()
            keycap.longPressTriggered = false
        }
    }
}
