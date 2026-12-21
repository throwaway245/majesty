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
printf '%s\n' '== Native headless tests =='
"$GODOT_BIN" --headless --path . --script tests/test_pantry.gd
"$GODOT_BIN" --headless --path . --script tests/test_resource_logistics.gd
"$GODOT_BIN" --headless --path . --script tests/test_progression_economy.gd
"$GODOT_BIN" --headless --path . --script tests/test_click_gather.gd
"$GODOT_BIN" --headless --path . --script tests/test_main_menu.gd
"$GODOT_BIN" --headless --path . --script tests/test_fog_of_war.gd
"$GODOT_BIN" --headless --path . --script tests/test_demolish.gd
