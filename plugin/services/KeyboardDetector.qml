import QtQuick
import Quickshell
import Quickshell.Io

// Event-driven physical keyboard detector backed by scripts/detect_keyboard.py --watch.
// Ignores virtual keyboards (wtype/uinput) and ACPI/power/volume buttons.
QtObject {
    id: detector

    readonly property string scriptPath: Qt.resolvedUrl("../scripts/detect_keyboard.py").toString().replace("file://", "")
    property bool keyboardAttached: true
    property int deviceCount: 0
    property var devices: []

    property Process watchProc: Process {
        command: ["python3", detector.scriptPath, "--watch"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (!line || !line.trim()) return
                try {
                    const obj = JSON.parse(line)
                    detector.keyboardAttached = !!obj.attached
                    detector.deviceCount = obj.count ?? 0
                    detector.devices = obj.devices ?? []
                } catch (e) {
                    console.warn("sfomarchy KeyboardDetector parse error:", e)
                }
            }
        }
    }
}
