extends SceneTree

const MAP_SCRIPT: GDScript = preload("res://src/world/overworld_map.gd")
const LOGISTICS_SCRIPT: GDScript = preload("res://src/game/resource_logistics.gd")

var _delivered: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var overworld: Node2D = MAP_SCRIPT.new() as Node2D
	root.add_child(overworld)
	await process_frame

	_expect(
		overworld.call("get_resource_type_for_building", "Farm", Vector2i(70, 40)) == "food",
		"Farms should use fertile eastern valley ground."
	)
	_expect(
		overworld.call("get_resource_type_for_building", "Quarry", Vector2i(81, 41)) == "gold",
		"Quarries beside gold deposits should produce gold."
	)
	_expect(
		overworld.call("get_resource_type_for_building", "Quarry", Vector2i(74, 41)) == "iron",
		"Quarries beside iron deposits should produce iron."
	)
	_expect(
		overworld.call("get_resource_type_for_building", "Quarry", Vector2i(70, 40)) == "stone",
		"Quarries beside rocky ridges should produce stone."
	)
	_expect(
		overworld.call("get_resource_type_for_building", "Well", Vector2i(68, 47)) == "water",
		"Wells should need nearby water."
	)
	_expect(
		overworld.call("get_resource_type_for_building", "Farm", Vector2i(50, 40)) == "",
		"A farm outside fertile land may be placed but should remain idle."
	)
	_expect(
		overworld.call("get_resource_type_for_building", "Lumber Camp", Vector2i(59, 40)) == "wood",
		"Lumber camps should need nearby trees."
	)

	var logistics: Node2D = LOGISTICS_SCRIPT.new() as Node2D
	root.add_child(logistics)
	logistics.call("configure", overworld)
	logistics.connect("resource_delivered", Callable(self, "_on_resource_delivered"))
	logistics.call("register_building", "Farm", Vector2i(70, 40))
	logistics.call("_tick_producers", 5.0)
	var producers: Array = logistics.get("_producers")
	_expect(
		int(producers[0].get("stored", 0)) == 0,
		"Gathering buildings should pause outside a wave."
	)
	logistics.call("set_wave_active", true)
	logistics.call("_tick_producers", 2.5)
	logistics.call("_dispatch_pending")
	_expect(
		int(producers[0].get("stored", 0)) == 1,
		"A resource building should gather during a wave."
	)
	_expect(
		logistics.get("_packets").is_empty() and _delivered.is_empty(),
		"Resources must remain unbanked without a pipe route to the castle bridge."
	)

	for pipe_y: int in range(41, 49):
		overworld.get("_pipe_cells")[Vector2i(70, pipe_y)] = true
	logistics.call("on_pipe_placed", Vector2i(70, 48))
	_expect(
		not logistics.get("_packets").is_empty(),
		"Adjacent pipe segments should auto-connect into a route to the bridge."
	)
	logistics.call("_tick_packets", 10.0)
	_expect(
		int(_delivered.get("food", 0)) == 1,
		"A resource packet should bank only after reaching the castle bridge."
	)

	var drag_line: Array[Vector2i] = []
	for row: int in range(36, 60):
		for column: int in range(68, 88):
			var candidate_line: Array[Vector2i] = [
				Vector2i(column, row),
				Vector2i(column + 1, row),
				Vector2i(column + 2, row),
			]
			var line_is_open: bool = true
			for cell: Vector2i in candidate_line:
				if not bool(overworld.call("_is_valid_pipe_cell", cell)):
					line_is_open = false
					break
			if line_is_open:
				drag_line = candidate_line
				break
		if not drag_line.is_empty():
			break
	_expect(drag_line.size() == 3, "The test map should have room for a pipe drag run.")
	overworld.call("_place_pipe_drag_to", drag_line[0])
	overworld.call("_place_pipe_drag_to", drag_line[2])
	var placed_pipes: Dictionary = overworld.get("_pipe_cells")
	var every_drag_cell_placed: bool = true
	for cell: Vector2i in drag_line:
		if not placed_pipes.has(cell):
			every_drag_cell_placed = false
			break
	_expect(
		every_drag_cell_placed,
		"Holding the mouse should place pipes across consecutive eligible cells."
	)

	print("PASS: natural-resource suitability, bridge-gated delivery, and pipe drag placement")
	quit(0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	push_error(message)
	quit(1)


func _on_resource_delivered(resource_type: String, amount: int) -> void:
	_delivered[resource_type] = int(_delivered.get(resource_type, 0)) + amount
