import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: store

    readonly property string pluginDir: Qt.resolvedUrl("..").toString().replace("file://", "")
    readonly property string defaultConfigPath: pluginDir + "config.default.json"
    readonly property string userConfigPath: Quickshell.env("HOME") + "/.config/omarchy/sfomarchy.json"

    property var data: ({})
    property bool loaded: false

    // Frequently bound top-level properties (widescreen-only)
    property string mode: "auto"                   // "auto" | "force_on" | "force_off"
    property bool readingMode: false
    property bool lowPowerMode: true
    property bool reduceMotion: false
    property bool fullscreenTiling: true
    property real touchDisplayScale: 1.5
    property bool syncHandleSides: true
    property int radialRadius: 124
    property bool bottomHoldRadials: true
    property string monitorName: "eDP-1"
    property var dashboardApps: []

    signal configUpdated()

    function reload() {
        if (!loadProc.running) loadProc.running = true
    }

    function syncProperties() {
        if (!data) return
        mode = data.mode ?? "auto"
        readingMode = data.readingMode ?? false
        lowPowerMode = data.lowPowerMode ?? true
        reduceMotion = data.reduceMotion ?? false
        fullscreenTiling = data.fullscreenTiling ?? true
        touchDisplayScale = data.touchDisplayScale ?? 1.5
        syncHandleSides = data.syncHandleSides ?? true
        radialRadius = data.radialRadius ?? 124
        bottomHoldRadials = data.bottomHoldRadials ?? true
        monitorName = data.monitorName ?? "eDP-1"
        dashboardApps = (data.dashboardApps && data.dashboardApps.length !== undefined) ? data.dashboardApps : []
    }

    function getHandleY(orientation, handleId) {
        const defaults = { tl: 36, tr: 36, bl: 74, br: 74 }
        if (data && data.handleY) {
            if (data.handleY[handleId] !== undefined && typeof data.handleY[handleId] === "number") {
                return data.handleY[handleId]
            }
            if (data.handleY.landscape && data.handleY.landscape[handleId] !== undefined) {
                return data.handleY.landscape[handleId]
            }
        }
        return defaults[handleId] ?? 50
    }

    function setHandleY(orientation, handleId, pct) {
        if (!data.handleY || typeof data.handleY.tl !== "number") {
            const base = (data.handleY && data.handleY.landscape) ? data.handleY.landscape : { tl: 36, tr: 36, bl: 74, br: 74 }
            data.handleY = { tl: base.tl ?? 36, tr: base.tr ?? 36, bl: base.bl ?? 74, br: base.br ?? 74 }
        }
        const clamped = Math.round(Math.max(14, Math.min(90, pct)))
        data.handleY[handleId] = clamped
        if (syncHandleSides) {
            const mirror = handleId === "tl" ? "tr" : handleId === "tr" ? "tl" : handleId === "bl" ? "br" : "bl"
            data.handleY[mirror] = clamped
        }
        save()
    }

    function setField(key, value) {
        data[key] = value
        syncProperties()
        save()
    }

    function setGesture(gestureKey, actionId) {
        if (!data.gestures) data.gestures = {}
        data.gestures[gestureKey] = actionId
        save()
    }

    function setDashboardApps(appsArray) {
        data.dashboardApps = appsArray
        dashboardApps = appsArray
        save()
    }

    function toggleDashboardApp(appSpec) {
        const cur = (data.dashboardApps || []).slice()
        const idx = cur.findIndex(a => a.label === appSpec.label)
        if (idx >= 0) {
            cur.splice(idx, 1)
        } else {
            cur.push({
                icon: appSpec.icon,
                label: appSpec.label,
                cmd: appSpec.cmd,
                classMatch: appSpec.classMatch || ""
            })
        }
        setDashboardApps(cur)
    }

    function moveDashboardApp(index, delta) {
        const cur = (data.dashboardApps || []).slice()
        const target = index + delta
        if (index < 0 || index >= cur.length || target < 0 || target >= cur.length) return
        const tmp = cur[index]
        cur[index] = cur[target]
        cur[target] = tmp
        setDashboardApps(cur)
    }

    function setReactiveChips(ctxKey, side, chipsArray) {
        if (!data.reactivePresets) data.reactivePresets = {}
        if (!data.reactivePresets[ctxKey]) data.reactivePresets[ctxKey] = { name: ctxKey, match: ctxKey, left: [], right: [] }
        data.reactivePresets[ctxKey][side] = chipsArray
        save()
    }

    function save() {
        configUpdated()
        const jsonStr = JSON.stringify(data, null, 2)
        saveProc.command = [
            "python3", "-c",
            "import os,sys; p=sys.argv[1]; os.makedirs(os.path.dirname(p), exist_ok=True); open(p,'w').write(sys.argv[2])",
            userConfigPath, jsonStr
        ]
        saveProc.running = true
    }

    // Watch ~/.config/omarchy/sfomarchy.json so edits from another monitor's bar or CLI sync live
    property FileView configWatcher: FileView {
        path: store.userConfigPath
        watchChanges: true
        printErrors: false
        onFileChanged: store.reload()
    }

    property Process loadProc: Process {
        command: [
            "python3", "-c",
            "import json,os,sys; d=json.load(open(sys.argv[1])); u=json.load(open(sys.argv[2])) if os.path.exists(sys.argv[2]) else {}; d.update(u); print(json.dumps(d))",
            store.defaultConfigPath, store.userConfigPath
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    store.data = JSON.parse(this.text)
                    store.syncProperties()
                    store.loaded = true
                    store.configUpdated()
                } catch (e) {
                    console.warn("sfomarchy ConfigStore parse error:", e)
                }
            }
        }
    }

    property Process saveProc: Process {
        running: false
    }
}
