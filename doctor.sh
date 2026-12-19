#!/bin/bash
# mac-windows-mode doctor: checks that every piece is installed, allowed and running.
#   ./doctor.sh               run the checks
#   ./doctor.sh --fix-driver  replace a stale Karabiner driver (see docs/TROUBLESHOOTING.md)
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/scripts/lib.sh"

if [ "${1:-}" = "--fix-driver" ]; then
  step "Re-installing the Karabiner virtual keyboard driver"
  [ -x "$VHID_MANAGER" ] || die "Karabiner-Elements is not installed."
  info "macOS may ask for your password to remove the old driver."
  "$VHID_MANAGER" deactivate 2>&1 | sed 's/^/    /'
  "$VHID_MANAGER" activate 2>&1 | sed 's/^/    /'
  cat <<EOF

  Now approve the new driver:
    System Settings > General > Login Items & Extensions > Extensions > Driver Extensions (ⓘ)
    turn ON ".Karabiner-VirtualHIDDevice-Manager", enter your password, click Done.
  If ./doctor.sh still shows the driver as not loaded after that, restart the Mac.
EOF
  open "x-apple.systempreferences:com.apple.LoginItems-Settings.extension" 2>/dev/null || true
  exit 0
fi

PROBLEMS=0
problem() { bad "$1"; shift; for line in "$@"; do info "$line"; done; PROBLEMS=$((PROBLEMS + 1)); }

step "Apps"
for app in $APPS; do
  app_installed "$app" && ok "$app installed" || problem "$app is not installed" "Run ./install.sh"
done

step "Karabiner-Elements"
DRIVER="$(systemextensionsctl list 2>/dev/null | grep 'org.pqrs.Karabiner-DriverKit-VirtualHIDDevice' || true)"
if ioreg -l 2>/dev/null | grep '"Product" = "Karabiner DriverKit VirtualHIDKeyboard' >/dev/null; then
  ok "Virtual keyboard driver is loaded"
elif echo "$DRIVER" | grep "waiting for user" >/dev/null; then
  problem "The driver is waiting for your approval" \
    "System Settings > General > Login Items & Extensions > Driver Extensions (ⓘ) > turn ON .Karabiner-VirtualHIDDevice-Manager"
elif echo "$DRIVER" | grep "activated enabled" >/dev/null; then
  problem "The driver is approved but not loaded" \
    "Restart the Mac. If it is still not loaded after a restart, an old driver copy is stuck:" \
    "run ./doctor.sh --fix-driver (details in docs/TROUBLESHOOTING.md)"
else
  problem "The driver is not installed" "Open Karabiner-Elements once and follow its setup steps"
fi

if [ -x "$KARABINER_CLI" ]; then
  PROFILE="$("$KARABINER_CLI" --show-current-profile-name 2>/dev/null || true)"
  [ "$PROFILE" = "Windows Mode" ] && ok "Profile \"Windows Mode\" is selected" \
    || problem "Selected profile is \"$PROFILE\"" "Run ./install.sh, or choose \"Windows Mode\" in the Karabiner menu bar icon"
fi

if pgrep -f Karabiner-Core-Service >/dev/null; then ok "Karabiner service is running"
else problem "Karabiner service is not running" "Open Karabiner-Elements and allow its background items"; fi

if [ -r "$KARABINER_LOG" ]; then
  GRABBED="$("$PY" - "$KARABINER_LOG" <<'PY'
import re, sys
lines = open(sys.argv[1], errors="replace").read().splitlines()
start = max([i for i, l in enumerate(lines) if "core_service (daemon)] version" in l] or [0])
names = []
for l in lines[start:]:
    m = re.search(r"\(daemon\)\] (.+?) \(device_id:\d+\) hid device events monitor is started \(grabbed\)", l)
    if m and m.group(1) not in names:
        names.append(m.group(1))
print(", ".join(names))
PY
)"
  [ -n "$GRABBED" ] && ok "Karabiner is reading: $GRABBED" \
    || problem "Karabiner is not reading any keyboard yet" \
         "Allow Input Monitoring: System Settings > Privacy & Security > Input Monitoring > karabiner_grabber / Karabiner-Core-Service"
fi

step "Window switching and snapping"
pgrep -x AltTab >/dev/null && ok "AltTab is running (Alt+Tab)" \
  || problem "AltTab is not running" "open -a AltTab, then allow it in Privacy & Security > Accessibility"
pgrep -x Rectangle >/dev/null && ok "Rectangle is running (Win+arrows)" \
  || problem "Rectangle is not running, so Win+Left/Right won't snap windows" "open -a Rectangle (./install.sh also makes it start at login)"
[ -f "$LAUNCH_AGENT" ] && ok "Rectangle starts at login" || problem "Rectangle will not start at login" "Run ./install.sh"
info "AltTab and Rectangle also need Privacy & Security > Accessibility; if a shortcut does nothing, check there."

step "macOS settings"
if "$PY" "$SCRIPTS_DIR/apply_system_shortcuts.py" --check >/tmp/mwm-check.$$ 2>&1; then
  ok "System shortcuts are set"
else
  problem "Some system shortcuts are not set" "$(cat /tmp/mwm-check.$$)" "Run ./install.sh (log out and back in if they still don't apply)"
fi
rm -f /tmp/mwm-check.$$
[ "$(defaults read -g com.apple.keyboard.fnState 2>/dev/null)" = 1 ] && ok "F1–F12 are normal function keys" \
  || problem "F1–F12 act as media keys" "Run ./install.sh"
cmp -s "$KEYBINDINGS_FILE" "$REPO_DIR/config/DefaultKeyBinding.dict" && ok "Home/End bindings installed" \
  || problem "Home/End bindings are missing or changed" "Run ./install.sh"

REMAPS="$(defaults -currentHost read -g 2>/dev/null | grep -c 'com.apple.keyboard.modifiermapping' || true)"
[ "${REMAPS:-0}" -gt 0 ] && warn "Modifier-key remaps exist in System Settings ($REMAPS keyboards). Harmless while Karabiner runs; remove with ./install.sh --reset-modifier-keys"

step "VS Code"
if [ -x "$VSCODE_CLI" ]; then
  "$VSCODE_CLI" --list-extensions 2>/dev/null | grep -x "$VSCODE_EXT" >/dev/null && ok "Windows keybindings extension installed" \
    || problem "VS Code Windows keybindings extension missing" "Run ./install.sh"
else
  info "VS Code not installed; skipped"
fi

if [ -f "$CONFIG_FILE" ]; then
  MODE="$("$PY" -c 'import json,sys; print(json.load(open(sys.argv[1])).get("keyboard_mode","?"))' "$CONFIG_FILE")"
  info "Keyboard mode: $MODE. If Win and Alt act swapped, run: ./install.sh --reconfigure"
fi

echo
if [ "$PROBLEMS" -eq 0 ]; then
  printf '%sAll good.%s Try Ctrl+C / Ctrl+V, Alt+Tab, Win+Tab, Win+Left.\n' "$GREEN$BOLD" "$RESET"
else
  printf '%s%d problem(s) found.%s Fix them as shown above, then run ./doctor.sh again.\n' "$RED$BOLD" "$PROBLEMS" "$RESET"
  exit 1
fi
