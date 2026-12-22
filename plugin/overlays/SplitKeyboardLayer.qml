pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../components"

// Widescreen-only Non-Focusing Split Thumb Keyboard with:
// - Standard thumb muscle-memory layout (Backspace on Row 3 right edge, Enter on Row 4 bottom-right)
// - Long-press alternate characters (1-0, @#$%&-_"':;?!<>) right on ABC keys
// - Double-tap Shift = Caps Lock
// - Auto-return to ABC after Space in 123/SYM
// - Configurable Center App Launcher Dashboard between the two halves
PanelWindow {
    id: kbdWin

    property var controller: null
    readonly property var theme: controller ? controller.theme : null
    readonly property var cfg: controller ? controller.config : null
    readonly property var inj: controller ? controller.injector : null
    readonly property bool reduceMotion: cfg ? cfg.reduceMotion : false

    property string layer: "abc"  // "abc" | "num" | "sym" | "nav"
    property real lastShiftTapMs: 0

    visible: controller ? controller.splitKeyboardOpen : false
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: kbdWin.implicitHeight
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "sfomarchy-keyboard"

    anchors {
        bottom: true
        left: true
        right: true
    }
    implicitHeight: 316

    // Interactive regions for both keyboard halves + center app launcher dashboard
    mask: Region {
        regions: [
            Region { item: leftHalf },
            Region { item: centerDash },
            Region { item: rightHalf }
        ]
    }

    readonly property var dashboardApps: {
        if (cfg && cfg.dashboardApps && cfg.dashboardApps.length > 0) {
            return cfg.dashboardApps
        }
        return [
            { icon: "󰆍", label: "Terminal", cmd: "omarchy-launch-terminal", classMatch: "foot|ghostty|alacritty|kitty" },
            { icon: "󰖟", label: "Browser", cmd: "omarchy-launch-browser", classMatch: "chromium|chrome|firefox|brave|zen" },
            { icon: "󰚩", label: "Agent", cmd: "omarchy-agent", classMatch: "org\\.omarchy\\.(agent|agy|claude|codex|opencode|pi)" },
            { icon: "󱓞", label: "Antigravity", cmd: "antigravity", classMatch: "antigravity" },
            { icon: "󰉋", label: "Files", cmd: "folio", classMatch: "folio|nautilus|thunar" },
            { icon: "󰷈", label: "Write", cmd: "omawrite", classMatch: "omawrite|obsidian" },
            { icon: "󰃬", label: "Calc", cmd: "omacalc", classMatch: "omacalc" },
            { icon: "󱗆", label: "Ladybird", cmd: "/opt/ladybird/bin/ladybird", classMatch: "ladybird" }
        ]
    }

    function findRunningWindowAddress(classMatch) {
        if (!classMatch || !controller || !controller.context || !controller.context.openWindows) return ""
        try {
            const re = new RegExp(classMatch, "i")
            const wins = controller.context.openWindows
            for (let i = 0; i < wins.length; i++) {
                const hay = (wins[i].appClass || "") + " " + (wins[i].title || "")
                if (re.test(hay)) return wins[i].address || ""
            }
        } catch (e) {}
        return ""
    }

    function activateDashboardApp(app) {
        if (!controller || !app) return
        const addr = findRunningWindowAddress(app.classMatch)
        if (addr && addr.length > 0) {
            controller.focusWindow(addr)
        } else if (app.cmd) {
            controller.launchCommand(app.cmd, app.classMatch || "")
        }
    }

    readonly property var activePreset: {
        const key = (controller && controller.context) ? controller.context.activeContextKey : "terminal"
        const presets = (cfg && cfg.data && cfg.data.reactivePresets) ? cfg.data.reactivePresets : null
        if (presets && presets[key]) return presets[key]
        return { name: "Terminal / Agents", left: ["Tab", "|", "~/", "./"], right: ["$", ">", "Down", "Up"] }
    }

    // Long-press alternates for ABC keys (numbers 1-0 on top row + common punctuation!)
    readonly property var abcAlternates: ({
        "q": "1", "w": "2", "e": "3", "r": "4", "t": "5",
        "y": "6", "u": "7", "i": "8", "o": "9", "p": "0",
        "a": "@", "s": "#", "d": "$", "f": "%", "g": "&",
        "h": ":", "j": ";", "k": "\"", "l": "'", "/": "!",
        "z": "(", "x": ")", "c": "_", "v": "-",
        "b": "+", "n": "=", "m": "?", ",": "<", ".": ">"
    })

    // Ergonomic widescreen split layouts (Backspace on Row 3 right edge, Enter on Row 4 bottom-right!)
    readonly property var layouts: ({
        abc: {
            left: [["q","w","e","r","t"], ["a","s","d","f","g"], ["󰘶","z","x","c","v"], ["123","SYM","NAV","Space"]],
            right: [["y","u","i","o","p"], ["h","j","k","l","/"], ["b","n","m",",","󰭜"], ["Space",".","󰌑"]]
        },
        num: {
            left: [["+","-","*","/","="], ["(",")","%","$","#"], [":",";",",",".","_"], ["ABC","SYM","NAV","Space"]],
            right: [["7","8","9","󰭜"], ["4","5","6","󰌑"], ["1","2","3","."], ["0",",","Space"]]
        },
        sym: {
            left: [["!","@","#","$","%"], ["(","[","{","<","~"], ["'","\"","`",":",";"], ["ABC","123","NAV","Space"]],
            right: [["^","&","*","-","󰭜"], [")","]","}",">","\\"], ["?","+","=","|","/"], ["Space","_","󰌑"]]
        },
        nav: {
            left: [["Esc","Tab","&&"], ["Ctrl","Alt","Sup"], ["Home","End","PgU","PgD"], ["ABC","123","SYM","Space"]],
            right: [["󰁍","󰁝","󰁔"], ["Copy","Paste","Undo"], ["R-Clk","󰁅","󰭜"], ["Space","󰌑"]]
        }
    })

    function keyWeight(key) {
        if (key === "Space") return 2.0
        if (key === "󰌑" && layer !== "num") return 1.4
        return 1.0
    }

    function onKeyAction(key) {
        if (!inj) return
        if (key === "123") { layer = "num"; return }
        if (key === "SYM") { layer = "sym"; return }
        if (key === "ABC") { layer = "abc"; return }
        if (key === "NAV") { layer = "nav"; return }
        if (key === "SHF" || key === "󰘶") {
            const now = Date.now()
            if (inj.capsLockActive) {
                inj.capsLockActive = false
                inj.shiftActive = false
            } else if (inj.shiftActive && (now - lastShiftTapMs) < 380) {
                inj.capsLockActive = true
                inj.shiftActive = false
            } else {
                inj.shiftActive = !inj.shiftActive
            }
            lastShiftTapMs = now
            return
        }
        if (key === "Ctrl") { inj.ctrlActive = !inj.ctrlActive; return }
        if (key === "Alt") { inj.altActive = !inj.altActive; return }
        if (key === "Sup") { inj.superActive = !inj.superActive; return }
        if (key === "Copy") { inj.sendCombo("Ctrl+c"); return }
        if (key === "Paste") { inj.sendCombo("Ctrl+v"); return }
        if (key === "Undo") { inj.sendCombo("Ctrl+z"); return }
        if (key === "R-Clk") { inj.nextTapRightClick = !inj.nextTapRightClick; return }

        const special = ["Space","DEL","󰭜","RET","↵","󰌑","Esc","Tab","󰌒","PgU","PgD","Home","End","←","↑","→","↓","󰁍","󰁝","󰁔","󰁅"]
        if (special.indexOf(key) !== -1) {
            inj.sendSpecialKey(key)
            // Auto-return to ABC after Space when in 123 or SYM layer!
            if (key === "Space" && (layer === "num" || layer === "sym")) {
                layer = "abc"
            }
        } else {
            inj.sendText(key)
        }
    }

    // Generous widescreen split proportions: ~33% left, ~32% center dashboard, ~33% right
    readonly property real halfWidthRatio: 0.33

    // LEFT THUMB HALF
    Rectangle {
        id: leftHalf
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 10
        width: Math.max(280, parent.width * kbdWin.halfWidthRatio - 12)
        height: parent.height - 20
        radius: kbdWin.theme ? kbdWin.theme.rounding : 16
        color: kbdWin.theme ? Qt.rgba(kbdWin.theme.bgDeep.r, kbdWin.theme.bgDeep.g, kbdWin.theme.bgDeep.b, 0.94) : "#13141c"
        border.width: 1
        border.color: kbdWin.theme ? Qt.rgba(kbdWin.theme.accent.r, kbdWin.theme.accent.g, kbdWin.theme.accent.b, 0.55) : "#7aa2f7"

        Column {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 5

            Row {
                width: parent.width
                height: 18
                Text {
                    width: parent.width - 52
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: ">> " + (kbdWin.activePreset.name || "Terminal / Agents")
                    font.pixelSize: 11
                    font.bold: true
                    font.family: "JetBrainsMono Nerd Font"
                    color: kbdWin.theme ? kbdWin.theme.cyan : "#7dcfff"
                }
                Text {
                    width: 52
                    horizontalAlignment: Text.AlignRight
                    textFormat: Text.PlainText
                    text: (kbdWin.inj && kbdWin.inj.capsLockActive) ? "CAPS" : kbdWin.layer.toUpperCase()
                    font.pixelSize: 10
                    font.bold: kbdWin.inj ? kbdWin.inj.capsLockActive : false
                    font.family: "JetBrainsMono Nerd Font"
                    color: (kbdWin.inj && kbdWin.inj.capsLockActive && kbdWin.theme) ? kbdWin.theme.cyan : (kbdWin.theme ? kbdWin.theme.subtle : "#9aa5ce")
                }
            }

            // Reactive Top Strip (Left)
            Row {
                width: parent.width
                spacing: 4
                Repeater {
                    model: kbdWin.activePreset.left || []
                    delegate: KeyCap {
                        required property string modelData
                        width: (parent.width - (kbdWin.activePreset.left.length - 1) * 4) / Math.max(1, kbdWin.activePreset.left.length)
                        theme: kbdWin.theme
                        reduceMotion: kbdWin.reduceMotion
                        label: modelData === "Down" ? "󰁅" : (modelData === "Up" ? "󰁝" : modelData)
                        isReactive: true
                        onKeyTapped: if (kbdWin.inj) kbdWin.inj.sendCombo(modelData)
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: kbdWin.theme ? Qt.rgba(kbdWin.theme.accent.r, kbdWin.theme.accent.g, kbdWin.theme.accent.b, 0.28) : "#313650"
            }

            // Primary Keys (Left)
            Repeater {
                model: kbdWin.layouts[kbdWin.layer].left
                delegate: Row {
                    id: leftKeyRow
                    required property var modelData
                    width: parent.width
                    spacing: 4
                    readonly property real totalWeight: {
                        let w = 0
                        for (let i = 0; i < modelData.length; i++) w += kbdWin.keyWeight(modelData[i])
                        return w
                    }
                    Repeater {
                        model: leftKeyRow.modelData
                        delegate: KeyCap {
                            required property string modelData
                            readonly property real wt: kbdWin.keyWeight(modelData)
                            width: ((leftKeyRow.width - Math.max(0, leftKeyRow.modelData.length - 1) * 4) * wt) / leftKeyRow.totalWeight
                            theme: kbdWin.theme
                            reduceMotion: kbdWin.reduceMotion
                            label: (kbdWin.layer === "abc" && kbdWin.inj && kbdWin.inj.isUpper && modelData.length === 1) ? modelData.toUpperCase() : modelData
                            subLabel: kbdWin.layer === "abc" ? (kbdWin.abcAlternates[modelData] || "") : ""
                            isModifier: ["SHF","󰘶","123","SYM","ABC","NAV","Space","Esc","Tab","󰌒","Ctrl","Alt","Sup"].indexOf(modelData) !== -1
                            isToggled: kbdWin.inj ? (((modelData === "SHF" || modelData === "󰘶") && kbdWin.inj.isUpper) || (modelData === "Ctrl" && kbdWin.inj.ctrlActive) || (modelData === "Alt" && kbdWin.inj.altActive) || (modelData === "Sup" && kbdWin.inj.superActive)) : false
                            onKeyTapped: kbdWin.onKeyAction(modelData)
                            onAlternateTapped: alt => { if (kbdWin.inj) kbdWin.inj.sendText(alt) }
                        }
                    }
                }
            }
        }
    }

    // CENTER APP LAUNCHER DASHBOARD (configurable via TOUCH · CFG -> Launcher)
    Rectangle {
        id: centerDash
        anchors.left: leftHalf.right
        anchors.right: rightHalf.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.bottomMargin: 10
        height: parent.height - 20
        visible: width >= 120
        radius: kbdWin.theme ? kbdWin.theme.rounding : 16
        color: kbdWin.theme ? Qt.rgba(kbdWin.theme.bgDeep.r, kbdWin.theme.bgDeep.g, kbdWin.theme.bgDeep.b, 0.90) : "#13141c"
        border.width: 1
        border.color: kbdWin.theme ? Qt.rgba(kbdWin.theme.accent.r, kbdWin.theme.accent.g, kbdWin.theme.accent.b, 0.42) : "#7aa2f7"

        readonly property int gridCols: width >= 300 ? Math.min(4, Math.max(2, Math.ceil(kbdWin.dashboardApps.length / 2))) : 2
        readonly property int gridRows: Math.max(1, Math.ceil(kbdWin.dashboardApps.length / gridCols))

        Column {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 6

            Row {
                width: parent.width
                height: 24
                spacing: 6

                readonly property int closeW: centerDash.width >= 240 ? 74 : 30
                readonly property int allW: centerDash.width >= 240 ? 62 : 30

                Text {
                    width: Math.max(20, parent.width - parent.closeW - parent.allW - 12)
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: centerDash.width >= 240 ? "󰀻 Launchers" : "󰀻"
                    font.pixelSize: 11
                    font.bold: true
                    font.family: "JetBrainsMono Nerd Font"
                    color: kbdWin.theme ? kbdWin.theme.cyan : "#7dcfff"
                }

                Rectangle {
                    width: parent.closeW
                    height: 24
                    radius: 7
                    color: closeWinMa.pressed && kbdWin.theme
                        ? Qt.rgba(kbdWin.theme.red.r, kbdWin.theme.red.g, kbdWin.theme.red.b, 0.55)
                        : (kbdWin.theme ? Qt.rgba(kbdWin.theme.red.r, kbdWin.theme.red.g, kbdWin.theme.red.b, 0.22) : "#44f7768e")
                    border.width: 1
                    border.color: kbdWin.theme ? Qt.rgba(kbdWin.theme.red.r, kbdWin.theme.red.g, kbdWin.theme.red.b, 0.72) : "#f7768e"
                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: centerDash.width >= 240 ? "󰅖 Close" : "󰅖"
                        font.pixelSize: 10
                        font.bold: true
                        font.family: "JetBrainsMono Nerd Font"
                        color: kbdWin.theme ? kbdWin.theme.fg : "#c0caf5"
                    }
                    MouseArea {
                        id: closeWinMa
                        anchors.fill: parent
                        onClicked: {
                            if (kbdWin.controller && kbdWin.controller.gestures) {
                                kbdWin.controller.gestures.executeAction("close_active")
                                if (kbdWin.controller.context) kbdWin.controller.context.refresh()
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.allW
                    height: 24
                    radius: 7
                    color: allAppsMa.pressed && kbdWin.theme
                        ? Qt.rgba(kbdWin.theme.accent.r, kbdWin.theme.accent.g, kbdWin.theme.accent.b, 0.45)
                        : (kbdWin.theme ? kbdWin.theme.surfaceHi : "#313650")
                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: centerDash.width >= 240 ? "󰍉 All" : "󰍉"
                        font.pixelSize: 10
                        font.bold: true
                        font.family: "JetBrainsMono Nerd Font"
                        color: kbdWin.theme ? kbdWin.theme.fg : "#c0caf5"
                    }
                    MouseArea {
                        id: allAppsMa
                        anchors.fill: parent
                        onClicked: {
                            if (kbdWin.controller && kbdWin.controller.gestures) {
                                kbdWin.controller.gestures.executeAction("launcher")
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: kbdWin.theme ? Qt.rgba(kbdWin.theme.accent.r, kbdWin.theme.accent.g, kbdWin.theme.accent.b, 0.28) : "#313650"
            }

            Grid {
                id: appGrid
                width: parent.width
                height: parent.height - 37
                columns: centerDash.gridCols
                rowSpacing: 6
                columnSpacing: 6

                readonly property real tileW: (width - (columns - 1) * columnSpacing) / Math.max(1, columns)
                readonly property real tileH: (height - (centerDash.gridRows - 1) * rowSpacing) / Math.max(1, centerDash.gridRows)

                Repeater {
                    model: kbdWin.dashboardApps
                    delegate: Rectangle {
                        id: appTile
                        required property var modelData
                        width: appGrid.tileW
                        height: appGrid.tileH
                        radius: 10
                        scale: tileMa.pressed ? 0.93 : 1.0

                        readonly property string runningAddr: kbdWin.findRunningWindowAddress(modelData.classMatch)
                        readonly property bool isRunning: runningAddr.length > 0

                        color: {
                            if (!kbdWin.theme) return "#24283b"
                            if (tileMa.pressed) return Qt.rgba(kbdWin.theme.accent.r, kbdWin.theme.accent.g, kbdWin.theme.accent.b, 0.44)
                            if (isRunning) return Qt.rgba(kbdWin.theme.surfaceHi.r, kbdWin.theme.surfaceHi.g, kbdWin.theme.surfaceHi.b, 0.94)
                            return Qt.rgba(kbdWin.theme.surface.r, kbdWin.theme.surface.g, kbdWin.theme.surface.b, 0.90)
                        }
                        border.width: (tileMa.pressed || isRunning) ? 1.5 : 1
                        border.color: {
                            if (!kbdWin.theme) return "#7aa2f7"
                            if (tileMa.pressed) return kbdWin.theme.cyan
                            if (isRunning) return Qt.rgba(kbdWin.theme.accent.r, kbdWin.theme.accent.g, kbdWin.theme.accent.b, 0.72)
                            return Qt.rgba(kbdWin.theme.accent.r, kbdWin.theme.accent.g, kbdWin.theme.accent.b, 0.24)
                        }

                        Behavior on scale {
                            enabled: !kbdWin.reduceMotion
                            NumberAnimation { duration: 85; easing.type: Easing.OutCubic }
                        }
                        Behavior on color {
                            enabled: !kbdWin.reduceMotion
                            ColorAnimation { duration: 120 }
                        }

                        MouseArea {
                            id: tileMa
                            anchors.fill: parent
                            onClicked: kbdWin.activateDashboardApp(appTile.modelData)
                        }

                        Rectangle {
                            visible: appTile.isRunning
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.margins: 7
                            width: 6
                            height: 6
                            radius: 3
                            color: kbdWin.theme ? kbdWin.theme.cyan : "#7dcfff"
                        }

                        Rectangle {
                            visible: appTile.isRunning && appTile.width >= 76 && appTile.height >= 68
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 5
                            width: 22
                            height: 22
                            radius: 11
                            color: tileCloseMa.pressed && kbdWin.theme
                                ? Qt.rgba(kbdWin.theme.red.r, kbdWin.theme.red.g, kbdWin.theme.red.b, 0.65)
                                : (kbdWin.theme ? Qt.rgba(kbdWin.theme.red.r, kbdWin.theme.red.g, kbdWin.theme.red.b, 0.22) : "#44f7768e")
                            border.width: 1
                            border.color: kbdWin.theme ? Qt.rgba(kbdWin.theme.red.r, kbdWin.theme.red.g, kbdWin.theme.red.b, 0.65) : "#f7768e"

                            Text {
                                anchors.centerIn: parent
                                textFormat: Text.PlainText
                                text: "󰅖"
                                font.pixelSize: 11
                                font.family: "JetBrainsMono Nerd Font"
                                color: kbdWin.theme ? kbdWin.theme.fg : "#c0caf5"
                            }
                            MouseArea {
                                id: tileCloseMa
                                anchors.fill: parent
                                onClicked: {
                                    if (kbdWin.controller && appTile.runningAddr.length > 0) {
                                        kbdWin.controller.closeWindow(appTile.runningAddr)
                                    }
                                }
                            }
                        }

                        Column {
                            anchors.centerIn: parent
                            spacing: appTile.height >= 72 ? 5 : 2
                            width: parent.width - 8

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                textFormat: Text.PlainText
                                text: appTile.modelData.icon || "󰣆"
                                font.pixelSize: appTile.height >= 72 ? 26 : 18
                                font.family: "JetBrainsMono Nerd Font"
                                color: appTile.isRunning && kbdWin.theme ? kbdWin.theme.accent : (kbdWin.theme ? kbdWin.theme.fg : "#c0caf5")
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: appTile.modelData.label || "App"
                                font.pixelSize: appTile.height >= 72 ? 11 : 9
                                font.bold: appTile.isRunning
                                font.family: "JetBrainsMono Nerd Font"
                                color: appTile.isRunning && kbdWin.theme ? kbdWin.theme.fg : (kbdWin.theme ? kbdWin.theme.subtle : "#9aa5ce")
                            }
                        }
                    }
                }
            }
        }
    }

    // RIGHT THUMB HALF
    Rectangle {
        id: rightHalf
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 10
        width: Math.max(280, parent.width * kbdWin.halfWidthRatio - 12)
        height: parent.height - 20
        radius: kbdWin.theme ? kbdWin.theme.rounding : 16
        color: kbdWin.theme ? Qt.rgba(kbdWin.theme.bgDeep.r, kbdWin.theme.bgDeep.g, kbdWin.theme.bgDeep.b, 0.94) : "#13141c"
        border.width: 1
        border.color: kbdWin.theme ? Qt.rgba(kbdWin.theme.accent.r, kbdWin.theme.accent.g, kbdWin.theme.accent.b, 0.55) : "#7aa2f7"

        Column {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 5

            Row {
                width: parent.width
                height: 18
                Text {
                    width: parent.width - 54
                    text: "Hold key = 1-0 / sym"
                    font.pixelSize: 10
                    color: kbdWin.theme ? kbdWin.theme.subtle : "#9aa5ce"
                }
                Rectangle {
                    width: 54
                    height: 18
                    radius: 6
                    color: kbdWin.theme ? kbdWin.theme.surfaceHi : "#313650"
                    Text {
                        anchors.centerIn: parent
                        text: "Hide x"
                        font.pixelSize: 10
                        font.bold: true
                        color: kbdWin.theme ? kbdWin.theme.fg : "#c0caf5"
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (kbdWin.controller) kbdWin.controller.toggleSplitKeyboard(false)
                    }
                }
            }

            // Reactive Top Strip (Right)
            Row {
                width: parent.width
                spacing: 4
                Repeater {
                    model: kbdWin.activePreset.right || []
                    delegate: KeyCap {
                        required property string modelData
                        width: (parent.width - (kbdWin.activePreset.right.length - 1) * 4) / Math.max(1, kbdWin.activePreset.right.length)
                        theme: kbdWin.theme
                        reduceMotion: kbdWin.reduceMotion
                        label: modelData === "Down" ? "󰁅" : (modelData === "Up" ? "󰁝" : modelData)
                        isReactive: true
                        onKeyTapped: if (kbdWin.inj) kbdWin.inj.sendCombo(modelData)
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: kbdWin.theme ? Qt.rgba(kbdWin.theme.accent.r, kbdWin.theme.accent.g, kbdWin.theme.accent.b, 0.28) : "#313650"
            }

            // Primary Keys (Right)
            Repeater {
                model: kbdWin.layouts[kbdWin.layer].right
                delegate: Row {
                    id: rightKeyRow
                    required property var modelData
                    width: parent.width
                    spacing: 4
                    readonly property real totalWeight: {
                        let w = 0
                        for (let i = 0; i < modelData.length; i++) w += kbdWin.keyWeight(modelData[i])
                        return w
                    }
                    Repeater {
                        model: rightKeyRow.modelData
                        delegate: KeyCap {
                            required property string modelData
                            readonly property real wt: kbdWin.keyWeight(modelData)
                            width: ((rightKeyRow.width - Math.max(0, rightKeyRow.modelData.length - 1) * 4) * wt) / rightKeyRow.totalWeight
                            theme: kbdWin.theme
                            reduceMotion: kbdWin.reduceMotion
                            label: (kbdWin.layer === "abc" && kbdWin.inj && kbdWin.inj.isUpper && modelData.length === 1) ? modelData.toUpperCase() : modelData
                            subLabel: kbdWin.layer === "abc" ? (kbdWin.abcAlternates[modelData] || "") : ""
                            isModifier: ["DEL","󰭜","RET","↵","󰌑","Space","Copy","Paste","Undo","R-Clk"].indexOf(modelData) !== -1
                            isToggled: kbdWin.inj ? (modelData === "R-Clk" && kbdWin.inj.nextTapRightClick) : false
                            repeatable: ["DEL","󰭜","←","↑","→","↓","󰁍","󰁝","󰁔","󰁅"].indexOf(modelData) !== -1
                            onKeyTapped: kbdWin.onKeyAction(modelData)
                            onAlternateTapped: alt => { if (kbdWin.inj) kbdWin.inj.sendText(alt) }
                        }
                    }
                }
            }
        }
    }
}
