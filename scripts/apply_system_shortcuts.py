#!/usr/bin/env python3
"""Set (or --check) the macOS system shortcuts that Windows Mode relies on.

System actions (desktops, Show Desktop, Task View, language) get a hidden "Hyper" combo
(Ctrl+Option+Shift+Cmd) that only Karabiner sends. macOS defaults that would catch
Windows-style keys before apps see them (Ctrl+arrows, Ctrl+Space, Ctrl+F1..F8) are turned off.
Other shortcuts you have set are left alone.
"""
import plistlib
import subprocess
import sys
import tempfile

DOMAIN = "com.apple.symbolichotkeys"
HYPER = 0x40000 | 0x80000 | 0x20000 | 0x100000      # ctrl opt shift cmd
FN = 0x800000                                       # arrow keys carry the fn flag
CTRL_FN = 0x40000 | FN
SHIFT = 0x20000


def hk(enabled, ascii_, keycode, mods):
    return {"enabled": enabled, "value": {"type": "standard", "parameters": [ascii_, keycode, mods]}}


ON, OFF = True, False
WANTED = {
    # Sent by Karabiner
    32: ("Mission Control (Win+Tab)", hk(ON, 65535, 126, HYPER | FN)),
    79: ("Move left a space (Win+Ctrl+Left)", hk(ON, 65535, 123, HYPER | FN)),
    81: ("Move right a space (Win+Ctrl+Right)", hk(ON, 65535, 124, HYPER | FN)),
    36: ("Show Desktop (Win+D)", hk(ON, 100, 2, HYPER)),
    61: ("Next input source (Win+Space)", hk(ON, 32, 49, HYPER)),
    64: ("Spotlight (Win key)", hk(ON, 32, 49, 0x100000)),
    # macOS defaults that would steal Windows-style Ctrl keys from apps
    60: ("Ctrl+Space input source: off", hk(OFF, 32, 49, 0x40000)),
    33: ("Ctrl+Down App windows: off", hk(OFF, 65535, 125, CTRL_FN)),
    34: ("Ctrl+Shift+Up: off", hk(OFF, 65535, 126, CTRL_FN | SHIFT)),
    35: ("Ctrl+Shift+Down: off", hk(OFF, 65535, 125, CTRL_FN | SHIFT)),
    37: ("Shift+F11: off", hk(OFF, 65535, 103, FN | SHIFT)),
    80: ("Ctrl+Shift+Left: off", hk(OFF, 65535, 123, CTRL_FN | SHIFT)),
    82: ("Ctrl+Shift+Right: off", hk(OFF, 65535, 124, CTRL_FN | SHIFT)),
    7: ("Ctrl+F2: off", hk(OFF, 65535, 120, CTRL_FN)),
    8: ("Ctrl+F3: off", hk(OFF, 65535, 99, CTRL_FN)),
    9: ("Ctrl+F4: off", hk(OFF, 65535, 118, CTRL_FN)),
    10: ("Ctrl+F5: off", hk(OFF, 65535, 96, CTRL_FN)),
    11: ("Ctrl+F6: off", hk(OFF, 65535, 97, CTRL_FN)),
    12: ("Ctrl+F1: off", hk(OFF, 65535, 122, CTRL_FN)),
    13: ("Ctrl+F7: off", hk(OFF, 65535, 98, CTRL_FN)),
    57: ("Ctrl+F8: off", hk(OFF, 65535, 100, CTRL_FN)),
}


def current():
    r = subprocess.run(["defaults", "export", DOMAIN, "-"], capture_output=True)
    try:
        return plistlib.loads(r.stdout).get("AppleSymbolicHotKeys", {}) if r.stdout else {}
    except Exception:
        return {}


def check():
    have = current()
    wrong = [label for k, (label, want) in WANTED.items()
             if have.get(str(k), {}).get("enabled") != want["enabled"]
             or have.get(str(k), {}).get("value", {}).get("parameters") != want["value"]["parameters"]]
    for label in wrong:
        print("not set:", label)
    return 0 if not wrong else 1


def apply():
    have = current()
    for k, (_, want) in WANTED.items():
        have[str(k)] = want
    with tempfile.NamedTemporaryFile(suffix=".plist", delete=False) as f:
        plistlib.dump({"AppleSymbolicHotKeys": have}, f)
    # import replaces the domain, so it is written with every existing entry kept
    subprocess.run(["defaults", "import", DOMAIN, f.name], check=True)
    subprocess.run(["/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings", "-u"],
                   capture_output=True)
    print(f"{len(WANTED)} system shortcuts set")


if __name__ == "__main__":
    sys.exit(check() if "--check" in sys.argv else apply() or 0)
