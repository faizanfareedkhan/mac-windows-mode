#!/usr/bin/env python3
"""Save and restore every setting that mac-windows-mode changes.

    backup.py save    DIR [--force]   record the current values (refuses to overwrite unless --force)
    backup.py restore DIR             put the recorded values back
    backup.py show    DIR             print what DIR holds

DIR holds manifest.json plus copies of files that existed (karabiner.json, DefaultKeyBinding.dict,
symbolichotkeys.plist). A value that did not exist is recorded as null and deleted on restore.
"""
import datetime
import json
import os
import plistlib
import shutil
import subprocess
import sys

HOME = os.path.expanduser("~")
FILES = {
    "karabiner.json": os.path.join(HOME, ".config/karabiner/karabiner.json"),
    "DefaultKeyBinding.dict": os.path.join(HOME, "Library/KeyBindings/DefaultKeyBinding.dict"),
}
DEFAULTS_KEYS = [
    ("NSGlobalDomain", "com.apple.keyboard.fnState"),
    ("com.apple.finder", "ShowPathbar"),
    ("com.apple.finder", "ShowStatusBar"),
    ("com.apple.finder", "_FXSortFoldersFirst"),
    ("com.apple.finder", "FXDefaultSearchScope"),
    ("com.apple.finder", "NewWindowTarget"),
    ("com.apple.finder", "NewWindowTargetPath"),
    ("com.lwouis.alt-tab-macos", "holdShortcut"),
    ("com.lwouis.alt-tab-macos", "nextWindowShortcut"),
    ("com.knollsoft.Rectangle", "alternateDefaultShortcuts"),
]
HOTKEYS = "com.apple.symbolichotkeys"
MODIFIER_PREFIX = "com.apple.keyboard.modifiermapping."
VSCODE_CLI = "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
VSCODE_EXT = "smcpeak.default-keys-windows"


def run(cmd):
    return subprocess.run(cmd, capture_output=True)


def export(domain, current_host=False):
    r = run(["defaults"] + (["-currentHost"] if current_host else []) + ["export", domain, "-"])
    if r.returncode != 0 or not r.stdout:
        return None
    try:
        return plistlib.loads(r.stdout)
    except Exception:
        return None


def to_xml(value):
    """A value as the plist fragment `defaults write` accepts, e.g. <true/>."""
    doc = plistlib.dumps(value, fmt=plistlib.FMT_XML).decode()
    return doc.split('<plist version="1.0">', 1)[1].rsplit("</plist>", 1)[0].strip()


def write_default(domain, key, xml, current_host=False):
    base = ["defaults"] + (["-currentHost"] if current_host else [])
    dom = "-g" if domain == "NSGlobalDomain" else domain
    if xml is None:
        run(base + ["delete", dom, key])
    else:
        run(base + ["write", dom, key, xml])


def vscode_ext_installed():
    if not os.path.exists(VSCODE_CLI):
        return None
    r = run([VSCODE_CLI, "--list-extensions"])
    return VSCODE_EXT in r.stdout.decode().split()


def save(d, force=False):
    manifest_path = os.path.join(d, "manifest.json")
    if os.path.exists(manifest_path) and not force:
        print(f"backup already exists, kept: {d}")
        return
    os.makedirs(d, exist_ok=True)
    manifest = {"created": datetime.datetime.now().isoformat(timespec="seconds"),
                "defaults": [], "files": {}, "modifier_mappings": {}}

    domains = {}
    for domain, key in DEFAULTS_KEYS:
        if domain not in domains:
            domains[domain] = export(domain) or {}
        value = domains[domain].get(key)
        manifest["defaults"].append({"domain": domain, "key": key,
                                     "xml": None if value is None else to_xml(value)})

    hot = export(HOTKEYS)
    manifest["symbolichotkeys"] = hot is not None
    if hot is not None:
        with open(os.path.join(d, "symbolichotkeys.plist"), "wb") as f:
            plistlib.dump(hot, f)

    host = export("NSGlobalDomain", current_host=True) or {}
    for k, v in host.items():
        if k.startswith(MODIFIER_PREFIX):
            manifest["modifier_mappings"][k] = to_xml(v)

    for name, path in FILES.items():
        manifest["files"][name] = os.path.exists(path)
        if os.path.exists(path):
            shutil.copy2(path, os.path.join(d, name))

    manifest["vscode_extension_installed"] = vscode_ext_installed()
    with open(manifest_path, "w") as f:
        json.dump(manifest, f, indent=2)
    print(f"backup saved: {d}")


def restore(d):
    with open(os.path.join(d, "manifest.json")) as f:
        manifest = json.load(f)

    for item in manifest["defaults"]:
        write_default(item["domain"], item["key"], item["xml"])

    if manifest.get("symbolichotkeys"):
        run(["defaults", "import", HOTKEYS, os.path.join(d, "symbolichotkeys.plist")])
    else:
        run(["defaults", "delete", HOTKEYS])
    run(["/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings", "-u"])

    for key, xml in manifest.get("modifier_mappings", {}).items():
        write_default("NSGlobalDomain", key, xml, current_host=True)

    for name, path in FILES.items():
        saved = os.path.join(d, name)
        if manifest["files"].get(name) and os.path.exists(saved):
            os.makedirs(os.path.dirname(path), exist_ok=True)
            shutil.copy2(saved, path)
        elif os.path.exists(path):
            os.remove(path)

    if manifest.get("vscode_extension_installed") is False and vscode_ext_installed():
        run([VSCODE_CLI, "--uninstall-extension", VSCODE_EXT])
    print(f"restored settings from: {d}")


def show(d):
    with open(os.path.join(d, "manifest.json")) as f:
        print(json.dumps(json.load(f), indent=2))


if __name__ == "__main__":
    if len(sys.argv) < 3 or sys.argv[1] not in ("save", "restore", "show"):
        print(__doc__)
        sys.exit(2)
    cmd, target = sys.argv[1], os.path.expanduser(sys.argv[2])
    if cmd == "save":
        save(target, force="--force" in sys.argv)
    elif cmd == "restore":
        restore(target)
    else:
        show(target)
