import QtQuick

// Individual radial slice showing BOTH app icon AND app name underneath,
// optional prime "NEXT" badge, and low-cost GPU scale + Hyprland accent hover/press pulse.
Item {
    id: slice

    property var theme: null
    property bool reduceMotion: false
    property string iconText: "󰣆"
    property string labelText: "App"
    property bool isNextApp: false
    property int staggerIndex: 0
    property bool opened: false

    signal activated()

    width: isNextApp ? 74 : 64
    height: isNextApp ? 74 : 64
    scale: opened ? (mouseArea.pressed ? 1.16 : (mouseArea.containsMouse ? 1.12 : 1.0)) : 0.68
    opacity: opened ? 1.0 : 0.0

    Behavior on scale {
        enabled: !slice.reduceMotion
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }
    Behavior on opacity {
        enabled: !slice.reduceMotion
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        radius: slice.theme ? slice.theme.rounding : 14
        color: {
            if (!slice.theme) return "#24283b"
            if (mouseArea.pressed) return Qt.rgba(slice.theme.accent.r, slice.theme.accent.g, slice.theme.accent.b, 0.45)
            if (slice.isNextApp || mouseArea.containsMouse) return Qt.rgba(slice.theme.accent.r, slice.theme.accent.g, slice.theme.accent.b, 0.24)
            return Qt.rgba(slice.theme.surface.r, slice.theme.surface.g, slice.theme.surface.b, 0.92)
        }
        border.width: (slice.isNextApp || mouseArea.containsMouse || mouseArea.pressed) ? 2 : 1
        border.color: {
            if (!slice.theme) return "#7aa2f7"
            if (mouseArea.pressed || mouseArea.containsMouse) return slice.theme.cyan
            return slice.isNextApp ? slice.theme.accent : Qt.rgba(slice.theme.accent.r, slice.theme.accent.g, slice.theme.accent.b, 0.45)
        }

        Behavior on color {
            enabled: !slice.reduceMotion
            ColorAnimation { duration: 110 }
        }
        Behavior on border.color {
            enabled: !slice.reduceMotion
            ColorAnimation { duration: 110 }
        }

        Column {
            anchors.centerIn: parent
            spacing: 2
            width: parent.width - 8

            Text {
                visible: slice.isNextApp
                anchors.horizontalCenter: parent.horizontalCenter
                text: "NEXT"
                font.pixelSize: 9
                font.bold: true
                font.family: "JetBrainsMono Nerd Font"
                color: slice.theme ? slice.theme.cyan : "#7dcfff"
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.PlainText
                text: slice.iconText
                font.pixelSize: slice.isNextApp ? 20 : 19
                font.family: "JetBrainsMono Nerd Font"
                color: slice.theme ? slice.theme.fg : "#c0caf5"
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: slice.labelText
                font.pixelSize: 10
                font.bold: slice.isNextApp
                color: (slice.isNextApp && slice.theme) ? slice.theme.fg : (slice.theme ? slice.theme.subtle : "#9aa5ce")
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked: slice.activated()
    }
}
