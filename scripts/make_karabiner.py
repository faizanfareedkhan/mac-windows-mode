#!/usr/bin/env python3
"""Generate the "Windows Mode" profile for Karabiner-Elements.

Key names used in the rules (after any per-keyboard swap):
    Ctrl -> control      Win -> command      Alt -> option

Keyboards in "Mac mode" send the key labelled Win as Option and the key labelled Alt
as Command. Pass them with --swap so their Option/Command are swapped first.

The profile is merged into an existing karabiner.json: other profiles are kept but
unselected, and an older "Windows Mode" profile is replaced.

Usage:
    make_karabiner.py --config ~/.config/karabiner/karabiner.json \
                      --assets ~/.config/karabiner/assets/complex_modifications/windows-mode.json \
                      [--swap 1234:5678,...] [--mice 1234:5678,...]
"""
import argparse
import json
import os

PROFILE_NAME = "Windows Mode"

TERMINALS = [r"^com\.apple\.Terminal$", r"^com\.googlecode\.iterm2$", r"^com\.mitchellh\.ghostty$",
             r"^dev\.warp\.Warp", r"^net\.kovidgoyal\.kitty$", r"^org\.alacritty$", r"^io\.alacritty$",
             r"^com\.github\.wez\.wezterm$"]
CODE_EDITORS = [r"^com\.microsoft\.VSCode$", r"^com\.microsoft\.VSCodeInsiders$", r"^com\.vscodium$",
                r"^com\.todesktop\.230313mzl4w4u92$"]  # last one = Cursor
VMS = [r"^com\.microsoft\.rdc", r"^com\.parallels\.desktop", r"^com\.vmware\.fusion",
       r"^org\.virtualbox\.app", r"^com\.utmapp\.UTM$", r"^com\.isaacmarovitz\.Whisky",
       r"^com\.citrix\.receiver"]
CHROMIUM = [r"^com\.google\.Chrome", r"^com\.brave\.Browser", r"^company\.thebrowser\.",
            r"^com\.microsoft\.edgemac", r"^com\.operasoftware\.", r"^com\.vivaldi\."]
BROWSERS = CHROMIUM + [r"^com\.apple\.Safari", r"^org\.mozilla\.firefox"]
FINDER = [r"^com\.apple\.finder$"]


def unless(ids): return {"type": "frontmost_application_unless", "bundle_identifiers": ids}
def only(ids): return {"type": "frontmost_application_if", "bundle_identifiers": ids}
def var_is(n, v): return {"type": "variable_if", "name": n, "value": v}
def var_not(n, v): return {"type": "variable_unless", "name": n, "value": v}
def setv(n, v): return {"set_variable": {"name": n, "value": v}}
def key(k, *mods): return {"key_code": k, "modifiers": list(mods)} if mods else {"key_code": k}
def shell(cmd): return {"shell_command": cmd}


def m(frm, mand=(), opt=(), to=(), conds=(), to_if_alone=None, pointing=False):
    f = {"pointing_button" if pointing else "key_code": frm}
    mods = {}
    if mand:
        mods["mandatory"] = list(mand)
    if opt:
        mods["optional"] = list(opt)
    if mods:
        f["modifiers"] = mods
    out = {"type": "basic", "from": f, "to": list(to)}
    if to_if_alone:
        out["to_if_alone"] = to_if_alone
    if conds:
        out["conditions"] = list(conds)
    return out


# Hidden "Hyper" combos (Ctrl+Opt+Shift+Cmd). apply_system_shortcuts.py binds them in macOS,
# so plain Ctrl+arrows / Ctrl+Space keep reaching apps the way they do on Windows.
HYPER = ("left_control", "left_option", "left_shift", "left_command")
def hyper(k): return [key(k, *HYPER)]


SEARCH = [key("spacebar", "left_command")]   # Spotlight = Start-menu search
MISSION = hyper("up_arrow")                  # Mission Control = Task View
not_vm = [unless(VMS)]


def build_rules():
    rules = []

    # 1. Windows key ---------------------------------------------------------
    rules.append({"description": "Win key: Start search, Win+Tab, Win+Ctrl+arrows desktops, Win+D/E/L/I/S, Win+arrows snap, PrtSc",
                  "manipulators": [
        m("left_command", to=[key("left_command")], to_if_alone=SEARCH, conds=not_vm),
        m("right_command", to=[key("right_command")], to_if_alone=SEARCH, conds=not_vm),
        m("tab", ["command"], to=MISSION, conds=not_vm),                                  # Win+Tab
        m("left_arrow", ["command", "control"], to=hyper("left_arrow"), conds=not_vm),    # previous desktop
        m("right_arrow", ["command", "control"], to=hyper("right_arrow"), conds=not_vm),  # next desktop
        m("d", ["command", "control"], to=MISSION, conds=not_vm),                         # new desktop: click +
        m("d", ["command"], to=hyper("d"), conds=not_vm),                                 # Show Desktop
        m("spacebar", ["command"], to=hyper("spacebar"), conds=not_vm),                   # switch language
        m("e", ["command"], to=[shell("open ~")], conds=not_vm),                          # File Explorer
        m("l", ["command"], to=[key("q", "left_control", "left_command")], conds=not_vm), # lock
        m("i", ["command"], to=[shell("open -b com.apple.systempreferences")], conds=not_vm),
        m("s", ["command", "shift"], to=[key("4", "left_command", "left_control", "left_shift")], conds=not_vm),
        m("s", ["command"], to=SEARCH, conds=not_vm),
        m("r", ["command"], to=SEARCH, conds=not_vm),
        m("q", ["command"], to=SEARCH, conds=not_vm),                                     # instead of Quit
        m("left_arrow", ["command", "shift"], to=[key("left_arrow", "left_control", "left_option", "left_command")], conds=not_vm),
        m("right_arrow", ["command", "shift"], to=[key("right_arrow", "left_control", "left_option", "left_command")], conds=not_vm),
        m("left_arrow", ["command"], to=[key("left_arrow", "left_control", "left_option")], conds=not_vm),     # snap left (Rectangle)
        m("right_arrow", ["command"], to=[key("right_arrow", "left_control", "left_option")], conds=not_vm),   # snap right
        m("up_arrow", ["command"], to=[key("return_or_enter", "left_control", "left_option")], conds=not_vm),  # maximize
        m("down_arrow", ["command"], to=[key("delete_or_backspace", "left_control", "left_option")], conds=not_vm),  # restore
        m("print_screen", to=[key("5", "left_command", "left_shift")], conds=not_vm),
    ]})

    # 2. System ---------------------------------------------------------------
    rules.append({"description": "Alt+F4 close, Ctrl+Shift+Esc Task Manager, Ctrl+Alt+Del Force Quit", "manipulators": [
        m("f4", ["option"], to=[key("w", "left_command")], conds=[only(FINDER)]),
        m("f4", ["option"], to=[key("q", "left_command")], conds=not_vm),
        m("escape", ["control", "shift"], to=[shell("open -a 'Activity Monitor'")], conds=not_vm),
        m("delete_forward", ["control", "option"], to=[key("escape", "left_command", "left_option")], conds=not_vm),
    ]})

    # 3. Ctrl+Click -----------------------------------------------------------
    rules.append({"description": "Ctrl+Click = Cmd+Click (open link in new tab, multi-select, go to definition)", "manipulators": [
        m("button1", ["control"], ["shift"], to=[{"pointing_button": "button1", "modifiers": ["left_command"]}],
          conds=not_vm, pointing=True),
    ]})

    # 4. Finder like File Explorer ---------------------------------------------
    T, C = "finder_text_mode", "finder_cut"
    fin = [only(FINDER)]
    not_text = fin + [var_not(T, 1)]
    in_text = fin + [var_is(T, 1)]
    rules.append({"description": "Finder like File Explorer: Enter opens, F2 rename, Delete, Ctrl+X/V move, Alt+Up",
                  "manipulators": [
        m("button1", to=[{"pointing_button": "button1"}, setv(T, 0)], conds=in_text, pointing=True),
        m("f2", to=[key("return_or_enter"), setv(T, 1)], conds=fin),
        m("return_or_enter", to=[key("return_or_enter"), setv(T, 0)], conds=in_text),
        m("keypad_enter", to=[key("return_or_enter"), setv(T, 0)], conds=in_text),
        m("escape", to=[key("escape"), setv(T, 0)], conds=in_text),
        m("return_or_enter", to=[key("down_arrow", "left_command")], conds=not_text),
        m("keypad_enter", to=[key("down_arrow", "left_command")], conds=not_text),
        m("delete_forward", ["shift"], to=[key("delete_or_backspace", "left_command", "left_option")], conds=not_text),
        m("delete_forward", to=[key("delete_or_backspace", "left_command")], conds=not_text),
        m("d", ["control"], to=[key("delete_or_backspace", "left_command")], conds=not_text),
        m("x", ["control"], to=[key("c", "left_command"), setv(C, 1)], conds=not_text),
        m("c", ["control"], to=[key("c", "left_command"), setv(C, 0)], conds=not_text),
        m("v", ["control"], to=[key("v", "left_command", "left_option"), setv(C, 0)], conds=not_text + [var_is(C, 1)]),
        m("n", ["control", "shift"], to=[key("n", "left_command", "left_shift"), setv(T, 1)], conds=fin),
        m("l", ["control"], to=[key("g", "left_command", "left_shift"), setv(T, 1)], conds=fin),
        m("f", ["control"], to=[key("f", "left_command"), setv(T, 1)], conds=fin),
        m("up_arrow", ["option"], to=[key("up_arrow", "left_command")], conds=fin),
        m("left_arrow", ["option"], to=[key("open_bracket", "left_command")], conds=fin),
        m("right_arrow", ["option"], to=[key("close_bracket", "left_command")], conds=fin),
    ]})

    # 5. Terminals ------------------------------------------------------------
    rules.append({"description": "Terminals like Windows Terminal: Ctrl+Shift+C/V/T/W (Ctrl+C still stops a process)",
                  "manipulators": [m(k, ["control", "shift"], to=[key(k, "left_command")], conds=[only(TERMINALS)])
                                   for k in ("c", "v", "t", "w")]})

    # 6. Browsers -------------------------------------------------------------
    br, chr_ = [only(BROWSERS)], [only(CHROMIUM)]
    rules.append({"description": "Browsers like Windows: F5, Ctrl+F5, F11, F12, Alt+Left/Right, Alt+D, Ctrl+H, Ctrl+J",
                  "manipulators": [
        m("f5", ["control"], to=[key("r", "left_command", "left_shift")], conds=br),
        m("f5", to=[key("r", "left_command")], conds=br),
        m("f6", to=[key("l", "left_command")], conds=br),
        m("f11", to=[key("f", "left_command", "left_control")], conds=br),
        m("f12", to=[key("i", "left_command", "left_option")], conds=br),
        m("i", ["control", "shift"], to=[key("i", "left_command", "left_option")], conds=br),
        m("j", ["control", "shift"], to=[key("j", "left_command", "left_option")], conds=br),
        m("left_arrow", ["option"], to=[key("open_bracket", "left_command")], conds=br),
        m("right_arrow", ["option"], to=[key("close_bracket", "left_command")], conds=br),
        m("d", ["option"], to=[key("l", "left_command")], conds=br),
        m("h", ["control"], to=[key("y", "left_command")], conds=br),
        m("j", ["control"], to=[key("j", "left_command", "left_shift")], conds=chr_),
        m("delete_forward", ["control", "shift"], to=[key("delete_or_backspace", "left_command", "left_shift")], conds=chr_),
    ]})

    # 7. Ctrl -> Cmd everywhere else -----------------------------------------
    general = [unless(TERMINALS + CODE_EDITORS + VMS)]
    ctrl = [m(k, ["control"], ["shift"], to=[key(k, "left_command")], conds=general)
            for k in "abcdefgijklnoprstuvwxz"]
    ctrl.append(m("y", ["control"], to=[key("z", "left_command", "left_shift")], conds=general))  # redo
    ctrl += [m(k, ["control"], to=[key(k, "left_command")], conds=general) for k in "0123456789"]
    ctrl += [m(k, ["control"], ["shift"], to=[key(k, "left_command")], conds=general)
             for k in ("equal_sign", "hyphen", "slash", "return_or_enter")]
    ctrl.append(m("f4", ["control"], to=[key("w", "left_command")], conds=general))
    rules.append({"description": "Ctrl shortcuts like Windows: Ctrl+C/V/X/Z/Y/A/S/F/T/W/N/P/R/L, Ctrl+1-9, zoom (not in terminals/VS Code)",
                  "manipulators": ctrl})

    # 8. Text editing ---------------------------------------------------------
    rules.append({"description": "Text editing like Windows: Ctrl+Left/Right word jump, Ctrl+Backspace/Delete (not in terminals/VS Code)",
                  "manipulators": [
        m("left_arrow", ["control"], ["shift"], to=[key("left_arrow", "left_option")], conds=general),
        m("right_arrow", ["control"], ["shift"], to=[key("right_arrow", "left_option")], conds=general),
        m("delete_or_backspace", ["control"], to=[key("delete_or_backspace", "left_option")], conds=general),
        m("delete_forward", ["control"], to=[key("delete_forward", "left_option")], conds=general),
    ]})
    return rules


def parse_ids(text):
    ids = []
    for part in (text or "").split(","):
        part = part.strip()
        if part:
            vid, pid = part.split(":")
            ids.append((int(vid), int(pid)))
    return ids


SWAP = [{"from": {"key_code": a}, "to": [{"key_code": b}]} for a, b in (
    ("left_option", "left_command"), ("left_command", "left_option"),
    ("right_option", "right_command"), ("right_command", "right_option"))]


def build_devices(swap_ids, mice_ids):
    devices = []
    for vid, pid in mice_ids:   # let Karabiner see these mice so Ctrl+Click works
        devices.append({"identifiers": {"is_pointing_device": True, "vendor_id": vid, "product_id": pid},
                        "ignore": False})
    for vid, pid in swap_ids:   # Mac-mode keyboards: Win sends Option, Alt sends Command -> swap
        devices.append({"identifiers": {"is_keyboard": True, "vendor_id": vid, "product_id": pid},
                        "simple_modifications": SWAP})
    return devices


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--config", required=True, help="path of karabiner.json to write")
    ap.add_argument("--assets", help="also write the rules as an importable complex-modification file")
    ap.add_argument("--swap", default="", help="VID:PID list of Mac-mode keyboards (swap Option/Command)")
    ap.add_argument("--mice", default="", help="VID:PID list of mice for Ctrl+Click")
    args = ap.parse_args()

    rules = build_rules()
    profile = {
        "name": PROFILE_NAME,
        "selected": True,
        "virtual_hid_keyboard": {"keyboard_type_v2": "ansi"},
        "complex_modifications": {"rules": rules},
        "devices": build_devices(parse_ids(args.swap), parse_ids(args.mice)),
    }

    config = {"global": {"show_in_menu_bar": True}, "profiles": []}
    if os.path.exists(args.config):
        try:
            with open(args.config) as f:
                config = json.load(f)
        except (OSError, ValueError):
            pass
    others = [p for p in config.get("profiles", []) if p.get("name") != PROFILE_NAME]
    for p in others:
        p["selected"] = False
    config["profiles"] = others + [profile]

    os.makedirs(os.path.dirname(args.config), exist_ok=True)
    with open(args.config, "w") as f:
        json.dump(config, f, indent=2)
    if args.assets:
        os.makedirs(os.path.dirname(args.assets), exist_ok=True)
        with open(args.assets, "w") as f:
            json.dump({"title": "Windows Mode (Ctrl/Win/Alt like Windows)", "rules": rules}, f, indent=2)

    n = sum(len(r["manipulators"]) for r in rules)
    print(f"Karabiner profile '{PROFILE_NAME}': {len(rules)} rules, {n} shortcuts, "
          f"{len(parse_ids(args.swap))} Mac-mode keyboard(s), {len(parse_ids(args.mice))} mouse/mice")


if __name__ == "__main__":
    main()
