#!/usr/bin/env python3
"""Unit tests for sfomarchy helper scripts and config schema."""
import json
import os
import sys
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
        self.assertIn("swipe3Up", cfg["gestures"])
        self.assertIn("portrait", cfg["handleY"])
        self.assertIn("landscape", cfg["handleY"])

    def test_manifest_valid_json(self):
        m_path = os.path.join(REPO_ROOT, "plugin", "manifest.json")
        with open(m_path, "r", encoding="utf-8") as f:
            m = json.load(f)
        self.assertEqual(m["schemaVersion"], 1)
        self.assertEqual(m["id"], "gbenselum.sfomarchy")
        self.assertIn("barWidget", m["kinds"])
        self.assertEqual(m["entryPoints"]["barWidget"], "BarWidget.qml")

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


if __name__ == "__main__":
    unittest.main()
