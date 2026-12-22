pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

// Entry point for Omarchy Shell Plugin (`gbenselum.sfomarchy`).
// Renders a compact `󰔴` (down-facing triangle) Touch workspace layout indicator + `󰒓` config trigger:
// - Tap `󰔴` to toggle the current workspace into/out of `touch` layout
// - Tap `󰒓` (or right-click) to open the Touch UI Quick Controls & Config drawer
Item {
    id: root

    implicitWidth: pillRow.implicitWidth + 16
    implicitHeight: 26

    readonly property bool hasWayland: (Quickshell.env("WAYLAND_DISPLAY") || "").length > 0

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
            const c = controller.touchModeActive ? controller.theme.accent : controller.theme.surfaceHi
            return Qt.rgba(c.r, c.g, c.b, (toggleMa.pressed || cfgMa.pressed) ? 0.44 : (controller.touchModeActive ? 0.26 : 0.35))
        }
        border.width: 1
        border.color: controller.touchModeActive ? controller.theme.accent : Qt.rgba(controller.theme.subtle.r, controller.theme.subtle.g, controller.theme.subtle.b, 0.35)

        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 6

            // Down-facing triangle icon (󰔴) — toggles `touch` workspace layout on current workspace
            Item {
                width: triRow.implicitWidth + 4
                height: 22
                anchors.verticalCenter: parent.verticalCenter

                Row {
                    id: triRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: "󰔴"
                        font.pixelSize: 15
                        font.family: "JetBrainsMono Nerd Font"
                        color: controller.touchModeActive ? controller.theme.cyan : controller.theme.subtle
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: controller.touchModeActive ? "TOUCH" : "WS " + controller.context.activeWorkspaceId
                        font.pixelSize: 10
                        font.bold: controller.touchModeActive
                        font.family: "JetBrainsMono Nerd Font"
                        color: controller.touchModeActive ? controller.theme.fg : controller.theme.subtle
                    }
                }

                MouseArea {
                    id: toggleMa
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            controller.toggleConfigPanel()
                        } else {
                            controller.toggleCurrentWorkspaceTouch()
                        }
                    }
                }
            }

            Rectangle {
                width: 1
                height: 12
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.rgba(controller.theme.subtle.r, controller.theme.subtle.g, controller.theme.subtle.b, 0.35)
            }

            // Settings gear trigger
            Item {
                width: 18
                height: 22
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: "󰒓"
                    font.pixelSize: 13
                    font.family: "JetBrainsMono Nerd Font"
                    color: controller.configPanelOpen ? controller.theme.cyan : controller.theme.fg
                }

                MouseArea {
                    id: cfgMa
                    anchors.fill: parent
                    onClicked: controller.toggleConfigPanel()
                }
            }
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
        active: root.hasWayland && root.isTargetScreen && controller.touchModeActive && controller.splitKeyboardOpen
        source: "overlays/SplitKeyboardLayer.qml"
        onLoaded: {
            if (item) {
                item.controller = controller
                if (root.targetScreen) item.screen = root.targetScreen
            }
        }
    }

    Loader {
        active: root.hasWayland && root.isTargetScreen && controller.touchModeActive && controller.exposeOpen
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
