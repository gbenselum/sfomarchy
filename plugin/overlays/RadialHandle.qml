pragma ComponentBehavior: Bound
import QtQuick
import "../components"

// Vertically movable bezel edge handle + 180-degree staggered radial fan.
// - Tap (< 8px travel): opens radial (top handles) or toggles Split Keyboard (bottom handles)
// - Double-Tap (< 320ms): triggers customizable doubleTapHandle gesture (default: Window Exposé)
// - Vertical Drag (>= 8px travel): slides handle smoothly up/down along the edge & persists Y%
Item {
    id: handleRoot

    property var controller: null
    property string handleId: "tl"        // "tl" | "tr" | "bl" | "br"
    property bool isLeft: handleId === "tl" || handleId === "bl"
    property bool isTop: handleId === "tl" || handleId === "tr"
    property string shortLabel: isTop ? (isLeft ? "SYS" : "WIN") : "KBD"
    property real screenHeight: 1200
    property real screenWidth: 800

    readonly property var theme: controller ? controller.theme : null
    readonly property var cfg: controller ? controller.config : null
    readonly property bool readingMode: cfg ? cfg.readingMode : false
    readonly property bool reduceMotion: cfg ? cfg.reduceMotion : false
    readonly property bool isExpanded: controller && controller.activeRadialId === handleId

    property real yPercent: cfg ? cfg.getHandleY(controller.orientation, handleId) : (isTop ? 40 : 76)
    property bool dragging: false
    property real lastTapMs: 0

    // Keep synced when orientation or config changes
    Connections {
        target: handleRoot.cfg
        function onConfigUpdated() {
            if (!handleRoot.dragging && handleRoot.cfg && handleRoot.controller) {
                handleRoot.yPercent = handleRoot.cfg.getHandleY(handleRoot.controller.orientation, handleRoot.handleId)
            }
        }
    }
    Connections {
        target: handleRoot.controller
        function onOrientationChanged() {
            if (!handleRoot.dragging && handleRoot.cfg && handleRoot.controller) {
                handleRoot.yPercent = handleRoot.cfg.getHandleY(handleRoot.controller.orientation, handleRoot.handleId)
            }
        }
    }

    readonly property real centerY: (yPercent / 100.0) * screenHeight
    readonly property real handleWidth: readingMode ? 6 : 34
    readonly property real handleHeight: readingMode ? 54 : 80

    x: isLeft ? 0 : (screenWidth - handleWidth)
    y: centerY - handleHeight / 2
    width: handleWidth
    height: handleHeight

    // Tactile edge pill
    Rectangle {
        id: pill
        anchors.fill: parent
        radius: 14
        scale: dragArea.pressed && !handleRoot.dragging ? 0.93 : (handleRoot.dragging ? 1.08 : 1.0)
        opacity: handleRoot.readingMode ? 0.35 : (handleRoot.dragging || handleRoot.isExpanded ? 0.98 : 0.78)
        color: {
            if (!handleRoot.theme) return "#24283b"
            const c = handleRoot.isTop ? handleRoot.theme.accent : handleRoot.theme.accent2
            return Qt.rgba(c.r, c.g, c.b, (handleRoot.dragging || dragArea.pressed) ? 0.48 : 0.22)
        }
        border.width: (handleRoot.dragging || dragArea.pressed) ? 2 : 1
        border.color: {
            if (!handleRoot.theme) return "#7aa2f7"
            const c = handleRoot.isTop ? handleRoot.theme.accent : handleRoot.theme.accent2
            return handleRoot.dragging ? handleRoot.theme.cyan : Qt.rgba(c.r, c.g, c.b, 0.72)
        }

        Behavior on scale {
            enabled: !handleRoot.reduceMotion
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }
        Behavior on color {
            enabled: !handleRoot.reduceMotion
            ColorAnimation { duration: 100 }
        }

        Column {
            visible: !handleRoot.readingMode
            anchors.centerIn: parent
            spacing: 2

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "="
                font.pixelSize: 10
                font.family: "JetBrainsMono Nerd Font"
                color: handleRoot.theme ? handleRoot.theme.subtle : "#9aa5ce"
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: handleRoot.shortLabel
                font.pixelSize: 10
                font.bold: true
                font.family: "JetBrainsMono Nerd Font"
                color: handleRoot.theme ? handleRoot.theme.fg : "#c0caf5"
            }
        }
    }

    // Live height readout pill while dragging
    Rectangle {
        visible: handleRoot.dragging
        x: handleRoot.isLeft ? (handleRoot.width + 12) : (-width - 12)
        anchors.verticalCenter: parent.verticalCenter
        width: 96
        height: 30
        radius: 10
        color: handleRoot.theme ? Qt.rgba(handleRoot.theme.bgDeep.r, handleRoot.theme.bgDeep.g, handleRoot.theme.bgDeep.b, 0.94) : "#13141c"
        border.width: 1
        border.color: handleRoot.theme ? handleRoot.theme.accent : "#7aa2f7"

        Text {
            anchors.centerIn: parent
            text: handleRoot.handleId.toUpperCase() + " " + Math.round(handleRoot.yPercent) + "%"
            font.pixelSize: 12
            font.bold: true
            font.family: "JetBrainsMono Nerd Font"
            color: handleRoot.theme ? handleRoot.theme.cyan : "#7dcfff"
        }
    }

    Timer {
        id: singleTapTimer
        interval: 230
        repeat: false
        onTriggered: {
            if (!handleRoot.controller) return
            if (handleRoot.isTop) {
                handleRoot.controller.activeRadialId = handleRoot.isExpanded ? "" : handleRoot.handleId
            } else {
                handleRoot.controller.toggleSplitKeyboard()
            }
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        anchors.margins: -10  // Enlarged forgiving thumb hit-box
        property real pressScreenY: 0
        property real pressStartPct: 0

        onPressed: mouse => {
            pressScreenY = mapToGlobal(mouse.x, mouse.y).y
            pressStartPct = handleRoot.yPercent
            handleRoot.dragging = false
        }

        onPositionChanged: mouse => {
            if (!pressed) return
            const curY = mapToGlobal(mouse.x, mouse.y).y
            const dy = curY - pressScreenY
            if (!handleRoot.dragging && Math.abs(dy) >= 8) {
                handleRoot.dragging = true
                singleTapTimer.stop()
                if (handleRoot.controller) handleRoot.controller.activeRadialId = ""
            }
            if (handleRoot.dragging && handleRoot.screenHeight > 0) {
                const rawPct = pressStartPct + (dy / handleRoot.screenHeight) * 100.0
                const minTop = 14
                const maxBot = 90
                const minGap = 14
                const pairId = handleRoot.handleId === "tl" ? "bl" : handleRoot.handleId === "bl" ? "tl" : handleRoot.handleId === "tr" ? "br" : "tr"
                const pairY = handleRoot.cfg ? handleRoot.cfg.getHandleY(handleRoot.controller.orientation, pairId) : (handleRoot.isTop ? 76 : 40)
                let clamped = rawPct
                if (handleRoot.isTop) {
                    clamped = Math.max(minTop, Math.min(pairY - minGap, rawPct))
                } else {
                    clamped = Math.max(pairY + minGap, Math.min(maxBot, rawPct))
                }
                handleRoot.yPercent = clamped
            }
        }

        onReleased: {
            if (handleRoot.dragging) {
                handleRoot.dragging = false
                if (handleRoot.cfg && handleRoot.controller) {
                    handleRoot.cfg.setHandleY(handleRoot.controller.orientation, handleRoot.handleId, handleRoot.yPercent)
                }
                return
            }
            const now = Date.now()
            if (now - handleRoot.lastTapMs < 320) {
                singleTapTimer.stop()
                handleRoot.lastTapMs = 0
                if (handleRoot.controller && handleRoot.controller.gestures) {
                    handleRoot.controller.gestures.triggerGesture("doubleTapHandle")
                }
            } else {
                handleRoot.lastTapMs = now
                singleTapTimer.start()
            }
        }
    }

    // Build radial slice model (injecting prime "NEXT" active app at center 0° on Top-Right radial)
    readonly property var radialItems: {
        const base = (cfg && cfg.data && cfg.data.radials && cfg.data.radials[handleId])
            ? cfg.data.radials[handleId].slice() : []
        if (handleId === "tr" && controller && controller.context && controller.context.nextApp) {
            const nxt = controller.context.nextApp
            const mid = Math.floor(base.length / 2)
            base.splice(mid, 0, {
                icon: nxt.icon,
                label: nxt.shortName,
                isNextApp: true,
                address: nxt.address
            })
        }
        return base
    }

    // Expanded 180-degree Radial Fan (Lazy-mounted when isExpanded == true)
    Loader {
        active: handleRoot.isExpanded
        sourceComponent: Item {
            x: handleRoot.isLeft ? (handleRoot.width / 2) : (handleRoot.width / 2)
            y: handleRoot.height / 2

            Repeater {
                model: handleRoot.radialItems
                delegate: RadialSlice {
                    required property var modelData
                    required property int index

                    readonly property int count: handleRoot.radialItems.length
                    readonly property real startDeg: handleRoot.isLeft ? -74 : 254
                    readonly property real endDeg: handleRoot.isLeft ? 74 : 106
                    readonly property real frac: count <= 1 ? 0.5 : (index / (count - 1))
                    readonly property real rad: (startDeg + frac * (endDeg - startDeg)) * Math.PI / 180.0
                    readonly property real dist: (handleRoot.cfg ? handleRoot.cfg.radialRadius : 124) * (modelData.isNextApp ? 0.94 : 1.0)

                    theme: handleRoot.theme
                    reduceMotion: handleRoot.reduceMotion
                    iconText: modelData.icon || "󰣆"
                    labelText: modelData.label || "App"
                    isNextApp: !!modelData.isNextApp
                    staggerIndex: index
                    opened: handleRoot.isExpanded

                    x: Math.cos(rad) * dist - width / 2
                    y: Math.sin(rad) * dist - height / 2

                    onActivated: {
                        if (!handleRoot.controller) return
                        handleRoot.controller.activeRadialId = ""
                        if (modelData.isNextApp && modelData.address) {
                            handleRoot.controller.focusWindow(modelData.address)
                        } else if (modelData.cmd) {
                            handleRoot.controller.launchCommand(modelData.cmd)
                        } else if (modelData.action && handleRoot.controller.gestures) {
                            handleRoot.controller.gestures.executeAction(modelData.action)
                        }
                    }
                }
            }
        }
    }
}
