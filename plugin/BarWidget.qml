pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

// Entry point for Omarchy Shell Plugin (`gbenselum.sfomarchy`).
// Keeps the Omarchy top bar completely untouched — renders only a compact
// `TOUCH · CFG` status pill and lazily loads Wayland overlays only when active.
Item {
    id: root

    implicitWidth: pillRow.implicitWidth + 18
    implicitHeight: 26

    readonly property bool hasWayland: (Quickshell.env("WAYLAND_DISPLAY") || "").length > 0

    TouchController {
        id: controller
    }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: {
            const c = controller.touchModeActive ? controller.theme.accent : controller.theme.green
            return Qt.rgba(c.r, c.g, c.b, pillMa.pressed ? 0.42 : (controller.touchModeActive ? 0.24 : 0.14))
        }
        border.width: 1
        border.color: controller.touchModeActive ? controller.theme.accent : controller.theme.green

        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 5

            Rectangle {
                width: 7
                height: 7
                radius: 4
                anchors.verticalCenter: parent.verticalCenter
                color: controller.touchModeActive ? controller.theme.cyan : controller.theme.green
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: controller.touchModeActive ? "TOUCH · CFG" : "KBD · CFG"
                font.pixelSize: 11
                font.bold: true
                font.family: "JetBrainsMono Nerd Font"
                color: controller.theme.fg
            }
        }

        MouseArea {
            id: pillMa
            anchors.fill: parent
            onClicked: controller.toggleConfigPanel()
        }
    }

    // Lazy-loaded Wayland Overlays (0% GPU/CPU when inactive; safe in offscreen mode)
    Loader {
        active: root.hasWayland && controller.touchModeActive
        source: "overlays/TouchRadialsLayer.qml"
        onLoaded: if (item) item.controller = controller
    }

    Loader {
        active: root.hasWayland && controller.splitKeyboardOpen
        source: "overlays/SplitKeyboardLayer.qml"
        onLoaded: if (item) item.controller = controller
    }

    Loader {
        active: root.hasWayland && controller.exposeOpen
        source: "overlays/ExposeOverlay.qml"
        onLoaded: if (item) item.controller = controller
    }

    Loader {
        active: root.hasWayland && controller.configPanelOpen
        source: "overlays/ConfigPanel.qml"
        onLoaded: if (item) item.controller = controller
    }
}
