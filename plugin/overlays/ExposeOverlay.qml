pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

// Double-tap Window Exposé overlay showing all active Hyprland windows.
// - Adaptive 2-column (Portrait) / 3-column (Landscape) grid
// - Tap once to select & move to another workspace (WS 1-4), tap again to focus fullscreen
// - Per-thumbnail Close (x) button to close windows cleanly
PanelWindow {
    id: exposeWin

    property var controller: null
    readonly property var theme: controller ? controller.theme : null
    readonly property var cfg: controller ? controller.config : null
    readonly property bool isLandscape: controller && controller.orientation === "landscape"
    readonly property bool reduceMotion: cfg ? cfg.reduceMotion : false

    property string selectedAddress: ""

    visible: controller ? controller.exposeOpen : false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "sfomarchy-expose"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onVisibleChanged: {
        if (visible && controller && controller.context) {
            selectedAddress = controller.context.activeAddress
        }
    }

    Rectangle {
        anchors.fill: parent
        color: exposeWin.theme ? Qt.rgba(exposeWin.theme.bgDeep.r, exposeWin.theme.bgDeep.g, exposeWin.theme.bgDeep.b, 0.92) : "#eb13141c"

        Column {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            anchors.bottomMargin: 20
            anchors.topMargin: 42
            spacing: 14

            // Header
            Row {
                width: parent.width
                height: 40
                Column {
                    width: parent.width - 90
                    Text {
                        text: "Window Exposé"
                        font.pixelSize: 18
                        font.bold: true
                        color: exposeWin.theme ? exposeWin.theme.accent : "#7aa2f7"
                    }
                    Text {
                        text: "Tap to select/focus · Tap WS pill to move · Tap x to close"
                        font.pixelSize: 12
                        color: exposeWin.theme ? exposeWin.theme.subtle : "#9aa5ce"
                    }
                }
                Rectangle {
                    width: 84
                    height: 36
                    radius: 10
                    color: exposeWin.theme ? exposeWin.theme.surfaceHi : "#313650"
                    Text {
                        anchors.centerIn: parent
                        text: "Close x"
                        font.pixelSize: 12
                        font.bold: true
                        color: exposeWin.theme ? exposeWin.theme.fg : "#c0caf5"
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (exposeWin.controller) exposeWin.controller.toggleExpose(false)
                    }
                }
            }

            // Workspace Move Strip
            Row {
                spacing: 8
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Move selected to:"
                    font.pixelSize: 12
                    color: exposeWin.theme ? exposeWin.theme.subtle : "#9aa5ce"
                }
                Repeater {
                    model: [1, 2, 3, 4]
                    delegate: Rectangle {
                        required property int modelData
                        width: 64
                        height: 32
                        radius: 10
                        color: wsMa.pressed && exposeWin.theme
                            ? Qt.rgba(exposeWin.theme.accent.r, exposeWin.theme.accent.g, exposeWin.theme.accent.b, 0.45)
                            : (exposeWin.theme ? Qt.rgba(exposeWin.theme.accent.r, exposeWin.theme.accent.g, exposeWin.theme.accent.b, 0.18) : "#24283b")
                        border.width: 1
                        border.color: exposeWin.theme ? exposeWin.theme.accent : "#7aa2f7"

                        Text {
                            anchors.centerIn: parent
                            text: "WS " + modelData
                            font.pixelSize: 12
                            font.bold: true
                            font.family: "JetBrainsMono Nerd Font"
                            color: exposeWin.theme ? exposeWin.theme.fg : "#c0caf5"
                        }
                        MouseArea {
                            id: wsMa
                            anchors.fill: parent
                            onClicked: {
                                if (exposeWin.controller && exposeWin.selectedAddress) {
                                    exposeWin.controller.moveWindowToWorkspace(exposeWin.selectedAddress, modelData)
                                }
                            }
                        }
                    }
                }
            }

            // Active Windows Grid (2 cols Portrait, 3 cols Landscape)
            GridView {
                id: winGrid
                width: parent.width
                height: parent.height - 104
                clip: true
                readonly property int cols: exposeWin.isLandscape ? 3 : 2
                cellWidth: Math.floor(width / cols)
                cellHeight: 168
                model: (exposeWin.controller && exposeWin.controller.context) ? exposeWin.controller.context.openWindows : []

                move: Transition {
                    enabled: !exposeWin.reduceMotion
                    NumberAnimation { properties: "x,y"; duration: 160; easing.type: Easing.OutCubic }
                }

                delegate: Item {
                    required property var modelData
                    width: winGrid.cellWidth
                    height: winGrid.cellHeight

                    readonly property bool isSelected: modelData.address === exposeWin.selectedAddress

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 6
                        radius: exposeWin.theme ? exposeWin.theme.rounding : 14
                        scale: isSelected ? 1.02 : 1.0
                        color: isSelected && exposeWin.theme
                            ? Qt.rgba(exposeWin.theme.surfaceHi.r, exposeWin.theme.surfaceHi.g, exposeWin.theme.surfaceHi.b, 0.96)
                            : (exposeWin.theme ? Qt.rgba(exposeWin.theme.surface.r, exposeWin.theme.surface.g, exposeWin.theme.surface.b, 0.92) : "#24283b")
                        border.width: isSelected ? 2 : 1
                        border.color: isSelected && exposeWin.theme
                            ? exposeWin.theme.cyan
                            : (exposeWin.theme ? Qt.rgba(exposeWin.theme.accent.r, exposeWin.theme.accent.g, exposeWin.theme.accent.b, 0.45) : "#7aa2f7")

                        Behavior on scale {
                            enabled: !exposeWin.reduceMotion
                            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (isSelected) {
                                    exposeWin.controller.focusWindow(modelData.address)
                                    exposeWin.controller.toggleExpose(false)
                                } else {
                                    exposeWin.selectedAddress = modelData.address
                                }
                            }
                        }

                        // Workspace Badge
                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.margins: 10
                            width: 48
                            height: 22
                            radius: 6
                            color: exposeWin.theme ? exposeWin.theme.bgDeep : "#13141c"
                            Text {
                                anchors.centerIn: parent
                                text: "WS " + modelData.workspace
                                font.pixelSize: 10
                                font.bold: true
                                font.family: "JetBrainsMono Nerd Font"
                                color: exposeWin.theme ? exposeWin.theme.subtle : "#9aa5ce"
                            }
                        }

                        // Per-Thumbnail Close Button (x)
                        Rectangle {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 8
                            width: 34
                            height: 34
                            radius: 17
                            color: closeMa.pressed && exposeWin.theme
                                ? Qt.rgba(exposeWin.theme.red.r, exposeWin.theme.red.g, exposeWin.theme.red.b, 0.65)
                                : (exposeWin.theme ? Qt.rgba(exposeWin.theme.red.r, exposeWin.theme.red.g, exposeWin.theme.red.b, 0.24) : "#44f7768e")
                            border.width: 1
                            border.color: exposeWin.theme ? exposeWin.theme.red : "#f7768e"

                            Text {
                                anchors.centerIn: parent
                                text: "x"
                                font.pixelSize: 14
                                font.bold: true
                                color: exposeWin.theme ? exposeWin.theme.fg : "#c0caf5"
                            }
                            MouseArea {
                                id: closeMa
                                anchors.fill: parent
                                onClicked: {
                                    if (exposeWin.controller) exposeWin.controller.closeWindow(modelData.address)
                                }
                            }
                        }

                        // App Icon + Name on Bottom
                        Column {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: 8
                            spacing: 6
                            width: parent.width - 20

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                textFormat: Text.PlainText
                                text: modelData.icon || "󰣆"
                                font.pixelSize: 28
                                font.family: "JetBrainsMono Nerd Font"
                                color: isSelected && exposeWin.theme ? exposeWin.theme.accent : (exposeWin.theme ? exposeWin.theme.fg : "#c0caf5")
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: modelData.shortName || "App"
                                font.pixelSize: 13
                                font.bold: true
                                color: exposeWin.theme ? exposeWin.theme.fg : "#c0caf5"
                            }
                        }
                    }
                }
            }
        }
    }
}
