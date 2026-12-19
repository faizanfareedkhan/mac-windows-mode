#!/bin/bash
# mac-windows-mode installer: make a Mac use Windows keyboard shortcuts.
# Safe to run again at any time (it re-applies everything and keeps your first backup).
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/scripts/lib.sh"

usage() {
  cat <<EOF
Usage: ./install.sh [options]

  -y, --yes              Don't ask questions; use the defaults (and saved answers)
  --keyboard MODE        How your keyboard sends Win/Alt: "windows" or "mac" (see README)
  --reconfigure          Ask the keyboard question again instead of using the saved answer
  --skip-apps            Don't install apps with Homebrew (use what is already installed)
  --no-vscode            Don't install the VS Code Windows keybindings extension
  --reset-modifier-keys  Remove remaps made in System Settings > Keyboard > Modifier Keys
                         (they are backed up and come back with ./uninstall.sh)
  -h, --help             Show this help
EOF
}

ASSUME_YES=0; KEYBOARD_MODE=""; RECONFIGURE=0; SKIP_APPS=0; NO_VSCODE=0; RESET_MODIFIERS=0
while [ $# -gt 0 ]; do
  case "$1" in
    -y|--yes) ASSUME_YES=1 ;;
    --keyboard) KEYBOARD_MODE="${2:-}"; shift ;;
    --keyboard=*) KEYBOARD_MODE="${1#*=}" ;;
    --reconfigure) RECONFIGURE=1 ;;
    --skip-apps) SKIP_APPS=1 ;;
    --no-vscode) NO_VSCODE=1 ;;
    --reset-modifier-keys) RESET_MODIFIERS=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage; die "Unknown option: $1" ;;
  esac
  shift
done
case "$KEYBOARD_MODE" in ""|windows|mac) ;; *) die "--keyboard must be 'windows' or 'mac'" ;; esac
export ASSUME_YES

printf '%s\n' "${BOLD}mac-windows-mode${RESET} — Windows keyboard shortcuts for macOS"

# 1. Checks -----------------------------------------------------------------
step "Checking this Mac"
[ "$(uname -s)" = "Darwin" ] || die "This only runs on macOS."
[ "$(id -u)" -ne 0 ] || die "Run it as your normal user, not with sudo."
MACOS_MAJOR="$(sw_vers -productVersion | cut -d. -f1)"
[ "$MACOS_MAJOR" -ge 13 ] || die "macOS 13 Ventura or newer is needed (this Mac has $(sw_vers -productVersion))."
ok "macOS $(sw_vers -productVersion) on $(uname -m)"

if ! xcode-select -p >/dev/null 2>&1; then
  warn "Apple Command Line Tools are missing (they provide git and python3)."
  xcode-select --install >/dev/null 2>&1 || true
  die "Finish the Command Line Tools install in the window that opened, then run ./install.sh again."
fi
ok "Command Line Tools present"
"$PY" -c 'import sys; sys.exit(sys.version_info < (3, 8))' 2>/dev/null || die "python3 3.8+ is needed ($PY)."

# 2. Apps -------------------------------------------------------------------
step "Installing apps: Karabiner-Elements, AltTab, Rectangle"
if [ "$SKIP_APPS" = 1 ]; then
  warn "Skipped (--skip-apps)"
else
  BREW="$(find_brew || true)"
  if [ -z "$BREW" ]; then
    if ask_yes_no "Homebrew (https://brew.sh) is not installed. Install it now?" y; then
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || die "Homebrew install failed."
      BREW="$(find_brew)" || die "Homebrew installed but brew was not found."
    else
      die "Homebrew is needed to install the apps (or install them yourself and use --skip-apps)."
    fi
  fi
  eval "$("$BREW" shellenv)"
  set -- $CASKS
  for app in $APPS; do
    cask="$1"; shift
    if app_installed "$app"; then
      ok "$app already installed"
    else
      info "Installing $app (Karabiner asks for your Mac password)..."
      HOMEBREW_NO_AUTO_UPDATE=1 "$BREW" install --cask "$cask" || die "Could not install $app."
      ok "$app installed"
    fi
  done
fi
for app in $APPS; do app_installed "$app" || die "$app is not installed."; done

# 3. Backup -----------------------------------------------------------------
step "Backing up your current settings"
mkdir -p "$BACKUP_ROOT"
"$PY" "$SCRIPTS_DIR/backup.py" save "$ORIGINAL_BACKUP" | sed 's/^/    /'
SNAPSHOT="$BACKUP_ROOT/$(date +%Y%m%d-%H%M%S)"
"$PY" "$SCRIPTS_DIR/backup.py" save "$SNAPSHOT" >/dev/null && ok "Snapshot: $SNAPSHOT"
info "./uninstall.sh restores the first backup ($ORIGINAL_BACKUP)"

# 4. Keyboard and mouse -----------------------------------------------------
step "Detecting keyboards and mice"
DEVICES_JSON="$("$PY" "$SCRIPTS_DIR/detect_devices.py")"
"$PY" "$SCRIPTS_DIR/detect_devices.py" --list | sed 's/^/    /'
KEYBOARD_IDS="$(echo "$DEVICES_JSON" | "$PY" -c 'import json,sys; print(",".join(d["id"] for d in json.load(sys.stdin)["keyboards"]))')"
MICE_IDS="$(echo "$DEVICES_JSON" | "$PY" -c 'import json,sys; print(",".join(d["id"] for d in json.load(sys.stdin)["mice"]))')"

SAVED_MODE=""; SAVED_MICE=""
if [ -f "$CONFIG_FILE" ]; then
  SAVED_MODE="$("$PY" -c 'import json,sys; print(json.load(open(sys.argv[1])).get("keyboard_mode",""))' "$CONFIG_FILE" 2>/dev/null)"
  SAVED_MICE="$("$PY" -c 'import json,sys; print(",".join(json.load(open(sys.argv[1])).get("mice",[])))' "$CONFIG_FILE" 2>/dev/null)"
fi
if [ -z "$KEYBOARD_MODE" ] && [ "$RECONFIGURE" = 0 ]; then KEYBOARD_MODE="$SAVED_MODE"; fi
if [ -z "$KEYBOARD_MODE" ]; then
  if [ -z "$KEYBOARD_IDS" ]; then
    KEYBOARD_MODE="windows"
    info "No external keyboard found; the built-in keyboard uses Control = Ctrl, Command = Win, Option = Alt."
  else
    cat <<EOF

  How does your external keyboard send the Win and Alt keys?
    1) Windows mode: the Win key works like Cmd on a Mac (most PC keyboards)
    2) Mac mode: the key labelled Win acts as Option and Alt acts as Cmd
       (common on gaming keyboards with a Win/Mac switch, or keys printed with ⌥ and ⌘)

  Quick test: press Win+Space. Spotlight opens -> 1.  Spotlight opens with Alt+Space instead -> 2.
  (If you remapped modifier keys in System Settings before, the test can mislead; pick 1,
   try it, and run ./install.sh --reconfigure if Win and Alt come out swapped.)
EOF
    choice="$(ask_value "Choose 1 or 2" 1)"
    [ "$choice" = 2 ] && KEYBOARD_MODE="mac" || KEYBOARD_MODE="windows"
  fi
fi
SWAP_IDS=""; [ "$KEYBOARD_MODE" = mac ] && SWAP_IDS="$KEYBOARD_IDS"
ALL_MICE="$(printf '%s,%s' "$SAVED_MICE" "$MICE_IDS" | tr ',' '\n' | sed '/^$/d' | sort -u | paste -sd, -)"
ok "Keyboard mode: $KEYBOARD_MODE"
[ -n "$ALL_MICE" ] && ok "Mice for Ctrl+Click: $ALL_MICE" || info "No external mouse found (Ctrl+Click works with the ones Karabiner can see)."

mkdir -p "$STATE_DIR"
"$PY" - "$CONFIG_FILE" "$KEYBOARD_MODE" "$SWAP_IDS" "$ALL_MICE" <<'PY'
import json, sys
path, mode, swap, mice = sys.argv[1:]
json.dump({"keyboard_mode": mode, "swap_keyboards": [x for x in swap.split(",") if x],
           "mice": [x for x in mice.split(",") if x]}, open(path, "w"), indent=2)
PY

# 5. Karabiner --------------------------------------------------------------
step "Writing the Karabiner-Elements profile \"Windows Mode\""
"$PY" "$SCRIPTS_DIR/make_karabiner.py" --config "$KARABINER_CONFIG" --assets "$KARABINER_ASSET" \
  --swap "$SWAP_IDS" --mice "$ALL_MICE" | sed 's/^/    /' || die "Could not write the Karabiner config."
if [ -x "$KARABINER_CLI" ]; then
  "$KARABINER_CLI" --lint-complex-modifications "$KARABINER_ASSET" >/dev/null && ok "Karabiner rules are valid" || die "Karabiner rejected the rules."
  "$KARABINER_CLI" --select-profile "Windows Mode" >/dev/null 2>&1 || true
fi

# 6. macOS settings ---------------------------------------------------------
step "Applying macOS settings"
"$PY" "$SCRIPTS_DIR/apply_system_shortcuts.py" | sed 's/^/    /'
ok "System shortcuts: Win+Tab, Win+D, Win+Ctrl+arrows, Win+Space use hidden combos; Ctrl+arrows/Ctrl+Space go to apps"

defaults write -g com.apple.keyboard.fnState -bool true
ok "F1–F12 work as normal function keys (F2 rename, F5 refresh, Alt+F4)"

mkdir -p "$(dirname "$KEYBINDINGS_FILE")"
cp "$REPO_DIR/config/DefaultKeyBinding.dict" "$KEYBINDINGS_FILE"
ok "Home/End go to the start/end of the line (restart open apps to pick this up)"

defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowStatusBar -bool true
defaults write com.apple.finder _FXSortFoldersFirst -bool true
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"
defaults write com.apple.finder NewWindowTarget -string "PfHm"
defaults write com.apple.finder NewWindowTargetPath -string "file://$HOME/"
killall Finder >/dev/null 2>&1 || true
ok "Finder: folders first, path bar, status bar, search in current folder, new windows open Home"

defaults write com.lwouis.alt-tab-macos holdShortcut -string "⌥"
defaults write com.lwouis.alt-tab-macos nextWindowShortcut -string "⇥"
ok "AltTab: Alt+Tab switches windows"

defaults write com.knollsoft.Rectangle alternateDefaultShortcuts -bool true
mkdir -p "$(dirname "$LAUNCH_AGENT")"
cat > "$LAUNCH_AGENT" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>$LAUNCH_AGENT_LABEL</string>
    <key>ProgramArguments</key>
    <array><string>/usr/bin/open</string><string>-g</string><string>-a</string><string>Rectangle</string></array>
    <key>RunAtLoad</key><true/>
</dict>
</plist>
EOF
launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENT" >/dev/null 2>&1 || true
launchctl bootstrap "gui/$(id -u)" "$LAUNCH_AGENT" >/dev/null 2>&1 || true
ok "Rectangle: Win+arrows snap windows, and it starts at every login"

# 7. VS Code ----------------------------------------------------------------
step "VS Code"
if [ "$NO_VSCODE" = 1 ]; then
  warn "Skipped (--no-vscode)"
elif [ -x "$VSCODE_CLI" ]; then
  if "$VSCODE_CLI" --install-extension "$VSCODE_EXT" >/dev/null 2>&1; then
    ok "Installed '$VSCODE_EXT' (Windows default keybindings). Restart VS Code."
  else
    warn "Could not install $VSCODE_EXT; install 'Windows Default Keybindings' from the Extensions view."
  fi
else
  info "VS Code not found in /Applications; skipped. Run ./install.sh again after installing it."
fi

# 8. Old modifier-key remaps -------------------------------------------------
REMAPS="$(defaults -currentHost read -g 2>/dev/null | grep -c 'com.apple.keyboard.modifiermapping' || true)"
if [ "${REMAPS:-0}" -gt 0 ]; then
  step "Modifier-key remaps from System Settings"
  warn "Found $REMAPS keyboard(s) with remapped modifier keys (System Settings > Keyboard > Modifier Keys)."
  info "Karabiner ignores them while it runs, but they come back whenever Karabiner is off."
  if [ "$RESET_MODIFIERS" = 1 ] || ask_yes_no "Remove them now? (backed up)" n; then
    for k in $(defaults -currentHost read -g 2>/dev/null | grep -o '"com.apple.keyboard.modifiermapping[^"]*"' | tr -d '"'); do
      defaults -currentHost delete -g "$k"
    done
    ok "Removed"
  else
    info "Kept. Remove later with: ./install.sh --reset-modifier-keys"
  fi
fi

# 9. Start apps and finish ---------------------------------------------------
step "Starting the apps"
open -g -a "Karabiner-Elements" 2>/dev/null; open -g -a "AltTab" 2>/dev/null; open -g -a "Rectangle" 2>/dev/null
ok "Karabiner-Elements, AltTab and Rectangle are running"

cat <<EOF

${BOLD}Almost done — macOS needs your OK for a few permissions (only you can give these):${RESET}

  1. System Settings > General > Login Items & Extensions
       • turn ON  "Karabiner-Elements Non-Privileged Agents" and "Karabiner-Elements Privileged Daemons"
       • under Extensions > Driver Extensions (the ⓘ button), turn ON  ".Karabiner-VirtualHIDDevice-Manager"
  2. System Settings > Privacy & Security > Input Monitoring:  Karabiner-Core-Service, karabiner_grabber
  3. System Settings > Privacy & Security > Accessibility:     Karabiner-Core-Service, AltTab, Rectangle
  4. (optional) Privacy & Security > Screen & System Audio Recording: AltTab, for window previews

  The Karabiner-Elements window walks you through 1–3 with buttons.
  Then check everything with:   ${BOLD}./doctor.sh${RESET}
  Shortcut list: docs/SHORTCUTS.md   •   Undo everything: ./uninstall.sh
EOF
if ask_yes_no "Open Login Items & Extensions in System Settings now?" y; then
  open "x-apple.systempreferences:com.apple.LoginItems-Settings.extension" 2>/dev/null || true
fi
