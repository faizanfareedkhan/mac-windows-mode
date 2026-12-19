#!/usr/bin/env python3
"""List the external (non-Apple) keyboards and mice connected to this Mac.

Prints JSON: {"keyboards": [{"id": "VID:PID", "name": ...}], "mice": [...]}
With --list, prints a readable table instead.
"""
import json
import plistlib
import subprocess
import sys

APPLE_VENDORS = {0x05AC, 0x004C}   # USB and Bluetooth vendor ids used by Apple
GENERIC_DESKTOP, KEYBOARD, MOUSE = 1, 6, 2


def hid_devices():
    out = subprocess.run(["ioreg", "-a", "-r", "-c", "IOHIDDevice", "-d", "1"],
                         capture_output=True).stdout
    try:
        return plistlib.loads(out) if out else []
    except Exception:
        return []


def main():
    found = {"keyboards": [], "mice": []}
    seen = set()
    for d in hid_devices():
        vid, pid = d.get("VendorID"), d.get("ProductID")
        name = d.get("Product") or "Unknown device"
        if vid is None or pid is None or d.get("Built-In"):
            continue
        if vid in APPLE_VENDORS or "karabiner" in name.lower():
            continue
        if d.get("PrimaryUsagePage") != GENERIC_DESKTOP:
            continue
        usage = d.get("PrimaryUsage")
        kind = "keyboards" if usage == KEYBOARD else "mice" if usage == MOUSE else None
        if not kind or (kind, vid, pid) in seen:
            continue
        seen.add((kind, vid, pid))
        found[kind].append({"id": f"{vid}:{pid}", "name": name})

    if "--list" in sys.argv:
        for kind in ("keyboards", "mice"):
            print(f"{kind}:")
            for dev in found[kind] or [{"id": "-", "name": "(none found)"}]:
                print(f"  {dev['id']:>12}  {dev['name']}")
    else:
        print(json.dumps(found))


if __name__ == "__main__":
    main()
