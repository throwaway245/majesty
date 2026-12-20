extends Node2D

const OVERWORLD_MAP_SCRIPT: GDScript = preload("res://src/world/overworld_map.gd")
const HUD_SCRIPT: GDScript = preload("res://src/ui/ingame_hud.gd")
const WAVE_DIRECTOR_SCRIPT: GDScript = preload("res://src/game/wave_director.gd")
const KINGDOM_TRANSITION_SCRIPT: GDScript = preload("res://src/ui/kingdom_transition.gd")
const RESOURCE_LOGISTICS_SCRIPT: GDScript = preload("res://src/game/resource_logistics.gd")
const MAP_PIXEL_SIZE: Vector2 = Vector2(2048.0, 1536.0)
const START_ZOOM: float = 2.0
const MIN_ZOOM: float = 2.0
const MAX_ZOOM: float = 3.5
const PAN_SPEED: float = 620.0

var _camera: Camera2D


func _ready() -> void:
	# Keep MSAA enabled for geometric edges and use FXAA for the atlas sprites,
	# whose alpha-texture contours are not smoothed by MSAA alone.
	get_viewport().msaa_2d = Viewport.MSAA_4X
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA

	var overworld: Node2D = OVERWORLD_MAP_SCRIPT.new() as Node2D
	add_child(overworld)

	var resource_logistics: Node2D = RESOURCE_LOGISTICS_SCRIPT.new() as Node2D
	resource_logistics.name = "ResourceLogistics"
	add_child(resource_logistics)
	resource_logistics.call("configure", overworld)
	overworld.connect("building_placed", Callable(resource_logistics, "register_building"))
	overworld.connect("pipe_placed", Callable(resource_logistics, "on_pipe_placed"))
	var wave_director: Node2D = WAVE_DIRECTOR_SCRIPT.new() as Node2D
	wave_director.z_index = 9
	add_child(wave_director)

	var interface_layer: CanvasLayer = CanvasLayer.new()
	interface_layer.name = "InterfaceLayer"
	interface_layer.layer = 10
	add_child(interface_layer)
	var hud: Control = HUD_SCRIPT.new() as Control
	interface_layer.add_child(hud)
	hud.connect("building_selected", Callable(overworld, "set_selected_building"))
	overworld.connect("build_cursor_changed", Callable(hud, "set_map_build_cursor"))
	overworld.connect("building_placed", Callable(hud, "notify_building_placed"))
	overworld.connect("building_rejected", Callable(hud, "notify_placement_rejected"))
	resource_logistics.connect("resource_delivered", Callable(hud, "add_resource"))
	resource_logistics.connect("logistics_status_changed", Callable(hud, "notify_logistics_status"))
	hud.connect("start_wave_requested", Callable(wave_director, "start_wave"))
	hud.connect("kingdom_transition_requested", Callable(self, "_open_kingdom_transition"))
	wave_director.connect("gold_earned", Callable(hud, "award_gold"))
	wave_director.connect("wave_status_changed", Callable(hud, "set_wave_status"))
	wave_director.connect("wave_activity_changed", Callable(resource_logistics, "set_wave_active"))
	wave_director.call("configure", overworld)

	var transition_layer: CanvasLayer = CanvasLayer.new()
	transition_layer.name = "KingdomTransitionLayer"
	transition_layer.layer = 20
	add_child(transition_layer)
	var transition_screen: Control = KINGDOM_TRANSITION_SCRIPT.new() as Control
	transition_screen.name = "KingdomTransitionScreen"
	transition_screen.visible = false
	transition_layer.add_child(transition_screen)

	_camera = Camera2D.new()
	_camera.position = Vector2(1024.0, 768.0)
	_camera.zoom = Vector2(START_ZOOM, START_ZOOM)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 8.0
	add_child(_camera)
	_camera.make_current()


func _open_kingdom_transition() -> void:
	$KingdomTransitionLayer/KingdomTransitionScreen.show()


func _process(delta: float) -> void:
	var movement: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_A):
		movement.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		movement.x += 1.0
	if Input.is_key_pressed(KEY_W):
		movement.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		movement.y += 1.0
	if Input.is_key_pressed(KEY_LEFT):
		movement.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT):
		movement.x += 1.0
	if Input.is_key_pressed(KEY_UP):
		movement.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN):
		movement.y += 1.0

	if movement.length_squared() > 0.0:
		movement = movement.normalized()
		var world_speed: float = PAN_SPEED / _camera.zoom.x
		_camera.position += movement * world_speed * delta
		_clamp_camera_to_map()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(_camera.zoom.x * 1.15)
		elif mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(_camera.zoom.x / 1.15)
	elif event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo:
			if key_event.keycode == KEY_EQUAL or key_event.keycode == KEY_KP_ADD:
				_set_zoom(_camera.zoom.x * 1.15)
			elif key_event.keycode == KEY_MINUS or key_event.keycode == KEY_KP_SUBTRACT:
				_set_zoom(_camera.zoom.x / 1.15)


func _set_zoom(requested_zoom: float) -> void:
	var zoom_value: float = clampf(requested_zoom, MIN_ZOOM, MAX_ZOOM)
	_camera.zoom = Vector2(zoom_value, zoom_value)
	_clamp_camera_to_map()


func _clamp_camera_to_map() -> void:
	var half_view: Vector2 = get_viewport_rect().size / (2.0 * _camera.zoom.x)
	var minimum_x: float = half_view.x
	var maximum_x: float = MAP_PIXEL_SIZE.x - half_view.x
	var minimum_y: float = half_view.y
	var maximum_y: float = MAP_PIXEL_SIZE.y - half_view.y
	if minimum_x > maximum_x:
		_camera.position.x = MAP_PIXEL_SIZE.x * 0.5
	else:
		_camera.position.x = clampf(_camera.position.x, minimum_x, maximum_x)
	if minimum_y > maximum_y:
		_camera.position.y = MAP_PIXEL_SIZE.y * 0.5
	else:
		_camera.position.y = clampf(_camera.position.y, minimum_y, maximum_y)
