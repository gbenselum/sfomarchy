import QtQuick
import Quickshell
import Quickshell.Io

// Watches iio-sensor-proxy via `monitor-sensor` (zero polling) to detect
// Surface Go portrait/landscape rotation and map to Hyprland transforms 0/1/2/3.
QtObject {
    id: watcher

    property bool enabled: false
    property bool locked: false
    property string orientation: "portrait"   // "portrait" | "landscape"
    property int hyprTransform: 1             // 0=normal, 1=90(right-up), 2=180, 3=270(left-up)

    signal rotationRequested(string newOrientation, int transformValue)

    function parseLine(line) {
        if (!enabled || locked) return
        const m = line.match(/Accelerometer orientation changed:\s*(\S+)/)
        if (!m) return
        const val = m[1]
        let newOrient = orientation
        let tf = hyprTransform
        if (val === "normal") {
            newOrient = "landscape"; tf = 0
        } else if (val === "right-up") {
            newOrient = "portrait"; tf = 1
        } else if (val === "bottom-up") {
            newOrient = "landscape"; tf = 2
        } else if (val === "left-up") {
            newOrient = "portrait"; tf = 3
        } else {
            return
        }
        if (newOrient !== orientation || tf !== hyprTransform) {
            orientation = newOrient
            hyprTransform = tf
            rotationRequested(newOrient, tf)
        }
    }

    property Process sensorProc: Process {
        command: ["monitor-sensor", "--accel"]
        running: watcher.enabled
        stdout: SplitParser {
            onRead: line => watcher.parseLine(line)
        }
    }
}
