extends Node2D

const OVERWORLD_MAP_SCRIPT: GDScript = preload("res://src/world/overworld_map.gd")
const HUD_SCRIPT: GDScript = preload("res://src/ui/ingame_hud.gd")
const WAVE_DIRECTOR_SCRIPT: GDScript = preload("res://src/game/wave_director.gd")
const KINGDOM_TRANSITION_SCRIPT: GDScript = preload("res://src/ui/kingdom_transition.gd")
const TRADE_PANEL_SCRIPT: GDScript = preload("res://src/ui/trade_panel.gd")
const RESOURCE_LOGISTICS_SCRIPT: GDScript = preload("res://src/game/resource_logistics.gd")
const RESOURCE_ECONOMY_SCRIPT: GDScript = preload("res://src/game/resource_economy.gd")
const CLICK_COMMAND_SCRIPT: GDScript = preload("res://src/game/click_command.gd")
const ENEMY_TARGETING_SCRIPT: GDScript = preload("res://src/game/enemy_targeting.gd")
const EDGE_AA_SHADER: Shader = preload("res://src/render/edge_aa_2d.gdshader")
const GAME_UI_THEME: Theme = preload("res://assets/fonts/ui_theme.tres")
const MAP_PIXEL_SIZE: Vector2 = Vector2(2048.0, 1536.0)
const BASE_VIEWPORT_SIZE: Vector2 = Vector2(1280.0, 720.0)
const START_ZOOM: float = 2.0
const MIN_ZOOM: float = 2.0
const MAX_ZOOM: float = 3.5
const PAN_SPEED: float = 620.0

var _camera: Camera2D
var _user_zoom: float = START_ZOOM
var _hud: Control
var _transition_screen: Control
var _wave_director: Node2D
var _overworld: Node2D
var _resource_economy: Node
var _trade_panel: Control
var _pending_trade_payout: Dictionary = {}
var _pending_trade_terms: Dictionary = {}
var _caravan_in_transit: bool = false
var _kingdom_number: int = 1
var _prestige_unlocked: bool = false
var _hearts_lost: int = 0
var _click_command: RefCounted
var _enemy_targeting: Node2D
var _canvas: Node2D


func _ready() -> void:
	# Godot's built-in FXAA is a 3D post-process; atlas-based 2D sprites need
	# their own edge-aware screen pass. Keep MSAA for geometric 2D primitives.
	get_viewport().msaa_2d = Viewport.MSAA_4X
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED

	_resource_economy = RESOURCE_ECONOMY_SCRIPT.new() as Node
	_resource_economy.name = "ResourceEconomy"
	add_child(_resource_economy)

	# Workspace for world content so the camera transform affects children.
	_canvas = Node2D.new()
	_canvas.name = "WorldCanvas"
	add_child(_canvas)

	_click_command = CLICK_COMMAND_SCRIPT.new()
	_click_command.call("set_power", 0)

	_overworld = OVERWORLD_MAP_SCRIPT.new() as Node2D
	_overworld.name = "OverworldMap"
	_canvas.add_child(_overworld)
	_overworld.call("configure_economy", _resource_economy)
	_overworld.call("configure_click_command", _click_command)

	var resource_logistics: Node2D = RESOURCE_LOGISTICS_SCRIPT.new() as Node2D
	resource_logistics.name = "ResourceLogistics"
	add_child(resource_logistics)
	resource_logistics.call("configure", _overworld)
	_overworld.connect("building_placed", Callable(resource_logistics, "register_building"))
	_overworld.connect("building_destroyed", Callable(resource_logistics, "unregister_building"))
	_overworld.connect("pipe_placed", Callable(resource_logistics, "on_pipe_placed"))
	_overworld.connect("pipe_destroyed", Callable(resource_logistics, "on_pipe_destroyed"))
	_overworld.connect("trade_wagon_home", Callable(self, "_on_trade_wagon_home"))
	_wave_director = WAVE_DIRECTOR_SCRIPT.new() as Node2D
	_wave_director.z_index = 9
	_canvas.add_child(_wave_director)
	# Player-built Watchtowers join the defense the moment they are placed,
	# and leave it the moment they are demolished.
	_overworld.connect("defense_tower_placed", Callable(_wave_director, "add_defense_tower"))
	_overworld.connect("defense_tower_removed", Callable(_wave_director, "remove_defense_tower"))

	_enemy_targeting = ENEMY_TARGETING_SCRIPT.new() as Node2D
	_enemy_targeting.name = "ClickTargeting"
	_enemy_targeting.z_index = 10
	_canvas.add_child(_enemy_targeting)
	_enemy_targeting.call("configure", _wave_director, _click_command)
	_overworld.call("configure_enemy_targeting", _enemy_targeting)
	_wave_director.connect("wave_started", Callable(self, "_on_wave_started_for_targeting"))

	var interface_layer: CanvasLayer = CanvasLayer.new()
	interface_layer.name = "InterfaceLayer"
	interface_layer.layer = 10
	add_child(interface_layer)
	_hud = HUD_SCRIPT.new() as Control
	_hud.theme = GAME_UI_THEME
	interface_layer.add_child(_hud)
	_hud.connect("building_selected", Callable(_overworld, "set_selected_building"))
	_overworld.connect("build_cursor_changed", Callable(_hud, "set_map_build_cursor"))
	_overworld.connect("building_placed", Callable(_hud, "notify_building_placed"))
	_overworld.connect("building_destroyed", Callable(_hud, "notify_building_destroyed"))
	_overworld.connect("building_rejected", Callable(_hud, "notify_placement_rejected"))
	_overworld.connect("resource_gathered", Callable(self, "_on_resource_gathered"))
	_overworld.connect("resource_hover_changed", Callable(_hud, "set_resource_hover"))
	resource_logistics.connect("resource_delivered", Callable(_resource_economy, "add_resource"))
	resource_logistics.connect("logistics_status_changed", Callable(_hud, "notify_logistics_status"))
	_resource_economy.connect("resources_changed", Callable(_hud, "set_resource_snapshot"))
	_hud.call("set_resource_snapshot", _resource_economy.call("get_snapshot"))
	_hud.connect("start_wave_requested", Callable(self, "_on_start_wave_requested"))
	_hud.connect("kingdom_transition_requested", Callable(self, "_open_kingdom_transition"))
	_hud.connect("resource_spend_requested", Callable(_resource_economy, "spend"))
	_hud.connect("click_power_changed", Callable(self, "_on_click_power_changed"))
	_hud.connect("menu_requested", Callable(self, "_on_menu_requested"))
	_wave_director.connect("gold_earned", Callable(self, "_on_gold_earned"))
	_wave_director.connect("wave_status_changed", Callable(_hud, "set_wave_status"))
	_wave_director.connect("wave_activity_changed", Callable(resource_logistics, "set_wave_active"))
	_wave_director.connect("castle_hearts_changed", Callable(_overworld, "set_castle_hearts"))
	_wave_director.connect("boss_defeated", Callable(self, "_on_boss_defeated"))
	_wave_director.connect("wave_started", Callable(self, "_on_wave_started"))
	_wave_director.connect("wave_ended", Callable(self, "_on_wave_ended"))
	_wave_director.call("configure", _overworld)
	_restore_pending_save()
	_add_2d_edge_aa_layer()

	var transition_layer: CanvasLayer = CanvasLayer.new()
	transition_layer.name = "KingdomTransitionLayer"
	transition_layer.layer = 20
	add_child(transition_layer)
	_transition_screen = KINGDOM_TRANSITION_SCRIPT.new() as Control
	_transition_screen.theme = GAME_UI_THEME
	_transition_screen.name = "KingdomTransitionScreen"
	_transition_screen.visible = false
	transition_layer.add_child(_transition_screen)
	_transition_screen.connect("voyage_requested", Callable(self, "_on_voyage_requested"))

	var trade_layer: CanvasLayer = CanvasLayer.new()
	trade_layer.name = "TradeOfferLayer"
	trade_layer.layer = 30
	add_child(trade_layer)
	_trade_panel = TRADE_PANEL_SCRIPT.new() as Control
	_trade_panel.theme = GAME_UI_THEME
	_trade_panel.name = "FarAwayKingdomTradeOffer"
	_trade_panel.call("configure", _resource_economy)
	trade_layer.add_child(_trade_panel)
	_trade_panel.connect("depart_requested", Callable(self, "_on_trade_depart_requested"))
	_trade_panel.connect("skip_requested", Callable(self, "_on_trade_skip_requested"))

	_camera = Camera2D.new()
	_camera.position = Vector2(1024.0, 768.0)
	_camera.zoom = Vector2(START_ZOOM, START_ZOOM)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 8.0
	add_child(_camera)
	_camera.make_current()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_apply_resolution_aware_zoom()


func _add_2d_edge_aa_layer() -> void:
	var aa_layer: CanvasLayer = CanvasLayer.new()
	aa_layer.name = "EdgeAware2DAntialiasing"
	aa_layer.layer = 5
	add_child(aa_layer)
	var screen_copy: BackBufferCopy = BackBufferCopy.new()
	screen_copy.name = "WorldBackBufferCopy"
	screen_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	aa_layer.add_child(screen_copy)

	var aa_overlay: ColorRect = ColorRect.new()
	aa_overlay.name = "EdgeAwarePass"
	aa_overlay.color = Color.WHITE
	aa_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aa_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var aa_material: ShaderMaterial = ShaderMaterial.new()
	aa_material.shader = EDGE_AA_SHADER
	aa_overlay.material = aa_material
	aa_layer.add_child(aa_overlay)


func _open_kingdom_transition() -> void:
	if not _prestige_unlocked:
		_hud.call("notify_progression_locked")
		return
	_transition_screen.call("set_hearts_lost", _hearts_lost)
	_transition_screen.show()


func _on_boss_defeated(hearts_lost: int) -> void:
	_prestige_unlocked = true
	_hearts_lost = hearts_lost
	_hud.call("set_progression_unlocked", true)
	_persist_run()


func build_save_snapshot() -> Dictionary:
	var wave_number: int = int(_wave_director.call("get_next_wave_number"))
	return {
		"kingdom": _kingdom_number,
		"wave": wave_number,
		"wave_total": int(_wave_director.call("get_total_waves")),
		"hearts": _wave_director.call("get_hearts"),
		"resources": _resource_economy.call("get_snapshot"),
		"state": "in_progress",
	}


func _persist_run() -> void:
	var session: Node = _get_session()
	if session == null:
		return
	var snapshot: Dictionary = build_save_snapshot()
	session.call("record_run", snapshot)
	session.call("autosave", snapshot)
	if _kingdom_number <= 1 and int(snapshot.get("wave", 0)) <= 1:
		return
	session.call("save_to_slot", snapshot)


func _autosave() -> void:
	var session: Node = _get_session()
	if session == null:
		return
	var snapshot: Dictionary = build_save_snapshot()
	session.call("record_run", snapshot)
	session.call("autosave", snapshot)


func _get_session() -> Node:
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("Session")


## Restores the kingdom handed over by the main menu, if any.
func _restore_pending_save() -> void:
	var session: Node = _get_session()
	if session == null:
		return
	var document: Dictionary = session.call("take_pending_document") as Dictionary
	if document.is_empty():
		return
	_kingdom_number = maxi(1, int(document.get("kingdom", 1)))
	var saved_wave: int = maxi(0, int(document.get("wave", 0)))
	if _kingdom_number > 1:
		_wave_director.call("begin_next_kingdom", _kingdom_number)
	elif saved_wave > 1:
		# Resume mid-kingdom: the director keeps counting from the saved wave.
		_wave_director.call("restore_progress", _kingdom_number, saved_wave, int(document.get("hearts", 3)))
	var resources: Dictionary = document.get("resources", {}) as Dictionary
	for resource_variant: Variant in resources.keys():
		var resource_type: String = str(resource_variant)
		var saved_amount: int = maxi(0, int(resources[resource_variant]))
		var current_amount: int = int(_resource_economy.call("get_balance", resource_type))
		var delta: int = saved_amount - current_amount
		if delta > 0:
			_resource_economy.call("add_resource", resource_type, delta)
		elif delta < 0:
			_resource_economy.call("spend", {resource_type: -delta})
	var session_ref: Node = session
	session_ref.set("active_slot_id", str(document.get("slot", session_ref.get("active_slot_id"))))
	if _hud != null:
		_hud.call("notify_kingdom_restored", _kingdom_number, saved_wave)


func _on_menu_requested() -> void:
	var session: Node = _get_session()
	if session == null:
		return
	var snapshot: Dictionary = build_save_snapshot()
	session.call("record_run", snapshot)
	session.call("autosave", snapshot)
	if _kingdom_number > 1 or int(snapshot.get("wave", 0)) > 1:
		session.call("save_to_slot", snapshot)
	session.call("open_main_menu")


func _on_gold_earned(amount: int) -> void:
	_resource_economy.call("add_resource", "gold", amount)


func _on_start_wave_requested() -> void:
	if _caravan_in_transit:
		_hud.call("notify_caravan_busy")
		return
	var next_wave: int = int(_wave_director.call("get_next_wave_number"))
	var is_retry: bool = bool(_wave_director.call("is_retry_wave"))
	_trade_panel.call("open_for_wave", next_wave, int(_wave_director.call("get_total_waves")), is_retry)


func _on_trade_depart_requested(payout: Dictionary, terms: Dictionary) -> void:
	if _caravan_in_transit:
		return
	_pending_trade_payout = payout.duplicate()
	_pending_trade_terms = terms.duplicate()
	_caravan_in_transit = true
	_overworld.call("dispatch_trade_wagon")
	_wave_director.call("start_wave")


func _on_trade_skip_requested() -> void:
	if _caravan_in_transit:
		return
	_wave_director.call("start_wave")


func _on_wave_started(wave_number: int) -> void:
	if _caravan_in_transit:
		_hud.call("notify_trade_departed", wave_number, _pending_trade_terms)


func _on_wave_started_for_targeting(_wave_number: int) -> void:
	_hud.call("notify_wave_started_for_clicks")


func _on_click_power_changed(level: int) -> void:
	if _click_command == null:
		return
	_click_command.call("set_power", level)


func _on_resource_gathered(resource_type: String, amount: int, at: Vector2) -> void:
	_hud.call("notify_resource_gathered", resource_type, amount, at)


## A left click in the world is either a strike (on an enemy) or a gather (on a
## terrain resource). Build placement is handled by the overworld itself and
## runs on its own `_unhandled_input`, so this only ever sees "free" clicks.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if _handle_world_click(get_global_mouse_position()):
				get_viewport().set_input_as_handled()
				return
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(_user_zoom * 1.15)
		elif mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(_user_zoom / 1.15)
	elif event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo:
			if key_event.keycode == KEY_EQUAL or key_event.keycode == KEY_KP_ADD:
				_set_zoom(_user_zoom * 1.15)
			elif key_event.keycode == KEY_MINUS or key_event.keycode == KEY_KP_SUBTRACT:
				_set_zoom(_user_zoom / 1.15)


## Returns true when the click was consumed by a strike or a gather.
func _handle_world_click(world_position: Vector2) -> bool:
	if _enemy_targeting != null:
		var strike: Dictionary = _enemy_targeting.call("try_strike", world_position) as Dictionary
		if not strike.is_empty():
			_hud.call("notify_enemy_struck", strike)
			return true
	if _overworld != null:
		var gathered: int = int(_overworld.call("gather_resource_at", world_position))
		if gathered > 0:
			return true
	return false


func _on_wave_ended(_wave_number: int, _cleared: bool) -> void:
	_autosave()
	if _caravan_in_transit:
		_overworld.call("return_trade_wagon")


func _on_trade_wagon_home() -> void:
	if not _caravan_in_transit:
		return
	for resource_variant: Variant in _pending_trade_payout.keys():
		_resource_economy.call(
			"add_resource", str(resource_variant), int(_pending_trade_payout[resource_variant])
		)
	_hud.call("notify_trade_returned", _pending_trade_payout, _pending_trade_terms)
	_pending_trade_payout.clear()
	_pending_trade_terms.clear()
	_caravan_in_transit = false


func _on_voyage_requested() -> void:
	if _caravan_in_transit:
		_hud.call("notify_caravan_busy")
		return
	_kingdom_number += 1
	_autosave()
	_prestige_unlocked = false
	_hearts_lost = 0
	_wave_director.call("begin_next_kingdom", _kingdom_number)
	_hud.call("set_progression_unlocked", false)
	_hud.call("notify_kingdom_started", _kingdom_number)


func _process(delta: float) -> void:
	_refresh_enemy_hover()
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
		var world_speed: float = PAN_SPEED / _user_zoom
		_camera.position += movement * world_speed * delta
		_clamp_camera_to_map()


func _on_viewport_size_changed() -> void:
	_apply_resolution_aware_zoom()


func _apply_resolution_aware_zoom() -> void:
	if _camera == null:
		return
	# canvas_items + expand keeps the scene at native output resolution but
	# extends the logical viewport on the non-16:9 axis. Zoom by that extension
	# so wider/taller windows crop the 16:9 world framing instead of revealing more.
	var viewport_size: Vector2 = get_viewport_rect().size
	var aspect_crop_scale: float = maxf(
		viewport_size.x / BASE_VIEWPORT_SIZE.x,
		viewport_size.y / BASE_VIEWPORT_SIZE.y
	)
	var effective_zoom: float = _user_zoom * aspect_crop_scale
	_camera.zoom = Vector2(effective_zoom, effective_zoom)
	_clamp_camera_to_map()


func _set_zoom(requested_zoom: float) -> void:
	_user_zoom = clampf(requested_zoom, MIN_ZOOM, MAX_ZOOM)
	_apply_resolution_aware_zoom()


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


## Feeds the HUD's enemy reticle with whatever is under the cursor.
func _refresh_enemy_hover() -> void:
	if _enemy_targeting == null or _hud == null:
		return
	var viewport_position: Vector2 = get_viewport().get_mouse_position()
	var payload: Dictionary = {}
	if Rect2(Vector2.ZERO, get_viewport_rect().size).has_point(viewport_position):
		payload = _enemy_targeting.call("describe_hover", get_global_mouse_position()) as Dictionary
		if not payload.is_empty():
			var canvas_transform: Transform2D = get_viewport().get_canvas_transform()
			payload["screen_center"] = canvas_transform * (payload["position"] as Vector2)
			payload["screen_radius"] = float(payload["radius"]) * maxf(0.001, canvas_transform.get_scale().x)
			var damage: int = 1
			if _click_command != null:
				damage = int(_click_command.call("get_strike_damage", bool(payload.get("is_boss", false))))
			payload["caption"] = "Click to strike  ·  -%d HP  ·  %d / %d" % [
				damage, int(payload.get("health", 0)), int(payload.get("max_health", 1)),
			]
	_hud.call("set_enemy_hover", payload)
