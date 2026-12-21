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

    // Resolve the target touch monitor (default eDP-1); fall back to first monitor if absent
    readonly property var targetScreen: {
        const screens = Quickshell.screens
        for (let i = 0; i < screens.length; i++) {
            if (screens[i].name === controller.config.monitorName) return screens[i]
        }
        return root.QsWindow.window ? root.QsWindow.window.screen : (screens.length > 0 ? screens[0] : null)
    }

    readonly property bool isTargetScreen: {
        if (!root.QsWindow.window || !root.QsWindow.window.screen) return true
        if (root.targetScreen) return root.QsWindow.window.screen.name === root.targetScreen.name
        return true
    }

    TouchController {
        id: controller
        isPrimaryInstance: root.isTargetScreen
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
                textFormat: Text.PlainText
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
        active: root.hasWayland && root.isTargetScreen && controller.touchModeActive
        source: "overlays/TouchRadialsLayer.qml"
        onLoaded: {
            if (item) {
                item.controller = controller
                if (root.targetScreen) item.screen = root.targetScreen
            }
        }
    }

    Loader {
        active: root.hasWayland && root.isTargetScreen && controller.splitKeyboardOpen
        source: "overlays/SplitKeyboardLayer.qml"
        onLoaded: {
            if (item) {
                item.controller = controller
                if (root.targetScreen) item.screen = root.targetScreen
            }
        }
    }

    Loader {
        active: root.hasWayland && root.isTargetScreen && controller.exposeOpen
        source: "overlays/ExposeOverlay.qml"
        onLoaded: {
            if (item) {
                item.controller = controller
                if (root.targetScreen) item.screen = root.targetScreen
            }
        }
    }

    // Config drawer can be opened from any monitor's bar pill (syncs via sfomarchy.json)
    Loader {
        active: root.hasWayland && controller.configPanelOpen
        source: "overlays/ConfigPanel.qml"
        onLoaded: {
            if (item) {
                item.controller = controller
                const scr = (root.QsWindow.window && root.QsWindow.window.screen) ? root.QsWindow.window.screen : root.targetScreen
                if (scr) item.screen = scr
            }
        }
    }
}
