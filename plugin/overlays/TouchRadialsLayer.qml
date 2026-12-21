pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

// Click-through Wayland Overlay hosting the 4 vertically movable thumb handles (TL, TR, BL, BR).
// Uses a dynamic input Region mask so 100% of touch events pass straight through to underlying
// apps whenever no radial fan is expanded.
PanelWindow {
    id: radialsWin

    property var controller: null

    visible: controller ? controller.touchModeActive : false
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "sfomarchy-radials"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    readonly property bool anyRadialOpen: controller && controller.activeRadialId !== ""

    // Backdrop scrim when a radial is expanded (tap outside to dismiss)
    Rectangle {
        visible: radialsWin.anyRadialOpen
        anchors.fill: parent
        color: "#55000000"
        MouseArea {
            anchors.fill: parent
            onClicked: if (radialsWin.controller) radialsWin.controller.activeRadialId = ""
        }
    }

    // Dynamic input Region mask: only the 4 handles are interactive when closed!
    mask: Region {
        item: radialsWin.anyRadialOpen ? fullMaskItem : null
        regions: [
            Region { item: handleTL },
            Region { item: handleTR },
            Region { item: handleBL },
            Region { item: handleBR }
        ]
    }

    Item {
        id: fullMaskItem
        anchors.fill: parent
    }

    RadialHandle {
        id: handleTL
        controller: radialsWin.controller
        handleId: "tl"
        screenWidth: radialsWin.width
        screenHeight: radialsWin.height
    }

    RadialHandle {
        id: handleTR
        controller: radialsWin.controller
        handleId: "tr"
        screenWidth: radialsWin.width
        screenHeight: radialsWin.height
    }

    RadialHandle {
        id: handleBL
        controller: radialsWin.controller
        handleId: "bl"
        screenWidth: radialsWin.width
        screenHeight: radialsWin.height
    }

    RadialHandle {
        id: handleBR
        controller: radialsWin.controller
        handleId: "br"
        screenWidth: radialsWin.width
        screenHeight: radialsWin.height
    }
}
