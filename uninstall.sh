#!/bin/bash
# mac-windows-mode uninstaller: puts back the settings saved before the first install.
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/scripts/lib.sh"

usage() {
  cat <<EOF
Usage: ./uninstall.sh [options]

  -y, --yes        Don't ask for confirmation
  --remove-apps    Also uninstall Karabiner-Elements, AltTab and Rectangle (Homebrew)
  --from DIR       Restore from this backup instead of $ORIGINAL_BACKUP
  --purge          Also delete $STATE_DIR (backups included)
  -h, --help       Show this help
EOF
}

ASSUME_YES=0; REMOVE_APPS=0; PURGE=0; FROM="$ORIGINAL_BACKUP"
while [ $# -gt 0 ]; do
  case "$1" in
    -y|--yes) ASSUME_YES=1 ;;
    --remove-apps) REMOVE_APPS=1 ;;
    --from) FROM="${2:-}"; shift ;;
    --purge) PURGE=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage; die "Unknown option: $1" ;;
  esac
  shift
done
export ASSUME_YES

[ -f "$FROM/manifest.json" ] || die "No backup found at $FROM (was ./install.sh ever run on this Mac?)"
step "Restoring the settings saved on $("$PY" -c 'import json,sys; print(json.load(open(sys.argv[1]))["created"])' "$FROM/manifest.json")"
ask_yes_no "Undo mac-windows-mode on this Mac?" y || { info "Nothing changed."; exit 0; }

"$PY" "$SCRIPTS_DIR/backup.py" restore "$FROM" | sed 's/^/    /'
ok "Keyboard, Finder, system shortcut and Karabiner settings restored"

launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENT" >/dev/null 2>&1 || true
rm -f "$LAUNCH_AGENT" "$KARABINER_ASSET"
ok "Rectangle login item removed"
killall Finder >/dev/null 2>&1 || true

if [ "$REMOVE_APPS" = 1 ]; then
  BREW="$(find_brew || true)"
  if [ -n "$BREW" ]; then
    for cask in $CASKS; do "$BREW" uninstall --cask "$cask" >/dev/null 2>&1 && ok "Removed $cask" || warn "Could not remove $cask"; done
  else
    warn "Homebrew not found; remove the apps from /Applications yourself."
  fi
else
  info "Apps are still installed. Remove them with: ./uninstall.sh --remove-apps (or quit them from the menu bar)."
fi

if [ "$PURGE" = 1 ]; then rm -rf "$STATE_DIR"; ok "Deleted $STATE_DIR"; else info "Backups kept in $BACKUP_ROOT"; fi
printf '\n%sDone.%s Log out and back in so every app picks up the old keys.\n' "$GREEN$BOLD" "$RESET"
