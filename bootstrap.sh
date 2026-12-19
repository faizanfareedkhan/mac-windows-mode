#!/bin/bash
# One-line setup for a new Mac:
#   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/faizanfareedkhan/mac-windows-mode/main/bootstrap.sh)"
# It gets the Command Line Tools if needed, clones this repo to ~/mac-windows-mode and runs install.sh.
# Any options are passed on to install.sh, for example:  ... bootstrap.sh)" -- --keyboard mac
set -euo pipefail

REPO_URL="${MWM_REPO_URL:-https://github.com/faizanfareedkhan/mac-windows-mode.git}"
DEST="${MWM_DIR:-$HOME/mac-windows-mode}"

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Installing Apple Command Line Tools (needed for git and python3)..."
  xcode-select --install >/dev/null 2>&1 || true
  echo "Finish the install in the window that opened, then run this command again."
  exit 1
fi

if [ -d "$DEST/.git" ]; then
  echo "Updating $DEST"
  git -C "$DEST" pull --ff-only
else
  echo "Cloning $REPO_URL into $DEST"
  git clone --depth 1 "$REPO_URL" "$DEST"
fi

cd "$DEST"
exec ./install.sh "$@"
