#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
GODOT_BIN="${GODOT_BIN:-godot}"
if ! command -v "$GODOT_BIN" >/dev/null 2>&1; then
	printf 'Godot executable not found: %s (set GODOT_BIN if needed)\n' "$GODOT_BIN" >&2
	exit 127
fi

# The .godot/ import cache is git-ignored, so a fresh clone (or a pull that
# adds/changes assets) has no imported .ctex/.fontdata files, and launching
# the game on its own does not create them — textures then fail to load.
# Refresh the import incrementally before every launch; Godot skips files
# that are already up to date, so this is cheap when nothing changed.
printf '%s\n' 'Importing project assets (incremental)...'
"$GODOT_BIN" --headless --path . --editor --quit

exec "$GODOT_BIN" --path . "$@"
