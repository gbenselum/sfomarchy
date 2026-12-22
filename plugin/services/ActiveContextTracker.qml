import QtQuick
import Quickshell.Io

// Tracks Hyprland's active window and open window stack to power:
// 1. Reactive split keyboard top strip (Terminal & AI Agents share "terminal", Browser -> "browser", etc.)
// 2. Prime "Next App" slot on the top thumb radials (icon + name of next window)
// 3. Double-tap Window Exposé active-window cards
QtObject {
    id: tracker

    property var configStore: null
    property string activeAddress: ""
    property string activeClass: ""
    property string activeTitle: ""
    property int activeFullscreen: 0
    property bool activeFloating: false
    property string activeContextKey: "terminal"
    property var openWindows: []          // [{address, appClass, title, shortName, icon, workspace}]
    property var nextApp: null            // {address, appClass, shortName, icon, workspace} or null

    signal activeWindowInspected(string address, int fullscreenMode, bool floating)

    function iconForClass(cls) {
        const c = (cls || "").toLowerCase()
        if (/chromium|chrome|firefox|brave|zen|vivaldi|ladybird/.test(c)) return "󰖟"
        if (/claude|antigravity|codex|opencode|omarchy\.agent/.test(c)) return "󰚩"
        if (/ghostty|alacritty|kitty|foot|wezterm/.test(c)) return "󰆍"
        if (/obsidian|omawrite|plain|logseq/.test(c)) return "󰎚"
        if (/code|zed|nvim|neovim|cursor/.test(c)) return "󰅴"
        if (/slack|discord|signal|telegram|mail/.test(c)) return "󰭹"
        if (/spotify|mpv|vlc/.test(c)) return "󰎇"
        if (/nautilus|thunar|yazi|zathura|evince/.test(c)) return "󰉋"
        return "󰣆"
    }

    function shortNameFor(cls, title) {
        if (cls && cls.length > 0) {
            const cleaned = cls.replace(/^org\.[^.]+\./, "").replace(/^com\.[^.]+\./, "")
            return cleaned.charAt(0).toUpperCase() + cleaned.slice(1, 12)
        }
        return (title || "App").slice(0, 12)
    }

    function resolveContextKey(cls, title) {
        const haystack = ((cls || "") + " " + (title || "")).toLowerCase()
        const presets = (configStore && configStore.data && configStore.data.reactivePresets)
            ? configStore.data.reactivePresets : null
        if (presets) {
            const order = ["terminal", "browser", "notes", "code", "chat", "files"]
            for (let i = 0; i < order.length; i++) {
                const k = order[i]
                if (presets[k] && presets[k].match) {
                    try {
                        if (new RegExp(presets[k].match, "i").test(haystack)) return k
                    } catch (e) {}
                }
            }
        }
        if (/ghostty|alacritty|kitty|foot|claude|codex|opencode|antigravity|omarchy\.agent/.test(haystack)) return "terminal"
        if (/chromium|firefox|brave|zen|ladybird/.test(haystack)) return "browser"
        return "general"
    }

    function refresh() {
        if (!refreshProc.running) refreshProc.running = true
    }

    property Process refreshProc: Process {
        command: [
            "python3", "-c",
            "import json,subprocess\n" +
            "def j(cmd):\n" +
            "  try: return json.loads(subprocess.check_output(cmd,stderr=subprocess.DEVNULL,text=True))\n" +
            "  except Exception: return None\n" +
            "aw=j(['hyprctl','-j','activewindow']) or {}\n" +
            "cl=j(['hyprctl','-j','clients']) or []\n" +
            "wins=[{'address':c.get('address',''),'appClass':c.get('class',''),'title':c.get('title',''),'workspace':(c.get('workspace') or {}).get('id',1),'focusHistoryID':c.get('focusHistoryID',99)} for c in cl if c.get('mapped',True) and not c.get('hidden',False)]\n" +
            "wins.sort(key=lambda x: x['focusHistoryID'])\n" +
            "print(json.dumps({'active':aw,'windows':wins}))"
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(this.text)
                    const aw = res.active || {}
                    tracker.activeAddress = aw.address || ""
                    tracker.activeClass = aw["class"] || ""
                    tracker.activeTitle = aw.title || ""
                    tracker.activeFullscreen = (aw.fullscreen === true || Number(aw.fullscreen) > 0) ? 1 : 0
                    tracker.activeFloating = !!aw.floating
                    tracker.activeContextKey = tracker.resolveContextKey(tracker.activeClass, tracker.activeTitle)
                    if (tracker.activeAddress.length > 0) {
                        tracker.activeWindowInspected(tracker.activeAddress, tracker.activeFullscreen, tracker.activeFloating)
                    }

                    const list = (res.windows || []).map(w => ({
                        address: w.address,
                        appClass: w.appClass,
                        title: w.title,
                        shortName: tracker.shortNameFor(w.appClass, w.title),
                        icon: tracker.iconForClass(w.appClass),
                        workspace: w.workspace
                    }))
                    tracker.openWindows = list

                    // Prime "Next App" is the most recently focused window other than the active one
                    let nxt = null
                    for (let i = 0; i < list.length; i++) {
                        if (list[i].address !== tracker.activeAddress) {
                            nxt = list[i]
                            break
                        }
                    }
                    tracker.nextApp = nxt
                } catch (e) {
                    console.warn("sfomarchy ActiveContextTracker error:", e)
                }
            }
        }
    }

    // Lightweight refresh timer (only needed when Touch UI is active)
    property bool active: false
    property Timer syncTimer: Timer {
        interval: 900
        running: tracker.active
        repeat: true
        onTriggered: tracker.refresh()
    }
}
