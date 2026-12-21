extends SceneTree

## Headless coverage for the Keeper's click verbs:
##   * clicking an enemy damages it (and kills pay out),
##   * clicking a terrain resource on the eastern side gathers it,
##   * the "Click Power" upgrade scales both verbs through one shared number.

const MAP_SCRIPT: GDScript = preload("res://src/world/overworld_map.gd")
const LOGISTICS_SCRIPT: GDScript = preload("res://src/game/resource_logistics.gd")
const ECONOMY_SCRIPT: GDScript = preload("res://src/game/resource_economy.gd")
const CLICK_COMMAND_SCRIPT: GDScript = preload("res://src/game/click_command.gd")
const WAVE_SCRIPT: GDScript = preload("res://src/game/wave_director.gd")
const TARGETING_SCRIPT: GDScript = preload("res://src/game/enemy_targeting.gd")
const ENEMY_SCRIPT: GDScript = preload("res://src/game/enemy_unit.gd")

const TEST_ENEMY_HEALTH: int = 6

var _failures: int = 0
var _struck_results: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_click_command_numbers()
	await _test_terrain_gather_click()
	await _test_enemy_strike_click()
	if _failures == 0:
		print("PASS: click-to-strike enemies, click-to-gather eastern terrain, one shared Click Power")
		quit(0)
	else:
		quit(1)


func _test_click_command_numbers() -> void:
	var command: RefCounted = CLICK_COMMAND_SCRIPT.new()
	_expect(int(command.call("get_damage")) == 1, "Base click power should deal one damage.")
	command.call("set_power", 2)
	_expect(int(command.call("get_damage")) == 3, "Click Power II should deal three damage.")
	_expect(int(command.call("get_strike_damage", false)) == 3, "Strikes use the shared click power.")
	_expect(int(command.call("get_strike_damage", true)) == 3, "Bosses take the same per-click damage.")
	_expect(int(command.call("get_gather_yield", "wood")) == 3, "Gathering uses the shared click power.")
	command.call("set_power", 99)
	_expect(int(command.call("get_damage")) == 8, "Click power should clamp to the maximum damage.")
	_expect(int(command.call("apply_strike")) == 8, "A strike should report the damage it dealt.")
	_expect(int(command.call("get_strike_hits")) == 1, "Strikes should be counted.")
	_expect(int(command.call("gather", "wood")) == 8, "Gathering wood should bank the click power.")
	_expect(int(command.call("get_gathered", "wood")) == 8, "Gathered totals should be tracked per resource.")
	_expect(int(command.call("get_gathered_total")) == 8, "Gathered totals should be tracked overall.")
	_expect(int(command.call("gather", "mithril")) == 0, "Unknown resources must never be gathered.")
	_expect(command.call("can_gather", "water"), "Water is a gatherable terrain resource.")


func _test_terrain_gather_click() -> void:
	var economy: Node = ECONOMY_SCRIPT.new() as Node
	root.add_child(economy)
	var overworld: Node2D = MAP_SCRIPT.new() as Node2D
	root.add_child(overworld)
	overworld.call("configure_economy", economy)
	await process_frame

	var nodes: Array = overworld.call("get_resource_nodes")
	_expect(not nodes.is_empty(), "The eastern valley should expose clickable terrain resources.")
	var eastern: bool = true
	var wood_count: int = 0
	for node_variant: Variant in nodes:
		var node: Node2D = node_variant as Node2D
		_expect(node != null, "Every terrain resource should be a Node2D.")
		if node.position.x < float(overworld.get("TILE_SIZE")) * 55.0:
			eastern = false
		if str(node.get("resource_type")) == "wood":
			wood_count += 1
	_expect(eastern, "Clickable terrain resources must live on the right-hand side of the level.")
	_expect(wood_count > 0, "The valley should expose at least one wood resource.")

	var target: Node2D = null
	for node_variant: Variant in nodes:
		var node: Node2D = node_variant as Node2D
		if str(node.get("resource_type")) == "stone":
			target = node
			break
	if target == null:
		for node_variant: Variant in nodes:
			target = node_variant as Node2D
			break
	_expect(target != null, "A terrain resource to click must exist.")
	var resource_type: String = str(target.get("resource_type"))
	var reserve_before: int = int(target.get("reserve"))
	var stone_before: int = int(economy.call("get_balance", resource_type))

	var gathered: int = int(overworld.call("gather_resource_at", target.position))
	_expect(gathered == 1, "A terrain click should gather one unit at base click power.")
	_expect(
		int(economy.call("get_balance", resource_type)) == stone_before + 1,
		"Gathered resources must be banked in the royal stores."
	)
	_expect(int(target.get("reserve")) == reserve_before - 1, "Gathering should spend the node's reserve.")

	# The same click with an upgraded Click Power should bank more per click.
	var command: RefCounted = CLICK_COMMAND_SCRIPT.new()
	command.call("set_power", 3)
	overworld.call("configure_click_command", command)
	var before_upgrade: int = int(economy.call("get_balance", resource_type))
	var upgraded_gather: int = int(overworld.call("gather_resource_at", target.position))
	_expect(upgraded_gather == 4, "Click Power III should gather four units per click.")
	_expect(
		int(economy.call("get_balance", resource_type)) == before_upgrade + 4,
		"Upgraded gathering should bank the full yield."
	)

	# A click on bare ground gathers nothing.
	var empty_gather: int = int(overworld.call("gather_resource_at", Vector2(-400.0, -400.0)))
	_expect(empty_gather == 0, "Clicking empty ground must not gather anything.")

	# Drain one node completely and confirm it stops giving.
	var depleted_node: Node2D = nodes[0] as Node2D
	var depleted_type: String = str(depleted_node.get("resource_type"))
	var depleted_before: int = int(economy.call("get_balance", depleted_type))
	var guard: int = 0
	while not bool(depleted_node.call("is_depleted")) and guard < 200:
		overworld.call("gather_resource_at", depleted_node.position)
		guard += 1
	_expect(bool(depleted_node.call("is_depleted")), "A resource node should eventually run dry.")
	var after_dry: int = int(overworld.call("gather_resource_at", depleted_node.position))
	_expect(after_dry == 0, "A depleted node must not keep yielding resources.")
	_expect(
		int(economy.call("get_balance", depleted_type)) > depleted_before,
		"Draining a node should still have banked its resources."
	)

	# The node-local event the HUD listens to must fire with the yield.
	var gathered_events: Array = []
	overworld.connect(
		"resource_gathered",
		func(resource_type_out: String, amount: int, _at: Vector2) -> void:
			gathered_events.append([resource_type_out, amount])
	)
	if nodes.size() > 1:
		var second: Node2D = nodes[1] as Node2D
		if not bool(second.call("is_depleted")):
			overworld.call("gather_resource_at", second.position)
			_expect(
				gathered_events.size() == 1,
				"A successful terrain click should announce the gathered resource."
			)

	overworld.queue_free()
	economy.queue_free()
	await process_frame


func _test_enemy_strike_click() -> void:
	var economy: Node = ECONOMY_SCRIPT.new() as Node
	root.add_child(economy)
	var overworld: Node2D = MAP_SCRIPT.new() as Node2D
	root.add_child(overworld)
	overworld.call("configure_economy", economy)
	await process_frame

	var command: RefCounted = CLICK_COMMAND_SCRIPT.new()
	var director: Node2D = WAVE_SCRIPT.new() as Node2D
	root.add_child(director)
	director.call("configure", overworld)
	director.connect("gold_earned", func(amount: int) -> void: economy.call("add_resource", "gold", amount))
	var targeting: Node2D = TARGETING_SCRIPT.new() as Node2D
	root.add_child(targeting)
	targeting.call("configure", director, command)
	targeting.connect("enemy_struck", Callable(self, "_on_enemy_struck"))

	_expect(
		int(director.call("get_active_enemy_count")) == 0,
		"No enemy should be live before a wave starts."
	)
	_expect(
		targeting.call("try_strike", Vector2(500.0, 500.0)).is_empty(),
		"Clicking empty field must not strike anything."
	)

	director.call("start_wave")
	await process_frame
	var live: Array = director.call("get_live_enemies")
	_expect(live.size() == 1, "Starting a wave should spawn the first live enemy.")
	var enemy: Node2D = live[0] as Node2D
	var target_position: Vector2 = enemy.global_position
	var health_before: int = int(enemy.get("health"))
	_expect(
		not targeting.call("find_enemy_at", target_position).is_empty(),
		"A click on the enemy's position should find it."
	)
	_expect(
		targeting.call("find_enemy_at", target_position + Vector2(0.0, 400.0)).is_empty(),
		"Clicking far from the enemy must not target it."
	)

	var hover: Dictionary = targeting.call("describe_hover", target_position)
	_expect(
		int(hover.get("health", 0)) == health_before,
		"The hover readout should show the enemy's current health."
	)

	var gold_before: int = int(economy.call("get_balance", "gold"))
	var first_strike: Dictionary = targeting.call("try_strike", target_position)
	_expect(int(first_strike.get("damage", 0)) == 1, "A base click should deal one damage.")
	_expect(
		int(enemy.get("health")) == health_before - 1,
		"Clicking an enemy must reduce its health."
	)

	# Upgrading Click Power makes the same click hit harder.
	command.call("set_power", 2)
	var second_strike: Dictionary = targeting.call("try_strike", target_position)
	_expect(int(second_strike.get("damage", 0)) == 3, "Click Power II should deal three damage.")
	_expect(
		int(enemy.get("health")) == health_before - 4,
		"Upgraded clicks must stack their damage on the enemy."
	)

	var guard: int = 0
	while bool(enemy.get("is_alive")) and guard < 30:
		targeting.call("try_strike", target_position)
		guard += 1
	_expect(guard < 30, "Enough clicks should kill the enemy.")
	_expect(
		int(director.call("get_active_enemy_count")) == 0,
		"A killed enemy must leave the live target list immediately."
	)
	_expect(
		targeting.call("try_strike", target_position).is_empty(),
		"Clicking where a dead enemy stood must do nothing."
	)
	_expect(not _struck_results.is_empty(), "Every clean strike should be announced to the HUD.")
	_expect(
		int(economy.call("get_balance", "gold")) == gold_before + 25,
		"A click kill must pay the enemy's gold reward through the wave director."
	)

	targeting.queue_free()
	director.queue_free()
	overworld.queue_free()
	economy.queue_free()
	await process_frame


func _on_enemy_struck(result: Dictionary) -> void:
	_struck_results.append(result)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	push_error(message)
	print("FAIL: %s" % message)
