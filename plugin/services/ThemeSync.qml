import QtQuick
import Quickshell
import Quickshell.Io

// Live synchronizer for Hyprland accent colors, border rounding, and Omarchy's active theme.
// Defaults to Omarchy Tokyo Night if theme files or Hyprland are unavailable.
QtObject {
    id: theme

    property color bg: "#1a1b26"
    property color bgDeep: "#13141c"
    property color surface: "#24283b"
    property color surfaceHi: "#313650"
    property color fg: "#c0caf5"
    property color subtle: "#9aa5ce"
    property color accent: "#7aa2f7"       // Synced from Hyprland general:col.active_border
    property color accent2: "#bb9af7"      // Secondary accent (color5 / Tokyo Night purple)
    property color green: "#9ece6a"
    property color cyan: "#7dcfff"
    property color red: "#f7768e"
    property int rounding: 14

    function refresh() {
        syncProc.running = true
    }

    property Process syncProc: Process {
        command: [
            "python3", "-c",
            "import json,os,re,subprocess\n" +
            "res={'bg':'#1a1b26','bgDeep':'#13141c','surface':'#24283b','surfaceHi':'#313650','fg':'#c0caf5','subtle':'#9aa5ce','accent':'#7aa2f7','accent2':'#bb9af7','green':'#9ece6a','cyan':'#7dcfff','red':'#f7768e','rounding':14}\n" +
            "p=os.path.expanduser('~/.config/omarchy/current/theme/colors.toml')\n" +
            "if os.path.exists(p):\n" +
            "  txt=open(p).read()\n" +
            "  kv=dict(re.findall(r'^(\\w+)\\s*=\\s*\"(#[0-9a-fA-F]{6})\"', txt, re.M))\n" +
            "  if 'background' in kv: res['bg']=kv['background']\n" +
            "  if 'foreground' in kv: res['fg']=kv['foreground']\n" +
            "  if 'accent' in kv: res['accent']=kv['accent']\n" +
            "  if 'color0' in kv: res['bgDeep']=kv['color0']\n" +
            "  if 'color8' in kv: res['surfaceHi']=kv['color8']\n" +
            "  if 'color5' in kv: res['accent2']=kv['color5']\n" +
            "  if 'color2' in kv: res['green']=kv['color2']\n" +
            "  if 'color6' in kv: res['cyan']=kv['color6']\n" +
            "  if 'color1' in kv: res['red']=kv['color1']\n" +
            "try:\n" +
            "  out=subprocess.check_output(['hyprctl','-j','getoption','general:col.active_border'],stderr=subprocess.DEVNULL,text=True)\n" +
            "  s=json.loads(out).get('custom','')\n" +
            "  cols=re.findall(r'([0-9a-fA-F]{6})[0-9a-fA-F]{2}', s)\n" +
            "  if cols: res['accent']='#'+cols[0]\n" +
            "  if len(cols)>1: res['accent2']='#'+cols[1]\n" +
            "except Exception: pass\n" +
            "try:\n" +
            "  out=subprocess.check_output(['hyprctl','-j','getoption','decoration:rounding'],stderr=subprocess.DEVNULL,text=True)\n" +
            "  r=int(json.loads(out).get('int',14))\n" +
            "  res['rounding']=max(6,min(22,r if r>0 else 12))\n" +
            "except Exception: pass\n" +
            "print(json.dumps(res))"
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text)
                    theme.bg = d.bg
                    theme.bgDeep = d.bgDeep
                    theme.surface = d.surface
                    theme.surfaceHi = d.surfaceHi
                    theme.fg = d.fg
                    theme.subtle = d.subtle
                    theme.accent = d.accent
                    theme.accent2 = d.accent2
                    theme.green = d.green
                    theme.cyan = d.cyan
                    theme.red = d.red
                    theme.rounding = d.rounding
                } catch (e) {
                    console.warn("sfomarchy ThemeSync parse error:", e)
                }
            }
        }
    }

    // Lightweight periodic fallback in case theme symlink changes outside Hyprland reload
    property Timer pollTimer: Timer {
        interval: 8000
        running: true
        repeat: true
        onTriggered: theme.refresh()
    }
}
