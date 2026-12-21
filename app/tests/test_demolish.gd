extends SceneTree

## Headless coverage for demolishing player-placed buildings and pipes:
##   * destroy_at() removes the sprite/segment and refunds the build cost,
##   * gathering buildings unregister from resource logistics,
##   * packets routed through a destroyed pipe segment are cancelled,
##   * a demolished Watchtower leaves the wave director's firing line,
##   * castle/gate fixtures and empty cells cannot be demolished.

const MAP_SCRIPT: GDScript = preload("res://src/world/overworld_map.gd")
const ECONOMY_SCRIPT: GDScript = preload("res://src/game/resource_economy.gd")
const LOGISTICS_SCRIPT: GDScript = preload("res://src/game/resource_logistics.gd")
const WAVE_SCRIPT: GDScript = preload("res://src/game/wave_director.gd")

var _failures: int = 0
var _destroyed_events: Array = []
var _pipe_destroyed_count: int = 0


func _initialize() -> void:
	call_deferred("_run_tests")


func _record_destroyed(building_name: String, cell: Vector2i) -> void:
	_destroyed_events.append([building_name, cell])


func _record_pipe_destroyed(_cell: Vector2i) -> void:
	_pipe_destroyed_count += 1


func _run_tests() -> void:
	var economy: Node = ECONOMY_SCRIPT.new() as Node
	root.add_child(economy)
	var overworld: Node2D = MAP_SCRIPT.new() as Node2D
	root.add_child(overworld)
	overworld.call("configure_economy", economy)

	var logistics: Node = LOGISTICS_SCRIPT.new() as Node
	root.add_child(logistics)
	logistics.call("configure", overworld)

	var director: Node2D = WAVE_SCRIPT.new() as Node2D
	root.add_child(director)
	director.call("configure", overworld)

	# Wire the signals exactly like main.gd does.
	overworld.connect("building_destroyed", Callable(logistics, "unregister_building"))
	overworld.connect("pipe_destroyed", Callable(logistics, "on_pipe_destroyed"))
	overworld.connect("defense_tower_placed", Callable(director, "add_defense_tower"))
	overworld.connect("defense_tower_removed", Callable(director, "remove_defense_tower"))
	overworld.connect("building_destroyed", Callable(self, "_record_destroyed"))
	overworld.connect("pipe_destroyed", Callable(self, "_record_pipe_destroyed"))

	await process_frame

	var building_layer: TileMapLayer = overworld.get("_building_layer") as TileMapLayer
	var reveal_radius: int = int(overworld.get("BUILDING_REVEAL_RADIUS"))

	# --- Nothing to demolish: empty cell and castle fixtures stay safe -----
	_expect(not bool(overworld.call("destroy_at", Vector2i(80, 48))), "An empty cell should not demolish.")
	_expect(
		not bool(overworld.call("destroy_at", Vector2i(63, 47))),
		"Castle courtyard fixtures should not be demolishable."
	)
	_expect(
		building_layer.get_cell_source_id(Vector2i(63, 47)) >= 0,
		"The castle fixture should still be standing."
	)

	# --- Hut: sprite removed, full cost refunded ---------------------------
	var hut_cell: Vector2i = Vector2i(70, 44)
	_expect(bool(economy.call("spend", overworld.call("_building_costs", "Hut"))), "Hut cost should spend.")
	var wood_after_hut: int = int(economy.call("get_balance", "wood"))
	_place_player_building(overworld, "Hut", hut_cell, Vector2i(1, 21), reveal_radius)
	_expect(building_layer.get_cell_source_id(hut_cell) >= 0, "The hut sprite should be placed.")
	_expect(bool(overworld.call("destroy_at", hut_cell)), "A placed hut should demolish.")
	_expect(building_layer.get_cell_source_id(hut_cell) < 0, "The hut sprite should be gone.")
	_expect(
		int(economy.call("get_balance", "wood")) == wood_after_hut + 15,
		"Demolishing should refund the full build cost."
	)
	_expect(not bool(overworld.call("destroy_at", hut_cell)), "A demolished cell should not demolish twice.")
	_expect(_destroyed_events.has(["Hut", hut_cell]), "building_destroyed should fire for the hut.")

	# --- Farm: producer unregisters from logistics --------------------------
	var farm_cell: Vector2i = Vector2i(72, 44)
	_expect(bool(economy.call("spend", overworld.call("_building_costs", "Farm"))), "Farm cost should spend.")
	_place_player_building(overworld, "Farm", farm_cell, Vector2i(2, 21), reveal_radius)
	logistics.call("register_building", "Farm", farm_cell)
	_expect((logistics.get("_producers") as Array).size() == 1, "The farm should register as a producer.")
	_expect(bool(overworld.call("destroy_at", farm_cell)), "A placed farm should demolish.")
	_expect(
		(logistics.get("_producers") as Array).is_empty(),
		"Demolishing should unregister the producer."
	)

	# --- Watchtower: joins and leaves the director's firing line ------------
	var tower_cell: Vector2i = Vector2i(41, 39)
	_expect(
		bool(economy.call("spend", overworld.call("_building_costs", "Watchtower"))),
		"Watchtower cost should spend."
	)
	var wood_after_tower: int = int(economy.call("get_balance", "wood"))
	_place_player_building(overworld, "Watchtower", tower_cell, Vector2i(2, 19), reveal_radius)
	overworld.call("register_defense_tower", tower_cell)
	_expect(
		(overworld.call("get_defense_tower_positions") as Array).size() == 1,
		"The placed watchtower should be a defense tower."
	)
	_expect(
		(director.get("_tower_positions") as Array).size() == 1,
		"The director should fire from the placed watchtower."
	)
	_expect(bool(overworld.call("destroy_at", tower_cell)), "A placed watchtower should demolish.")
	_expect(
		(overworld.call("get_defense_tower_positions") as Array).is_empty(),
		"Demolishing should unregister the defense tower."
	)
	_expect(
		(director.get("_tower_positions") as Array).is_empty(),
		"Demolishing should take the tower off the firing line."
	)
	_expect(
		(director.get("_tower_cooldowns") as Array).is_empty(),
		"The tower cooldown should be removed with it."
	)
	_expect(
		int(economy.call("get_balance", "wood")) == wood_after_tower + 100,
		"Demolishing a watchtower should refund 100 wood."
	)

	# --- Pipe: segment removed, packet routed through it cancelled ----------
	var pipe_cell: Vector2i = Vector2i(74, 44)
	overworld.get("_pipe_cells")[pipe_cell] = true
	var packets: Array = logistics.get("_packets")
	packets.append(
		{"resource": "food", "route": [pipe_cell, Vector2i(73, 44)], "progress": 0.0}
	)
	_expect(bool(overworld.call("destroy_at", pipe_cell)), "A placed pipe segment should demolish.")
	_expect(
		not (overworld.get("_pipe_cells") as Dictionary).has(pipe_cell),
		"The pipe segment should be gone from the network."
	)
	_expect(packets.is_empty(), "Packets routed through the segment should be cancelled.")
	_expect(_pipe_destroyed_count == 1, "pipe_destroyed should fire once.")
	_expect(_destroyed_events.has(["Pipe", pipe_cell]), "building_destroyed should fire for the pipe.")

	# --- Drag demolish sweeps consecutive segments --------------------------
	var drag_a: Vector2i = Vector2i(76, 44)
	var drag_b: Vector2i = Vector2i(77, 44)
	overworld.get("_pipe_cells")[drag_a] = true
	overworld.get("_pipe_cells")[drag_b] = true
	overworld.call("_destroy_drag_to", Vector2i(75, 44))
	overworld.call("_destroy_drag_to", drag_b)
	_expect(
		not (overworld.get("_pipe_cells") as Dictionary).has(drag_a),
		"Drag demolish should sweep the first segment."
	)
	_expect(
		not (overworld.get("_pipe_cells") as Dictionary).has(drag_b),
		"Drag demolish should sweep the last segment."
	)

	if _failures == 0:
		print("PASS: placed buildings and pipes demolish cleanly (refund, unregister, cancel packets, fixtures safe)")
		quit(0)
	else:
		print("FAILURES: ", _failures)
		quit(1)


func _place_player_building(
	overworld: Node2D, building_name: String, cell: Vector2i, atlas_cell: Vector2i, radius: int
) -> void:
	overworld.call("_place_building", cell, atlas_cell, radius)
	overworld.call("_track_player_building", building_name, cell)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	print("FAIL: ", message)
