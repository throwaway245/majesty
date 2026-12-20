HIS HUNGRY MAJESTY — data directory

Reserved for data-driven resource, building, wave, and progression definitions.
The master design document remains the source of truth; this skeleton adds no game data.

Testing dependency: gdUnit4 is installed under addons/gdUnit4 in this checkout.
If the addon was not included (for example, when setting up without network access),
install it from https://github.com/MikeSchulze/gdUnit4 into addons/gdUnit4, then
run: godot --headless --path . -s addons/gdUnit4/bin/GdUnitCmdTool.gd -a tests/
