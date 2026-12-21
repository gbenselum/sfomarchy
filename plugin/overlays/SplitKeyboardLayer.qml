pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../components"

// Non-focusing Split Thumb Keyboard with Context-Reactive Top Symbol Strip.
// Adapts split width automatically between Portrait (47% each) and Landscape (37% each),
// and never steals focus from the active terminal/browser/agent window.
PanelWindow {
    id: kbdWin

    property var controller: null
    readonly property var theme: controller ? controller.theme : null
    readonly property var cfg: controller ? controller.config : null
    readonly property var inj: controller ? controller.injector : null
    readonly property bool isLandscape: controller && controller.orientation === "landscape"
    readonly property bool reduceMotion: cfg ? cfg.reduceMotion : false

    property string layer: "abc"  // "abc" | "sym" | "nav"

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
    implicitHeight: 296

    // Pass touches through the transparent center gap!
    mask: Region {
        regions: [
            Region { item: leftHalf },
            Region { item: rightHalf }
        ]
    }

    readonly property var activePreset: {
        const key = (controller && controller.context) ? controller.context.activeContextKey : "terminal"
        const presets = (cfg && cfg.data && cfg.data.reactivePresets) ? cfg.data.reactivePresets : null
        if (presets && presets[key]) return presets[key]
        return { name: "Terminal / Agents", left: ["|", "&&", "~/", "./"], right: [">", "$( )", "Tab", "Up"] }
    }

    readonly property var layouts: ({
        abc: {
            left: [["q","w","e","r","t"], ["a","s","d","f","g"], ["󰘶","z","x","c","v"], ["123","NAV","Space"]],
            right: [["y","u","i","o","p"], ["h","j","k","l","󰭜"], ["b","n","m",",","󰌑"], ["Space",".","/"]]
        },
        sym: {
            left: [["1","2","3","4","5"], ["!","@","#","$","%"], ["(","[","{","~","`"], ["ABC","NAV","Space"]],
            right: [["6","7","8","9","0"], ["^","&","*","-","󰭜"], [")","]","}","=","󰌑"], ["Space","_","|"]]
        },
        nav: {
            left: [["Esc","Tab","PgU"], ["Ctrl","Alt","Sup"], ["Home","End","PgD"], ["ABC","123","Space"]],
            right: [["󰁍","󰁝","󰁔"], ["Copy","Paste","Undo"], ["R-Clk","󰁅","󰭜"], ["Space","󰌑"]]
        }
    })

    function onKeyAction(key) {
        if (!inj) return
        if (key === "123") { layer = "sym"; return }
        if (key === "ABC") { layer = "abc"; return }
        if (key === "NAV") { layer = "nav"; return }
        if (key === "SHF" || key === "󰘶") { inj.shiftActive = !inj.shiftActive; return }
        if (key === "Ctrl") { inj.ctrlActive = !inj.ctrlActive; return }
        if (key === "Alt") { inj.altActive = !inj.altActive; return }
        if (key === "Sup") { inj.superActive = !inj.superActive; return }
        if (key === "Copy") { inj.sendCombo("Ctrl+c"); return }
        if (key === "Paste") { inj.sendCombo("Ctrl+v"); return }
        if (key === "Undo") { inj.sendCombo("Ctrl+z"); return }
        if (key === "R-Clk") { inj.nextTapRightClick = !inj.nextTapRightClick; return }

        const special = ["Space","DEL","󰭜","RET","↵","󰌑","Esc","Tab","PgU","PgD","Home","End","←","↑","→","↓","󰁍","󰁝","󰁔","󰁅"]
        if (special.indexOf(key) !== -1) {
            inj.sendSpecialKey(key)
        } else {
            inj.sendText(key)
        }
    }

    readonly property real halfWidthRatio: isLandscape ? 0.28 : 0.38

    // LEFT THUMB HALF
    Rectangle {
        id: leftHalf
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 10
        width: Math.max(240, parent.width * kbdWin.halfWidthRatio - 14)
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
                    width: parent.width - 36
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: ">> " + (kbdWin.activePreset.name || "Terminal / Agents")
                    font.pixelSize: 11
                    font.bold: true
                    font.family: "JetBrainsMono Nerd Font"
                    color: kbdWin.theme ? kbdWin.theme.cyan : "#7dcfff"
                }
                Text {
                    width: 36
                    horizontalAlignment: Text.AlignRight
                    text: kbdWin.layer.toUpperCase()
                    font.pixelSize: 10
                    font.family: "JetBrainsMono Nerd Font"
                    color: kbdWin.theme ? kbdWin.theme.subtle : "#9aa5ce"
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
                        label: modelData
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
                        for (let i = 0; i < modelData.length; i++) w += (modelData[i] === "Space" ? 2.0 : 1.0)
                        return w
                    }
                    Repeater {
                        model: leftKeyRow.modelData
                        delegate: KeyCap {
                            required property string modelData
                            readonly property real wt: modelData === "Space" ? 2.0 : 1.0
                            width: ((leftKeyRow.width - Math.max(0, leftKeyRow.modelData.length - 1) * 4) * wt) / leftKeyRow.totalWeight
                            theme: kbdWin.theme
                            reduceMotion: kbdWin.reduceMotion
                            label: (kbdWin.layer === "abc" && kbdWin.inj && kbdWin.inj.shiftActive && modelData.length === 1) ? modelData.toUpperCase() : modelData
                            isModifier: ["SHF","󰘶","123","ABC","NAV","Space","Esc","Tab","Ctrl","Alt","Sup"].indexOf(modelData) !== -1
                            isToggled: kbdWin.inj ? (((modelData === "SHF" || modelData === "󰘶") && kbdWin.inj.shiftActive) || (modelData === "Ctrl" && kbdWin.inj.ctrlActive) || (modelData === "Alt" && kbdWin.inj.altActive) || (modelData === "Sup" && kbdWin.inj.superActive)) : false
                            onKeyTapped: kbdWin.onKeyAction(modelData)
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
        width: Math.max(240, parent.width * kbdWin.halfWidthRatio - 14)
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
                    text: "Reactive Strip"
                    font.pixelSize: 11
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
                        label: modelData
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
                        for (let i = 0; i < modelData.length; i++) w += (modelData[i] === "Space" ? 2.0 : 1.0)
                        return w
                    }
                    Repeater {
                        model: rightKeyRow.modelData
                        delegate: KeyCap {
                            required property string modelData
                            readonly property real wt: modelData === "Space" ? 2.0 : 1.0
                            width: ((rightKeyRow.width - Math.max(0, rightKeyRow.modelData.length - 1) * 4) * wt) / rightKeyRow.totalWeight
                            theme: kbdWin.theme
                            reduceMotion: kbdWin.reduceMotion
                            label: (kbdWin.layer === "abc" && kbdWin.inj && kbdWin.inj.shiftActive && modelData.length === 1) ? modelData.toUpperCase() : modelData
                            isModifier: ["DEL","󰭜","RET","↵","󰌑","Space","Copy","Paste","Undo","R-Clk"].indexOf(modelData) !== -1
                            isToggled: kbdWin.inj ? (modelData === "R-Clk" && kbdWin.inj.nextTapRightClick) : false
                            repeatable: ["DEL","󰭜","←","↑","→","↓","󰁍","󰁝","󰁔","󰁅"].indexOf(modelData) !== -1
                            onKeyTapped: kbdWin.onKeyAction(modelData)
                        }
                    }
                }
            }
        }
    }
}
