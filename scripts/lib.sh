#!/bin/bash
# Shared helpers for install.sh, doctor.sh and uninstall.sh.
# Written for the bash 3.2 that ships with macOS.

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS_DIR="$REPO_DIR/scripts"

STATE_DIR="${MWM_STATE_DIR:-$HOME/.mac-windows-mode}"
BACKUP_ROOT="$STATE_DIR/backups"
ORIGINAL_BACKUP="$BACKUP_ROOT/original"
CONFIG_FILE="$STATE_DIR/config.json"

KARABINER_APP="/Applications/Karabiner-Elements.app"
KARABINER_CLI="$KARABINER_APP/Contents/Helpers/karabiner_cli"
KARABINER_CONFIG="$HOME/.config/karabiner/karabiner.json"
KARABINER_ASSET="$HOME/.config/karabiner/assets/complex_modifications/windows-mode.json"
KARABINER_LOG="/var/log/karabiner/core_service.log"
VHID_MANAGER="/Applications/.Karabiner-VirtualHIDDevice-Manager.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Manager"

KEYBINDINGS_FILE="$HOME/Library/KeyBindings/DefaultKeyBinding.dict"
LAUNCH_AGENT_LABEL="com.mac-windows-mode.rectangle"
LAUNCH_AGENT="$HOME/Library/LaunchAgents/$LAUNCH_AGENT_LABEL.plist"

VSCODE_APP="/Applications/Visual Studio Code.app"
VSCODE_CLI="$VSCODE_APP/Contents/Resources/app/bin/code"
VSCODE_EXT="smcpeak.default-keys-windows"

APPS="Karabiner-Elements AltTab Rectangle"          # app names in /Applications
CASKS="karabiner-elements alt-tab rectangle"        # matching Homebrew casks

PY="$(command -v python3 || echo /usr/bin/python3)"

if [ -t 1 ]; then
  BOLD=$'\033[1m'; DIM=$'\033[2m'; RED=$'\033[31m'; GREEN=$'\033[32m'
  YELLOW=$'\033[33m'; BLUE=$'\033[34m'; RESET=$'\033[0m'
else
  BOLD=""; DIM=""; RED=""; GREEN=""; YELLOW=""; BLUE=""; RESET=""
fi

step() { printf '\n%s==> %s%s\n' "$BOLD$BLUE" "$*" "$RESET"; }
ok()   { printf '  %s✔%s %s\n' "$GREEN" "$RESET" "$*"; }
warn() { printf '  %s!%s %s\n' "$YELLOW" "$RESET" "$*"; }
bad()  { printf '  %s✘%s %s\n' "$RED" "$RESET" "$*"; }
info() { printf '    %s%s%s\n' "$DIM" "$*" "$RESET"; }
die()  { bad "$*"; exit 1; }

# ask_yes_no "Question?" y|n  -> 0 for yes. With ASSUME_YES=1 the default is taken.
ask_yes_no() {
  local prompt="$1" default="${2:-y}" hint="[Y/n]" reply=""
  [ "$default" = n ] && hint="[y/N]"
  if [ "${ASSUME_YES:-0}" = 1 ] || ! { : < /dev/tty; } 2>/dev/null; then
    [ "$default" = y ]; return
  fi
  printf '  %s %s ' "$prompt" "$hint" > /dev/tty
  read -r reply < /dev/tty || reply=""
  reply="${reply:-$default}"
  case "$reply" in [Yy]*) return 0 ;; *) return 1 ;; esac
}

# ask_value "Prompt" default  -> prints the answer
ask_value() {
  local prompt="$1" default="$2" reply=""
  if [ "${ASSUME_YES:-0}" = 1 ] || ! { : < /dev/tty; } 2>/dev/null; then
    echo "$default"; return
  fi
  printf '  %s [%s]: ' "$prompt" "$default" > /dev/tty
  read -r reply < /dev/tty || reply=""
  echo "${reply:-$default}"
}

find_brew() {
  if command -v brew >/dev/null 2>&1; then command -v brew; return; fi
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [ -x "$b" ] && { echo "$b"; return; }
  done
  return 1
}

app_installed() { [ -d "/Applications/$1.app" ]; }

activate_shortcuts() {
  /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u >/dev/null 2>&1 || true
}
