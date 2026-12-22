#!/usr/bin/env python3
"""Unit & mocked-integration tests for sfomarchy helper scripts, manifest, and Hyprland 0.57+ IPC."""
import json
import os
import stat
import subprocess
import sys
import tempfile
import unittest

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO_ROOT, "plugin", "scripts"))
import detect_keyboard  # noqa: E402


class TestSfomarchy(unittest.TestCase):
    def test_default_config_valid_json(self):
        cfg_path = os.path.join(REPO_ROOT, "plugin", "config.default.json")
        with open(cfg_path, "r", encoding="utf-8") as f:
            cfg = json.load(f)
        self.assertEqual(cfg["mode"], "auto")
        self.assertTrue(cfg["fullscreenTiling"])
        self.assertIn("terminal", cfg["reactivePresets"])
        self.assertIn("browser", cfg["reactivePresets"])
        self.assertIn("ladybird", cfg["reactivePresets"]["browser"]["match"])
        self.assertIn("org\\.omarchy\\.agent", cfg["reactivePresets"]["terminal"]["match"])
        self.assertIn("doubleTapHandle", cfg["gestures"])
        self.assertIn("tl", cfg["handleY"])
        self.assertIn("br", cfg["handleY"])
        self.assertIn("dashboardApps", cfg)
        self.assertGreaterEqual(len(cfg["dashboardApps"]), 4)

    def test_manifest_valid_json(self):
        m_path = os.path.join(REPO_ROOT, "plugin", "manifest.json")
        with open(m_path, "r", encoding="utf-8") as f:
            m = json.load(f)
        self.assertEqual(m["schemaVersion"], 1)
        self.assertEqual(m["id"], "gbenselum.sfomarchy")
        self.assertIn("bar-widget", m["kinds"])
        self.assertEqual(m["entryPoints"]["barWidget"], "BarWidget.qml")
        self.assertEqual(m["barWidget"]["defaultSection"], "right")
        self.assertFalse(m["barWidget"]["allowMultiple"])

    def test_keyboard_bitmask_filters_fake_buttons(self):
        # Full QWERTY + space bitmask across bits 16..57
        full_mask = 0
        for code in detect_keyboard.REQUIRED_KEYCODES:
            full_mask |= (1 << code)
        hex_caps = f"{full_mask:x}"

        # Real Surface Type Cover -> True
        self.assertTrue(detect_keyboard.is_real_keyboard_caps("Microsoft Surface Type Cover Keyboard", hex_caps))
        # Power Button / Virtual Keyboard -> False even with full caps
        self.assertFalse(detect_keyboard.is_real_keyboard_caps("Power Button", hex_caps))
        self.assertFalse(detect_keyboard.is_real_keyboard_caps("wtype virtual keyboard", hex_caps))
        self.assertFalse(detect_keyboard.is_real_keyboard_caps("Intel HID events", hex_caps))
        # Sparse volume rocker bitmask -> False
        self.assertFalse(detect_keyboard.is_real_keyboard_caps("Surface Volume Rocker", "c000000000000"))

    def test_hypr_mode_roundtrip_hyprland_057_schema(self):
        """Verify hypr_mode.sh parses Hyprland 0.57+ css/bool/int options and uses hl.config/hl.monitor/hl.dispatch."""
        script = os.path.join(REPO_ROOT, "plugin", "scripts", "hypr_mode.sh")
        with tempfile.TemporaryDirectory() as tmp:
            bin_dir = os.path.join(tmp, "bin")
            state_dir = os.path.join(tmp, "state")
            log_file = os.path.join(tmp, "calls.log")
            os.makedirs(bin_dir)
            os.makedirs(state_dir)

            # Mock hyprctl simulating Hyprland 0.57.2 JSON schemas
            mock_hyprctl = os.path.join(bin_dir, "hyprctl")
            with open(mock_hyprctl, "w", encoding="utf-8") as f:
                f.write(f"""#!/usr/bin/env bash
printf 'hyprctl %s\\n' "$*" >> "{log_file}"
if [[ "$1" == "-j" && "$2" == "getoption" ]]; then
  case "$3" in
    general:gaps_in) echo '{{"option":"general:gaps_in","css":"5 5 5 5","set":true}}' ;;
    general:gaps_out) echo '{{"option":"general:gaps_out","css":"10 10 10 10","set":true}}' ;;
    general:border_size) echo '{{"option":"general:border_size","int":2,"set":true}}' ;;
    decoration:blur:enabled) echo '{{"option":"decoration:blur:enabled","bool":false,"set":true}}' ;;
    decoration:shadow:enabled) echo '{{"option":"decoration:shadow:enabled","bool":true,"set":true}}' ;;
    misc:on_focus_under_fullscreen) echo '{{"option":"misc:on_focus_under_fullscreen","int":1,"set":true}}' ;;
  esac
elif [[ "$1" == "-j" && "$2" == "monitors" ]]; then
  echo '[{{"name":"eDP-1","width":1920,"height":1280,"scale":1.6,"transform":0}}]'
elif [[ "$1" == "-j" && "$2" == "clients" ]]; then
  echo '[{{"address":"0x1234abcd","mapped":true,"floating":true,"workspace":{{"id":1}}}}]'
elif [[ "$1" == "eval" ]]; then
  echo "ok"
else
  echo "unexpected legacy hyprctl call: $*" >&2
  exit 1
fi
""")
            os.chmod(mock_hyprctl, os.stat(mock_hyprctl).st_mode | stat.S_IEXEC)

            # Mock omarchy CLI
            mock_omarchy = os.path.join(bin_dir, "omarchy")
            with open(mock_omarchy, "w", encoding="utf-8") as f:
                f.write(f"""#!/usr/bin/env bash
printf 'omarchy %s\\n' "$*" >> "{log_file}"
if [[ "$1" == "dock" && "$2" == "visibility" && $# -eq 2 ]]; then
  echo "hidden"
fi
""")
            os.chmod(mock_omarchy, os.stat(mock_omarchy).st_mode | stat.S_IEXEC)

            env = os.environ.copy()
            env["PATH"] = bin_dir + ":" + env.get("PATH", "")
            env["XDG_STATE_HOME"] = state_dir

            # 1. Enter touch mode
            subprocess.run(["bash", script, "enter", "eDP-1", "1", "1.5", "1"], env=env, check=True)
            saved_path = os.path.join(state_dir, "omarchy", "sfomarchy-saved-desktop.json")
            self.assertTrue(os.path.exists(saved_path))
            with open(saved_path, "r", encoding="utf-8") as f:
                saved = json.load(f)
            self.assertEqual(saved["dock"], "hidden")
            self.assertEqual(saved["gaps_in"], 5)
            self.assertEqual(saved["gaps_out"], 10)
            self.assertEqual(saved["border_size"], 2)
            self.assertFalse(saved["blur"])
            self.assertTrue(saved["shadow"])
            self.assertEqual(saved["scale"], 1.6)
            self.assertEqual(saved["transform"], 0)

            # 2. Rotate & reserve
            subprocess.run(["bash", script, "rotate", "eDP-1", "1", "1.5"], env=env, check=True)
            subprocess.run(["bash", script, "reserve", "eDP-1", "290"], env=env, check=True)

            # 3. Exit touch mode (restores exact saved state & removes state file)
            subprocess.run(["bash", script, "exit", "eDP-1"], env=env, check=True)
            self.assertFalse(os.path.exists(saved_path))

            with open(log_file, "r", encoding="utf-8") as f:
                calls = f.read()
            self.assertNotIn("hyprctl keyword", calls)
            self.assertIn('hl.dispatch(hl.dsp.window.float({ action = "tile", window = "address:0x1234abcd" }))', calls)
            self.assertIn('hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "set" }))', calls)
            self.assertIn('hl.monitor({ output = "eDP-1", reserved = { top = 0, bottom = 290, left = 0, right = 0 } })', calls)
            self.assertIn("omarchy dock visibility hidden", calls)
            self.assertIn("gaps_in = 5, gaps_out = 10, border_size = 2", calls)
            self.assertIn("blur = { enabled = false }, shadow = { enabled = true }", calls)
            self.assertIn('hl.monitor({ output = "eDP-1", scale = 1.6, transform = 0', calls)

    def test_touch_workspace_layout_toggle(self):
        """Verify sfomarchy-layout-toggle persists per-workspace touch state and calls Hyprland Lua API."""
        script = os.path.join(REPO_ROOT, "plugin", "scripts", "sfomarchy-layout-toggle")
        with tempfile.TemporaryDirectory() as tmp:
            bin_dir = os.path.join(tmp, "bin")
            state_dir = os.path.join(tmp, "state")
            log_file = os.path.join(tmp, "calls.log")
            os.makedirs(bin_dir)
            os.makedirs(state_dir)

            mock_hyprctl = os.path.join(bin_dir, "hyprctl")
            with open(mock_hyprctl, "w", encoding="utf-8") as f:
                f.write(f"""#!/usr/bin/env bash
printf 'hyprctl %s\\n' "$*" >> "{log_file}"
if [[ "$1" == "-j" && "$2" == "activeworkspace" ]]; then
  echo '{{"id":2}}'
fi
""")
            os.chmod(mock_hyprctl, os.stat(mock_hyprctl).st_mode | stat.S_IEXEC)

            env = os.environ.copy()
            env["PATH"] = bin_dir + ":" + env.get("PATH", "")
            env["XDG_STATE_HOME"] = state_dir

            # Enable touch on WS 2
            subprocess.run(["bash", script, "set", "2", "on"], env=env, check=True)
            out = subprocess.check_output(["bash", script, "current", "2"], env=env, text=True).strip()
            self.assertEqual(out, "touch")

            # WS 1 remains unaffected (per-workspace!)
            out1 = subprocess.check_output(["bash", script, "current", "1"], env=env, text=True).strip()
            self.assertNotEqual(out1, "touch")

            # Toggle WS 2 off
            subprocess.run(["bash", script, "toggle", "2"], env=env, check=True)
            out2 = subprocess.check_output(["bash", script, "current", "2"], env=env, text=True).strip()
            self.assertNotEqual(out2, "touch")

            with open(log_file, "r", encoding="utf-8") as f:
                calls = f.read()
            self.assertIn('sfomarchy.set_touch_workspace("2", true)', calls)
            self.assertIn('sfomarchy.set_touch_workspace("2", false)', calls)


if __name__ == "__main__":
    unittest.main()
