#!/bin/bash
#
# Convenience installer: symlinks this repo into your sketchybar plugins dir
# and prints the line to add to your sketchybarrc. Safe to re-run (idempotent).

set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SB_CONFIG="${SKETCHYBAR_CONFIG_DIR:-$HOME/.config/sketchybar}"
DEST="$SB_CONFIG/plugins/sketchybar-claude"

if [ ! -d "$SB_CONFIG" ]; then
  echo "error: sketchybar config not found at $SB_CONFIG" >&2
  echo "       set SKETCHYBAR_CONFIG_DIR to override." >&2
  exit 1
fi

mkdir -p "$SB_CONFIG/plugins"

if [ -L "$DEST" ] || [ -e "$DEST" ]; then
  if [ "$(readlink "$DEST" 2>/dev/null || true)" = "$SRC_DIR" ]; then
    echo "already linked: $DEST -> $SRC_DIR"
  else
    echo "error: $DEST already exists and is not a link to this repo." >&2
    echo "       remove it and re-run, or source claude.sh directly." >&2
    exit 1
  fi
else
  ln -s "$SRC_DIR" "$DEST"
  echo "linked: $DEST -> $SRC_DIR"
fi

cat <<EOF

Add this line to your sketchybarrc (in the right-side item block):

    source "$DEST/claude.sh"

Then reload:

    sketchybar --reload
EOF
