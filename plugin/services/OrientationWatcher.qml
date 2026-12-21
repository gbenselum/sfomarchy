import QtQuick
import Quickshell.Io

// Watches iio-sensor-proxy via `monitor-sensor` (zero polling) to detect
// Surface Go portrait/landscape rotation and map to Hyprland transforms 0/1/2/3.
// Syncs initial orientation and transform directly from Hyprland on startup.
QtObject {
    id: watcher

    property bool enabled: false
    property bool locked: false
    property string monitorName: "eDP-1"
    property string orientation: "landscape"   // "portrait" | "landscape" (synced from Hyprland on start)
    property int hyprTransform: 0              // 0=normal, 1=90(right-up), 2=180, 3=270(left-up)

    signal rotationRequested(string newOrientation, int transformValue)

    Component.onCompleted: initProc.running = true

    property Process initProc: Process {
        command: [
            "python3", "-c",
            "import json,subprocess,sys\n" +
            "mon=sys.argv[1] if len(sys.argv)>1 else 'eDP-1'\n" +
            "ms=json.loads(subprocess.check_output(['hyprctl','-j','monitors'],stderr=subprocess.DEVNULL,text=True))\n" +
            "m=next((x for x in ms if x.get('name')==mon), ms[0] if ms else {})\n" +
            "tf=int(m.get('transform',0))\n" +
            "w,h=int(m.get('width',1920)),int(m.get('height',1280))\n" +
            "orient='portrait' if (tf in (1,3) or h>w) else 'landscape'\n" +
            "print(json.dumps({'orientation':orient,'transform':tf}))",
            watcher.monitorName
        ]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(this.text)
                    if (res.orientation) watcher.orientation = res.orientation
                    if (typeof res.transform === "number") watcher.hyprTransform = res.transform
                } catch (e) {}
            }
        }
    }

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

    // Exits silently if iio-sensor-proxy / monitor-sensor is not installed
    property Process sensorProc: Process {
        command: ["bash", "-c", "command -v monitor-sensor >/dev/null 2>&1 && exec monitor-sensor --accel || exit 0"]
        running: watcher.enabled
        stdout: SplitParser {
            onRead: line => watcher.parseLine(line)
        }
    }
}
