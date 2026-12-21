HIS HUNGRY MAJESTY — Godot project

The Godot project root is this app/ directory. It uses Godot 4.8 Standard
(the regular build, not the .NET build).

Windows: install/extract Godot 4.8 Standard, add the folder containing its
executable to PATH, then open a new Command Prompt and run app\\run.bat from
the repository root. The launcher recognizes both godot.exe and the standard
Godot_v4.8-stable_win64.exe name. Alternatively, set GODOT_BIN to the full
executable path. For development on the current machine, it defaults to GPU
index 1 (Intel Iris Xe); override with GODOT_GPU_INDEX on other hardware. This
flag only affects the source launcher, not exported builds. The Windows and
Linux/macOS launchers refresh the import cache incrementally before every
launch, then start the game. If you launch the Godot binary directly
(godot --path app), import first -- e.g. godot --headless --path app --editor
--quit, once after cloning and again after any pull that adds or changes
assets -- because the .godot/ import cache is git-ignored and running the
game alone does not create it; without it, imported textures fail to load.

Linux/macOS: from the repository root run ./app/run.sh.
Project checks on Linux/macOS: bash app/check.sh. The checks use Godot's native
headless script runner; no third-party test add-on is required.

The game opens on the main menu: Continue game (resumes the newest save),
New game, Load game (a list of every saved kingdom, with delete), and Quit
game. Saves live in user://saves/ as JSON (autosave plus three manual slots);
the game autosaves at the end of each wave and when you return to the menu
with the round house button in the top-right corner of the HUD.

Controls: WASD or arrow keys pan the camera; mouse wheel or +/- zoom.
Left click a raider to strike it for click-power damage, and left click a
terrain resource on the right-hand side of the level (tree, boulder, iron or
gold outcrop, water) to gather it straight into the royal stores. Clicking a
raider or a resource always wins over build placement.
The overworld's visible content is built only from grid-aligned 16x16 tiles
from the Kenney 1-Bit Pack. Nodes and TileMapLayers are created in GDScript.
