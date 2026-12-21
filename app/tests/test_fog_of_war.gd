extends SceneTree

## Headless coverage for fog of war. Only two kinds of tiles may clear fog:
##   * castle tiles and castle-bridge deck tiles,
##   * buildings placed on the tower-defense side (left) or the right side.
## Roads never clear fog — not the north-south trade route, the defense
## road or the east-west stub — and neither do scenery (forest, ridges,
## deposits, terrain resources) or the enemy gate.

const MAP_SCRIPT: GDScript = preload("res://src/world/overworld_map.gd")
const WAVE_SCRIPT: GDScript = preload("res://src/game/wave_director.gd")

var _failures: int = 0


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var overworld: Node2D = MAP_SCRIPT.new() as Node2D
	root.add_child(overworld)
	await process_frame

	# --- Castle and castle bridges clear fog -------------------------------
	_expect(overworld.call("is_cell_revealed", Vector2i(64, 48)), "Castle centre should be revealed.")
	_expect(overworld.call("is_cell_revealed", Vector2i(62, 46)), "Castle footprint corner should be revealed.")
	_expect(overworld.call("is_cell_revealed", Vector2i(64, 43)), "North castle bridge deck should be revealed.")
	_expect(overworld.call("is_cell_revealed", Vector2i(64, 53)), "South castle bridge deck should be revealed.")
	_expect(overworld.call("is_cell_revealed", Vector2i(59, 48)), "West castle bridge deck should be revealed.")
	_expect(overworld.call("is_cell_revealed", Vector2i(69, 48)), "East castle bridge / pipe intake should be revealed.")
	_expect(
		overworld.call("is_cell_revealed", Vector2i(72, 48)),
		"The castle radius should reach the first buildable valley tiles."
	)

	# --- The north-south trade route does NOT clear fog --------------------
	# (Only the castle-centre stretch is lit, via the castle/bridge tiles
	# asserted above; the route itself reveals nothing.)
	_expect(not overworld.call("is_cell_revealed", Vector2i(64, 2)), "Trade route near the north edge should stay fogged.")
	_expect(not overworld.call("is_cell_revealed", Vector2i(64, 93)), "Trade route near the south edge should stay fogged.")
	_expect(not overworld.call("is_cell_revealed", Vector2i(64, 10)), "The trade-route column should not light a strip.")
	_expect(not overworld.call("is_cell_revealed", Vector2i(61, 10)), "Beside the trade route should stay fogged.")
	_expect(not overworld.call("is_cell_revealed", Vector2i(62, 5)), "The distant north gate towers should sit in fog.")
	_expect(_is_fogged(overworld, Vector2i(64, 10)), "A trade-route cell should hold a fog tile.")

	# --- Other roads stay fogged too ---------------------------------------
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(73, 48)),
		"The east-west road stub end should not clear fog."
	)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(35, 48)),
		"The western enemy gate should stay fogged."
	)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(10, 48)),
		"The western troop approach should not clear fog."
	)

	# --- No pre-placed defense towers: the arena starts empty and dark -----
	var building_layer: TileMapLayer = overworld.get("_building_layer") as TileMapLayer
	_expect(
		building_layer.get_cell_source_id(Vector2i(41, 39)) < 0,
		"Tower pad (41, 39) should start empty — no pre-placed watchtower."
	)
	_expect(
		(overworld.call("get_defense_tower_positions") as Array).is_empty(),
		"No defense towers should exist before the player builds one."
	)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(41, 39)),
		"The empty tower pad should start fogged."
	)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(49, 48)),
		"The arena middle should start fogged with no towers standing."
	)

	# The player builds a Watchtower on the pad: it lights its radius (5,
	# like every building) and registers as a live defense tower.
	var tower_pad: Vector2i = Vector2i(41, 39)
	var watchtower_cell: Vector2i = Vector2i(2, 19)
	overworld.call(
		"_place_building", tower_pad, watchtower_cell,
		int(overworld.get("BUILDING_REVEAL_RADIUS"))
	)
	overworld.call("register_defense_tower", tower_pad)
	_expect(
		overworld.call("is_cell_revealed", tower_pad),
		"A player-placed watchtower's own tile should be revealed."
	)
	_expect(
		overworld.call("is_cell_revealed", Vector2i(41, 44)),
		"Five tiles from a placed watchtower should be revealed."
	)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(41, 45)),
		"Six tiles from the placed watchtower should stay fogged."
	)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(49, 36)),
		"The arena's top-center should stay fogged."
	)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(38, 48)),
		"The arena's west edge should stay fogged."
	)
	var tower_positions: Array = overworld.call("get_defense_tower_positions") as Array
	_expect(tower_positions.size() == 1, "Placing one watchtower should register one defense tower.")
	if tower_positions.size() == 1:
		var ground_layer: TileMapLayer = overworld.get("_ground_layer") as TileMapLayer
		_expect(
			tower_positions[0] == ground_layer.map_to_local(tower_pad),
			"The defense tower should stand on the placed pad."
		)

	# The wave director accepts the placed tower and adds it to its firing line.
	var director: Node2D = WAVE_SCRIPT.new() as Node2D
	root.add_child(director)
	director.call("add_defense_tower", tower_positions[0])
	_expect(
		(director.get("_tower_positions") as Array).size() == 1,
		"The wave director should fire from player-placed towers only."
	)
	director.queue_free()

	# --- Scenery and the untouched valley stay fogged ----------------------
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(34, 32)),
		"The western tower forest should stay fogged."
	)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(78, 48)),
		"The resource valley interior should start fogged."
	)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(82, 45)),
		"Iron deposits should not reveal themselves."
	)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(83, 52)),
		"Gold deposits should not reveal themselves."
	)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(80, 36)),
		"The northern mountain ridge should stay fogged."
	)

	var fogged_resources: int = 0
	for node_variant: Variant in overworld.call("get_resource_nodes") as Array:
		var node: Node2D = node_variant as Node2D
		var node_cell: Vector2i = Vector2i(
			int(node.position.x / 16.0), int(node.position.y / 16.0)
		)
		if not bool(overworld.call("is_cell_revealed", node_cell)):
			fogged_resources += 1
	_expect(
		fogged_resources > 0,
		"Terrain resources should not clear fog around themselves."
	)

	# Resource-node art must draw underneath the fog layer: the deposit
	# sprites are re-homed under their nodes, so their own z_index has to be
	# reset or the stacked z would poke through the fog.
	var fog_z: int = int((overworld.get("_fog_layer") as TileMapLayer).z_index)
	for node_variant: Variant in overworld.call("get_resource_nodes") as Array:
		var node: Node2D = node_variant as Node2D
		_expect(
			node.z_index < fog_z,
			"Resource node %s should sit below the fog layer." % node.name
		)
		for child: Node in node.get_children():
			if child is Sprite2D:
				_expect(
					int(child.get("z_index")) == 0,
					"Resource sprite under %s should not stack extra z." % node.name
				)

	# --- Fog tiles really cover the fogged cells ---------------------------
	_expect(_is_fogged(overworld, Vector2i(78, 48)), "A fogged valley cell should hold a fog tile.")
	_expect(not _is_fogged(overworld, Vector2i(64, 48)), "A revealed castle cell should hold no fog tile.")

	# --- A newly placed building on the right side clears fog live ---------
	var building_cell: Vector2i = Vector2i(80, 48)
	_expect(not overworld.call("is_cell_revealed", building_cell), "The building plot should start fogged.")
	var building_radius: int = int(overworld.get("BUILDING_REVEAL_RADIUS"))
	overworld.call("_place_building", building_cell, Vector2i(2, 19), building_radius)
	_expect(overworld.call("is_cell_revealed", building_cell), "Placing a building should reveal its own tile.")
	_expect(
		overworld.call("is_cell_revealed", building_cell + Vector2i(building_radius, 0)),
		"Placing a building should reveal fog out to its radius."
	)
	_expect(
		not overworld.call("is_cell_revealed", building_cell + Vector2i(building_radius + 1, 0)),
		"Fog beyond a placed building's radius should remain."
	)
	_expect(
		not _is_fogged(overworld, building_cell),
		"Placing a building should erase the fog tile immediately."
	)

	# A building fixture placed with no reveal radius (like the distant
	# gates) must not light anything up.
	overworld.call("_place_building", Vector2i(85, 20), Vector2i(2, 19), 0)
	_expect(
		not overworld.call("is_cell_revealed", Vector2i(85, 20)),
		"A building placed with reveal radius 0 should not clear fog."
	)

	if _failures == 0:
		print("PASS: castle/bridge tiles and placed buildings are the only fog reveal sources")
		quit(0)
	else:
		print("FAILURES: ", _failures)
		quit(1)


func _is_fogged(overworld: Node2D, cell: Vector2i) -> bool:
	var fog_layer: TileMapLayer = overworld.get("_fog_layer") as TileMapLayer
	return fog_layer.get_cell_source_id(cell) >= 0


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	print("FAIL: ", message)
