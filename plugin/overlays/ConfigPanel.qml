pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

// Top-bar triggered TOUCH · CFG Configuration & Quick Controls Drawer.
// Houses Brightness/Volume controls, Mode/Reading/Double-Tap settings,
// Center Launcher configurator, and Reactive Keyboard rules viewer.
PanelWindow {
    id: cfgWin

    property var controller: null
    readonly property var theme: controller ? controller.theme : null
    readonly property var cfg: controller ? controller.config : null
    readonly property bool reduceMotion: cfg ? cfg.reduceMotion : false

    property int activeTab: 0   // 0=Controls, 1=Launcher, 2=Reactive

    // Curated catalog of Omarchy apps for the Center Launcher Dashboard
    readonly property var appCatalog: [
        { icon: "󰆍", label: "Terminal", cmd: "omarchy-launch-terminal", classMatch: "foot|ghostty|alacritty|kitty" },
        { icon: "󰖟", label: "Browser", cmd: "omarchy-launch-browser", classMatch: "chromium|chrome|firefox|brave|zen" },
        { icon: "󰚩", label: "Agent", cmd: "omarchy-agent", classMatch: "org\\.omarchy\\.(agent|agy|claude|codex|opencode|pi)" },
        { icon: "󱓞", label: "Antigravity", cmd: "antigravity", classMatch: "antigravity" },
        { icon: "󰉋", label: "Files", cmd: "folio", classMatch: "folio|nautilus|thunar" },
        { icon: "󰷈", label: "Write", cmd: "omawrite", classMatch: "omawrite|obsidian" },
        { icon: "󰃬", label: "Calc", cmd: "omacalc", classMatch: "omacalc" },
        { icon: "󱗆", label: "Ladybird", cmd: "/opt/ladybird/bin/ladybird", classMatch: "ladybird" },
        { icon: "󰎇", label: "Music", cmd: "spotify", classMatch: "spotify|mpv" },
        { icon: "󰭹", label: "Chat", cmd: "slack", classMatch: "slack|discord|signal|element" },
        { icon: "󰅴", label: "Code", cmd: "omarchy-launch-terminal -e nvim", classMatch: "code|zed|nvim|neovim" },
        { icon: "󰍜", label: "Omarchy", cmd: "omarchy-menu", classMatch: "" }
    ]

    function isAppInDashboard(label) {
        if (!cfg || !cfg.dashboardApps) return false
        for (let i = 0; i < cfg.dashboardApps.length; i++) {
            if (cfg.dashboardApps[i].label === label) return true
        }
        return false
    }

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
        width: Math.min(parent.width - 24, 540)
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

            // Quick Brightness & Volume Controls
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
                        model: ["Controls", "Launcher", "Reactive"]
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

            // TAB 0: Quick Mode, Ergonomics & Double-Tap Controls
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

                    // Toggle Switches (widescreen-only)
                    Repeater {
                        model: [
                            { key: "readingMode", label: "Reading Mode (collapse handles to 6px slivers)" },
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

                    // Double-Tap Handle Action Selector (native QML gesture)
                    Rectangle {
                        width: parent.width
                        height: 44
                        radius: 10
                        color: cfgWin.theme ? cfgWin.theme.surface : "#24283b"
                        readonly property string curAction: (cfgWin.cfg && cfgWin.cfg.data && cfgWin.cfg.data.gestures)
                            ? (cfgWin.cfg.data.gestures.doubleTapHandle || "expose") : "expose"
                        Row {
                            anchors.fill: parent
                            anchors.margins: 10
                            Text {
                                width: parent.width * 0.55
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Double-Tap Any Thumb Handle"
                                font.pixelSize: 12
                                color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5"
                            }
                            Rectangle {
                                width: parent.width * 0.45
                                height: 26
                                radius: 7
                                anchors.verticalCenter: parent.verticalCenter
                                color: cfgWin.theme ? Qt.rgba(cfgWin.theme.accent.r, cfgWin.theme.accent.g, cfgWin.theme.accent.b, 0.22) : "#313650"
                                Text {
                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    text: parent.parent.parent.curAction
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
                                const cur = parent.curAction
                                let idx = 0
                                for (let i = 0; i < list.length; i++) {
                                    if (list[i].id === cur) { idx = (i + 1) % list.length; break }
                                }
                                cfgWin.cfg.setGesture("doubleTapHandle", list[idx].id)
                            }
                        }
                    }
                }
            }

            // TAB 1: Center Launcher Dashboard Configurator (Toggle & Reorder Tiles Live!)
            Flickable {
                visible: cfgWin.activeTab === 1
                width: parent.width
                height: parent.height - 156
                contentHeight: launchCol.height
                clip: true

                Column {
                    id: launchCol
                    width: parent.width
                    spacing: 8

                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: "Active Center Launcher Tiles (" + (cfgWin.cfg ? cfgWin.cfg.dashboardApps.length : 0) + ") — reorder with ↑/↓ or tap apps below to add/remove:"
                        font.pixelSize: 11
                        color: cfgWin.theme ? cfgWin.theme.cyan : "#7dcfff"
                    }

                    // Active tiles with Up / Down / Remove controls
                    Repeater {
                        model: cfgWin.cfg ? cfgWin.cfg.dashboardApps : []
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            width: parent.width
                            height: 40
                            radius: 10
                            color: cfgWin.theme ? cfgWin.theme.surfaceHi : "#313650"
                            border.width: 1
                            border.color: cfgWin.theme ? Qt.rgba(cfgWin.theme.accent.r, cfgWin.theme.accent.g, cfgWin.theme.accent.b, 0.45) : "#7aa2f7"

                            Row {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 8
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    textFormat: Text.PlainText
                                    text: modelData.icon || "󰣆"
                                    font.pixelSize: 16
                                    font.family: "JetBrainsMono Nerd Font"
                                    color: cfgWin.theme ? cfgWin.theme.accent : "#7aa2f7"
                                }
                                Text {
                                    width: parent.width - 132
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                    text: modelData.label
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5"
                                }
                                Rectangle {
                                    width: 28; height: 24; radius: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: cfgWin.theme ? cfgWin.theme.surface : "#24283b"
                                    Text { anchors.centerIn: parent; text: "↑"; font.bold: true; color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5" }
                                    MouseArea { anchors.fill: parent; onClicked: if (cfgWin.cfg) cfgWin.cfg.moveDashboardApp(index, -1) }
                                }
                                Rectangle {
                                    width: 28; height: 24; radius: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: cfgWin.theme ? cfgWin.theme.surface : "#24283b"
                                    Text { anchors.centerIn: parent; text: "↓"; font.bold: true; color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5" }
                                    MouseArea { anchors.fill: parent; onClicked: if (cfgWin.cfg) cfgWin.cfg.moveDashboardApp(index, 1) }
                                }
                                Rectangle {
                                    width: 28; height: 24; radius: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: cfgWin.theme ? Qt.rgba(cfgWin.theme.red.r, cfgWin.theme.red.g, cfgWin.theme.red.b, 0.30) : "#44f7768e"
                                    Text { anchors.centerIn: parent; text: "x"; font.bold: true; color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5" }
                                    MouseArea { anchors.fill: parent; onClicked: if (cfgWin.cfg) cfgWin.cfg.toggleDashboardApp(modelData) }
                                }
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        text: "Available Apps (tap to add/remove):"
                        font.pixelSize: 11
                        color: cfgWin.theme ? cfgWin.theme.subtle : "#9aa5ce"
                    }

                    Grid {
                        width: parent.width
                        columns: 3
                        spacing: 6
                        Repeater {
                            model: cfgWin.appCatalog
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool added: cfgWin.isAppInDashboard(modelData.label)
                                width: (parent.width - 12) / 3
                                height: 38
                                radius: 9
                                color: added && cfgWin.theme
                                    ? Qt.rgba(cfgWin.theme.accent.r, cfgWin.theme.accent.g, cfgWin.theme.accent.b, 0.28)
                                    : (cfgWin.theme ? cfgWin.theme.surface : "#24283b")
                                border.width: 1
                                border.color: added && cfgWin.theme ? cfgWin.theme.accent : "#313650"

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Text {
                                        textFormat: Text.PlainText
                                        text: modelData.icon
                                        font.pixelSize: 14
                                        font.family: "JetBrainsMono Nerd Font"
                                        color: added && cfgWin.theme ? cfgWin.theme.cyan : (cfgWin.theme ? cfgWin.theme.fg : "#c0caf5")
                                    }
                                    Text {
                                        textFormat: Text.PlainText
                                        text: modelData.label
                                        font.pixelSize: 11
                                        font.bold: added
                                        color: cfgWin.theme ? cfgWin.theme.fg : "#c0caf5"
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: if (cfgWin.cfg) cfgWin.cfg.toggleDashboardApp(modelData)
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
