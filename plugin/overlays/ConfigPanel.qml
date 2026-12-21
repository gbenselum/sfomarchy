pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

// Top-bar triggered TOUCH · CFG Configuration & Quick Controls Drawer.
// Houses Brightness/Volume controls, Mode/Reading/Rotation toggles,
// Radials & Reactive Keys viewers, and customizable Gesture action pickers.
PanelWindow {
    id: cfgWin

    property var controller: null
    readonly property var theme: controller ? controller.theme : null
    readonly property var cfg: controller ? controller.config : null
    readonly property bool reduceMotion: cfg ? cfg.reduceMotion : false

    property int activeTab: 0   // 0=Controls, 1=Gestures, 2=Reactive

    visible: controller ? controller.configPanelOpen : false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "sfomarchy-config"

    anchors {
        top: true
        right: true
        bottom: true
        left: true
    }

    function runCmd(args) {
        Quickshell.execDetached(args)
    }

    Rectangle {
        anchors.fill: parent
        color: "#66000000"
        MouseArea {
            anchors.fill: parent
            onClicked: if (cfgWin.controller) cfgWin.controller.toggleConfigPanel(false)
        }
    }

    Rectangle {
        id: drawer
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 38
        width: Math.min(parent.width - 24, 520)
        height: Math.min(parent.height - 54, 680)
        radius: cfgWin.theme ? cfgWin.theme.rounding : 16
        color: cfgWin.theme ? Qt.rgba(cfgWin.theme.bgDeep.r, cfgWin.theme.bgDeep.g, cfgWin.theme.bgDeep.b, 0.96) : "#13141c"
        border.width: 1
        border.color: cfgWin.theme ? cfgWin.theme.accent : "#7aa2f7"

        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Title Row
            Row {
                width: parent.width
                height: 32
                Text {
                    width: parent.width - 76
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Touch UI · Quick Controls & Config"
                    font.pixelSize: 15
                    font.bold: true
                    color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5"
                }
                Rectangle {
                    width: 72
                    height: 30
                    radius: 8
                    color: cfgWin.theme ? cfgWin.theme.surfaceHi : "#313650"
                    Text {
                        anchors.centerIn: parent
                        text: "Done x"
                        font.pixelSize: 12
                        font.bold: true
                        color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5"
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (cfgWin.controller) cfgWin.controller.toggleConfigPanel(false)
                    }
                }
            }

            // Quick Brightness & Volume Controls (replaces detached Type Cover F-keys)
            Row {
                width: parent.width
                spacing: 8

                Rectangle {
                    width: (parent.width - 8) / 2
                    height: 44
                    radius: 10
                    color: cfgWin.theme ? cfgWin.theme.surface : "#24283b"
                    Row {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 6
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Bright"
                            font.pixelSize: 11
                            color: cfgWin.theme ? cfgWin.theme.subtle : "#9aa5ce"
                        }
                        Rectangle {
                            width: 36; height: 30; radius: 7
                            color: cfgWin.theme ? cfgWin.theme.surfaceHi : "#313650"
                            Text { anchors.centerIn: parent; text: "-"; font.bold: true; color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5" }
                            MouseArea { anchors.fill: parent; onClicked: cfgWin.runCmd(["omarchy", "brightness", "display", "10%-"]) }
                        }
                        Rectangle {
                            width: 36; height: 30; radius: 7
                            color: cfgWin.theme ? cfgWin.theme.surfaceHi : "#313650"
                            Text { anchors.centerIn: parent; text: "+"; font.bold: true; color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5" }
                            MouseArea { anchors.fill: parent; onClicked: cfgWin.runCmd(["omarchy", "brightness", "display", "+10%"]) }
                        }
                    }
                }

                Rectangle {
                    width: (parent.width - 8) / 2
                    height: 44
                    radius: 10
                    color: cfgWin.theme ? cfgWin.theme.surface : "#24283b"
                    Row {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 6
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Vol"
                            font.pixelSize: 11
                            color: cfgWin.theme ? cfgWin.theme.subtle : "#9aa5ce"
                        }
                        Rectangle {
                            width: 36; height: 30; radius: 7
                            color: cfgWin.theme ? cfgWin.theme.surfaceHi : "#313650"
                            Text { anchors.centerIn: parent; text: "-"; font.bold: true; color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5" }
                            MouseArea { anchors.fill: parent; onClicked: cfgWin.runCmd(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-"]) }
                        }
                        Rectangle {
                            width: 36; height: 30; radius: 7
                            color: cfgWin.theme ? cfgWin.theme.surfaceHi : "#313650"
                            Text { anchors.centerIn: parent; text: "+"; font.bold: true; color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5" }
                            MouseArea { anchors.fill: parent; onClicked: cfgWin.runCmd(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%+"]) }
                        }
                    }
                }
            }

            // Tab Strip with Gliding Hyprland Accent Underline
            Item {
                width: parent.width
                height: 36
                Row {
                    anchors.fill: parent
                    Repeater {
                        model: ["Controls", "Gestures", "Reactive"]
                        delegate: Item {
                            required property string modelData
                            required property int index
                            width: parent.width / 3
                            height: parent.height
                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                font.pixelSize: 13
                                font.bold: cfgWin.activeTab === index
                                color: (cfgWin.activeTab === index && cfgWin.theme) ? cfgWin.theme.accent : (cfgWin.theme ? cfgWin.theme.subtle : "#9aa5ce")
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: cfgWin.activeTab = index
                            }
                        }
                    }
                }
                Rectangle {
                    y: parent.height - 3
                    x: (parent.width / 3) * cfgWin.activeTab + 14
                    width: (parent.width / 3) - 28
                    height: 3
                    radius: 2
                    color: cfgWin.theme ? cfgWin.theme.accent : "#7aa2f7"
                    Behavior on x {
                        enabled: !cfgWin.reduceMotion
                        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                    }
                }
            }

            // TAB 0: Quick Mode & Ergonomics Controls
            Flickable {
                visible: cfgWin.activeTab === 0
                width: parent.width
                height: parent.height - 156
                contentHeight: ctrlCol.height
                clip: true

                Column {
                    id: ctrlCol
                    width: parent.width
                    spacing: 8

                    // Mode Selector: Auto / Force ON / Force OFF
                    Row {
                        width: parent.width
                        spacing: 6
                        Repeater {
                            model: [
                                { id: "auto", lbl: "Auto (Kbd)" },
                                { id: "force_on", lbl: "Force Touch" },
                                { id: "force_off", lbl: "Force Desktop" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: (parent.width - 12) / 3
                                height: 36
                                radius: 10
                                readonly property bool sel: cfgWin.cfg && cfgWin.cfg.mode === modelData.id
                                color: sel && cfgWin.theme
                                    ? Qt.rgba(cfgWin.theme.accent.r, cfgWin.theme.accent.g, cfgWin.theme.accent.b, 0.34)
                                    : (cfgWin.theme ? cfgWin.theme.surface : "#24283b")
                                border.width: sel ? 2 : 1
                                border.color: sel && cfgWin.theme ? cfgWin.theme.accent : "#313650"
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.lbl
                                    font.pixelSize: 12
                                    font.bold: sel
                                    color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: if (cfgWin.cfg) cfgWin.cfg.setField("mode", modelData.id)
                                }
                            }
                        }
                    }

                    // Toggle Switches
                    Repeater {
                        model: [
                            { key: "readingMode", label: "Reading Mode (collapse handles to 6px slivers)" },
                            { key: "rotationLocked", label: "Lock Screen Rotation" },
                            { key: "syncHandleSides", label: "Mirror Left & Right Handle Heights" },
                            { key: "lowPowerMode", label: "Low-Power Tablet Mode (disable blur/shadows)" },
                            { key: "fullscreenTiling", label: "Default to Fullscreen Tiling in Touch Mode" },
                            { key: "reduceMotion", label: "Reduce Motion (disable animations)" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            width: parent.width
                            height: 44
                            radius: 10
                            color: cfgWin.theme ? cfgWin.theme.surface : "#24283b"
                            readonly property bool val: cfgWin.cfg ? !!cfgWin.cfg[modelData.key] : false
                            Row {
                                anchors.fill: parent
                                anchors.margins: 10
                                Text {
                                    width: parent.width - 52
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    text: modelData.label
                                    font.pixelSize: 12
                                    color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5"
                                }
                                Rectangle {
                                    width: 46; height: 24; radius: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: val && cfgWin.theme ? cfgWin.theme.accent : "#313650"
                                    Text {
                                        anchors.centerIn: parent
                                        text: val ? "ON" : "OFF"
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: val ? "#13141c" : "#9aa5ce"
                                    }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: if (cfgWin.cfg) cfgWin.cfg.setField(modelData.key, !val)
                            }
                        }
                    }
                }
            }

            // TAB 1: Customizable Multi-Touch Gestures (tap row to cycle action)
            Flickable {
                visible: cfgWin.activeTab === 1
                width: parent.width
                height: parent.height - 156
                contentHeight: gestCol.height
                clip: true

                Column {
                    id: gestCol
                    width: parent.width
                    spacing: 8

                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: "Tap any gesture row to cycle its assigned action (saved automatically to ~/.config/omarchy/sfomarchy.json)."
                        font.pixelSize: 11
                        color: cfgWin.theme ? cfgWin.theme.subtle : "#9aa5ce"
                    }

                    Repeater {
                        model: [
                            { key: "swipe3Up", label: "3-Finger Swipe Up" },
                            { key: "swipe3Down", label: "3-Finger Swipe Down" },
                            { key: "swipe3Left", label: "3-Finger Swipe Left" },
                            { key: "swipe3Right", label: "3-Finger Swipe Right" },
                            { key: "pinch4In", label: "4-Finger Pinch In" },
                            { key: "swipe4Left", label: "4-Finger Swipe Left" },
                            { key: "swipe4Right", label: "4-Finger Swipe Right" },
                            { key: "edge2Left", label: "2-Finger Edge Left" },
                            { key: "edge2Right", label: "2-Finger Edge Right" },
                            { key: "doubleTapHandle", label: "Double-Tap Any Handle" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            width: parent.width
                            height: 44
                            radius: 10
                            color: cfgWin.theme ? cfgWin.theme.surface : "#24283b"
                            readonly property string curAction: (cfgWin.cfg && cfgWin.cfg.data && cfgWin.cfg.data.gestures)
                                ? (cfgWin.cfg.data.gestures[modelData.key] || "disabled") : "disabled"
                            Row {
                                anchors.fill: parent
                                anchors.margins: 10
                                Text {
                                    width: parent.width * 0.52
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.label
                                    font.pixelSize: 12
                                    color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5"
                                }
                                Rectangle {
                                    width: parent.width * 0.48
                                    height: 26
                                    radius: 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: cfgWin.theme ? Qt.rgba(cfgWin.theme.accent.r, cfgWin.theme.accent.g, cfgWin.theme.accent.b, 0.22) : "#313650"
                                    Text {
                                        anchors.centerIn: parent
                                        textFormat: Text.PlainText
                                        text: curAction
                                        font.pixelSize: 11
                                        font.bold: true
                                        font.family: "JetBrainsMono Nerd Font"
                                        color: cfgWin.theme ? cfgWin.theme.cyan : "#7dcfff"
                                    }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    if (!cfgWin.controller || !cfgWin.controller.gestures || !cfgWin.cfg) return
                                    const list = cfgWin.controller.gestures.availableActions
                                    let idx = 0
                                    for (let i = 0; i < list.length; i++) {
                                        if (list[i].id === curAction) { idx = (i + 1) % list.length; break }
                                    }
                                    cfgWin.cfg.setGesture(modelData.key, list[idx].id)
                                }
                            }
                        }
                    }
                }
            }

            // TAB 2: Reactive Keyboard Context Rules Overview
            Flickable {
                visible: cfgWin.activeTab === 2
                width: parent.width
                height: parent.height - 156
                contentHeight: reactCol.height
                clip: true

                Column {
                    id: reactCol
                    width: parent.width
                    spacing: 8

                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: "Active context: " + ((cfgWin.controller && cfgWin.controller.context) ? cfgWin.controller.context.activeContextKey : "terminal") + " (edit custom chips in ~/.config/omarchy/sfomarchy.json)"
                        font.pixelSize: 11
                        color: cfgWin.theme ? cfgWin.theme.cyan : "#7dcfff"
                    }

                    Repeater {
                        model: ["terminal", "browser", "notes", "code", "chat", "files"]
                        delegate: Rectangle {
                            required property string modelData
                            readonly property var p: (cfgWin.cfg && cfgWin.cfg.data && cfgWin.cfg.data.reactivePresets)
                                ? cfgWin.cfg.data.reactivePresets[modelData] : null
                            width: parent.width
                            height: 64
                            radius: 10
                            color: cfgWin.theme ? cfgWin.theme.surface : "#24283b"
                            Column {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 4
                                Text {
                                    textFormat: Text.PlainText
                                    text: p ? p.name : modelData
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: cfgWin.theme ? cfgWin.theme.accent : "#7aa2f7"
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                    text: p ? (p.left.join("  ") + "   |   " + p.right.join("  ")) : ""
                                    font.pixelSize: 11
                                    font.family: "JetBrainsMono Nerd Font"
                                    color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5"
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
