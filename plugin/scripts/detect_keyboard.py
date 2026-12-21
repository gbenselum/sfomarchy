#!/usr/bin/env python3
"""
Event-driven physical keyboard detector for Surface Go / Linux.
Filters out fake ACPI/button/virtual keyboards (Power Button, Video Bus,
Volume Rocker, wtype/uinput virtual keyboards) by inspecting evdev key
capability bitmasks in /sys/class/input/event*/device/capabilities/key.

Usage:
  detect_keyboard.py --once       # Prints JSON status and exits
  detect_keyboard.py --watch      # Streams JSON lines on udev input changes (debounced)
"""
import argparse
import glob
import json
import os
import subprocess
import sys
import time

# Linux input-event-codes.h keycodes for standard alphabetic + space keys
REQUIRED_KEYCODES = [
    16, 17, 18, 19, 20, 21, 22, 23, 24, 25,  # Q..P
    30, 31, 32, 33, 34, 35, 36, 37, 38,      # A..L
    44, 45, 46, 47, 48, 49, 50,              # Z..M
    57,                                       # KEY_SPACE
]

IGNORED_NAME_SUBSTRINGS = (
    "virtual",
    "wtype",
    "ydotool",
    "uinput",
    "power button",
    "sleep button",
    "video bus",
    "gpio-keys",
    "intel hid",
    "surface button",
    "avrcp",
    "headset",
    "consumer control",
    "system control",
)


def parse_key_bitmask(hex_str: str) -> set[int]:
    """Parse Linux sysfs hex word bitmask (MSB word first) into set of bit indices."""
    words = [int(w, 16) for w in hex_str.strip().split() if w]
    bits: set[int] = set()
    word_bits = 64 if sys.maxsize > 2**32 else 32
    for idx, word in enumerate(reversed(words)):
        base = idx * word_bits
        for b in range(word_bits):
            if word & (1 << b):
                bits.add(base + b)
    return bits


def is_real_keyboard_caps(name: str, key_caps_hex: str) -> bool:
    lname = name.lower().strip()
    if not lname:
        return False
    for bad in IGNORED_NAME_SUBSTRINGS:
        if bad in lname:
            return False
    bits = parse_key_bitmask(key_caps_hex)
    return all(code in bits for code in REQUIRED_KEYCODES)


def scan_physical_keyboards(sys_input_dir: str = "/sys/class/input") -> list[dict]:
    found = []
    for ev_path in sorted(glob.glob(os.path.join(sys_input_dir, "event*"))):
        dev_dir = os.path.join(ev_path, "device")
        name_path = os.path.join(dev_dir, "name")
        caps_path = os.path.join(dev_dir, "capabilities", "key")
        try:
            with open(name_path, "r", encoding="utf-8", errors="ignore") as f:
                name = f.read().strip()
            with open(caps_path, "r", encoding="utf-8", errors="ignore") as f:
                caps = f.read().strip()
        except OSError:
            continue
        if is_real_keyboard_caps(name, caps):
            found.append({"event": os.path.basename(ev_path), "name": name})
    return found


def emit_state(keyboards: list[dict]) -> None:
    payload = {
        "attached": len(keyboards) > 0,
        "count": len(keyboards),
        "devices": keyboards,
    }
    print(json.dumps(payload), flush=True)


def watch_loop(detach_debounce_s: float = 0.8, attach_debounce_s: float = 0.4) -> None:
    current = scan_physical_keyboards()
    last_attached = len(current) > 0
    emit_state(current)

    proc = subprocess.Popen(
        ["udevadm", "monitor", "--udev", "--subsystem-match=input"],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
    )
    try:
        for line in proc.stdout:
            if " add " not in line and " remove " not in line:
                continue
            delay = detach_debounce_s if " remove " in line else attach_debounce_s
            time.sleep(delay)
            new_kbds = scan_physical_keyboards()
            new_attached = len(new_kbds) > 0
            if new_attached != last_attached:
                last_attached = new_attached
                emit_state(new_kbds)
    except KeyboardInterrupt:
        pass
    finally:
        proc.terminate()


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--once", action="store_true", help="Scan once and exit")
    ap.add_argument("--watch", action="store_true", help="Watch udev input events")
    args = ap.parse_args()
    if args.watch:
        watch_loop()
    else:
        emit_state(scan_physical_keyboards())


if __name__ == "__main__":
    main()
