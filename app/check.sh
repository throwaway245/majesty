#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
GODOT_BIN="${GODOT_BIN:-godot}"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-${TMPDIR:-/tmp}/godot-config}"
export XDG_CONFIG_HOME
mkdir -p "$XDG_CONFIG_HOME"
if ! command -v "$GODOT_BIN" >/dev/null 2>&1; then
	printf 'Godot executable not found: %s (set GODOT_BIN if needed)\n' "$GODOT_BIN" >&2
	exit 127
fi

printf '%s\n' '== Godot version =='
"$GODOT_BIN" --version
printf '%s\n' '== Headless project import =='
"$GODOT_BIN" --headless --path . --editor --quit
printf '%s\n' '== GDScript typecheck =='
"$GODOT_BIN" --headless --path . --check-only --quit
printf '%s\n' '== gdUnit4 tests =='
"$GODOT_BIN" --headless --path . -s addons/gdUnit4/bin/GdUnitCmdTool.gd -a tests/
