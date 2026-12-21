extends SceneTree

## Manual verification harness (not part of `check.sh`): boots the real game,
## drives real mouse clicks at a raider and at an eastern terrain resource, and
## saves screenshots to /tmp/shot/.

const OUT_DIR: String = "/tmp/shot/"
const WINDOW_SIZE: Vector2i = Vector2i(1600, 900)
const SAFE_SCREEN_RECT: Rect2 = Rect2(140.0, 150.0, 1100.0, 500.0)

var _main: Node
var _camera: Camera2D
var _overworld: Node
var _director: Node
var _economy: Node
var _hud: Control
var _targeting: Node


func _initialize() -> void:
	root.size = WINDOW_SIZE
	change_scene_to_file("res://main.tscn")
	call_deferred("_run")


func _wait_frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(OUT_DIR + name)
	print("captured ", name, " ", image.get_size())


func _to_logical(world_position: Vector2) -> Vector2:
	return root.get_canvas_transform() * world_position


func _to_window(world_position: Vector2) -> Vector2:
	return root.get_screen_transform() * _to_logical(world_position)


func _run() -> void:
	await _wait_frames(10)
	_main = current_scene
	for child: Node in _main.get_children():
		if child is Camera2D:
			_camera = child as Camera2D
	_camera.position_smoothing_enabled = false
	_overworld = _main.get_node("WorldCanvas/OverworldMap")
	_economy = _main.get_node("ResourceEconomy")
	_hud = _main.get_node("InterfaceLayer").get_child(0) as Control
	for child: Node in _main.get_node("WorldCanvas").get_children():
		if child.has_signal("wave_started") and child.has_method("get_live_enemies"):
			_director = child
		if child.has_method("try_strike"):
			_targeting = child
	await _wait_frames(15)

	await _gather_sequence()
	await _strike_sequence()
	await _upgraded_sequence()
	print("final resources: ", _economy.call("get_snapshot"))
	print("done")
	quit()


func _gather_sequence() -> void:
	_camera.position = Vector2(1040.0, 792.0)
	await _wait_frames(4)
	var node: Node2D = _pick_screen_node(_overworld.call("get_resource_nodes"))
	if node == null:
		print("no gather node in view")
		return
	var window_point: Vector2 = _to_window(node.global_position)
	print("gather target ", node.name, " type=", str(node.get("resource_type")), " window=", window_point)
	_aim(window_point)
	await _wait_frames(4)
	await _capture("hover_resource.png")
	var before: Dictionary = _economy.call("get_snapshot")
	for click_index: int in 3:
		await _click(window_point)
		await _wait_frames(1)
	print("gather ", before, " -> ", _economy.call("get_snapshot"))
	await _wait_frames(1)
	await _capture("gather_clicked.png")


func _strike_sequence() -> void:
	Engine.time_scale = 1.0
	_director.call("start_wave")
	_camera.position = Vector2(760.0, 700.0)
	await _wait_frames(8)
	# Software rendering runs at ~1 fps here, so raiders walk out from under the
	# cursor between frames. Freeze the sim while aiming.
	Engine.time_scale = 0.0
	await _wait_frames(1)
	var enemy: Node2D = _pick_enemy()
	if enemy == null:
		print("no enemy in view")
		Engine.time_scale = 1.0
		return
	var window_point: Vector2 = _to_window(enemy.global_position)
	print("strike target health=", enemy.get("health"), " window=", window_point)
	_aim(window_point)
	await _wait_frames(4)
	await _capture("hover_enemy.png")
	var health_before: int = int(enemy.get("health"))
	for click_index: int in 2:
		if not is_instance_valid(enemy) or not bool(enemy.get("is_alive")):
			break
		await _click(window_point)
		await _wait_frames(1)
	if is_instance_valid(enemy):
		print("enemy health ", health_before, " -> ", int(enemy.get("health")))
	await _capture("strike_clicked.png")
	Engine.time_scale = 1.0


func _upgraded_sequence() -> void:
	_hud.call("_buy_click_upgrade")
	Engine.time_scale = 0.0
	await _wait_frames(2)
	var enemy: Node2D = _pick_enemy()
	if enemy != null:
		var window_point: Vector2 = _to_window(enemy.global_position)
		var health_before: int = int(enemy.get("health"))
		await _click(window_point)
		await _wait_frames(2)
		print(
			"upgraded strike ", health_before, " -> ",
			int(enemy.get("health")) if is_instance_valid(enemy) else 0
		)
	Engine.time_scale = 1.0
	# Walk the camera to the valley and gather with the upgraded tool.
	_camera.position = Vector2(1040.0, 792.0)
	Engine.time_scale = 0.0
	await _wait_frames(4)
	var node: Node2D = _pick_screen_node(_overworld.call("get_resource_nodes"))
	if node != null:
		var before: Dictionary = _economy.call("get_snapshot")
		await _click(_to_window(node.global_position))
		await _wait_frames(2)
		print("upgraded gather ", before, " -> ", _economy.call("get_snapshot"))
	await _capture("upgraded_clicks.png")
	Engine.time_scale = 1.0


func _pick_enemy() -> Node2D:
	var best: Node2D = null
	var best_distance: float = INF
	var screen_center: Vector2 = root.get_visible_rect().size * 0.5
	for enemy_variant: Variant in _director.call("get_live_enemies"):
		var enemy: Node2D = enemy_variant as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var logical: Vector2 = _to_logical(enemy.global_position)
		if not SAFE_SCREEN_RECT.has_point(logical):
			continue
		var distance: float = logical.distance_to(screen_center)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


func _pick_screen_node(nodes: Array) -> Node2D:
	var best: Node2D = null
	var best_distance: float = INF
	var screen_center: Vector2 = root.get_visible_rect().size * 0.5
	for node_variant: Variant in nodes:
		var node: Node2D = node_variant as Node2D
		if bool(node.call("is_depleted")) and not bool(node.get("respawns")):
			continue
		var logical: Vector2 = _to_logical(node.global_position)
		if not SAFE_SCREEN_RECT.has_point(logical):
			continue
		var distance: float = logical.distance_to(screen_center)
		if distance < best_distance:
			best_distance = distance
			best = node
	return best


func _aim(window_position: Vector2) -> void:
	Input.warp_mouse(window_position)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = window_position
	motion.global_position = window_position
	Input.parse_input_event(motion)


func _click(window_position: Vector2) -> void:
	_aim(window_position)
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = window_position
	press.global_position = window_position
	Input.parse_input_event(press)
	await process_frame
	var release: InputEventMouseButton = InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = window_position
	release.global_position = window_position
	Input.parse_input_event(release)
	await process_frame
