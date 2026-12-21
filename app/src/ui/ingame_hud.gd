extends Control

signal building_selected(building_name: String, atlas_tile_id: int)
signal start_wave_requested
signal kingdom_transition_requested
signal resource_spend_requested(costs: Dictionary)
## Fired whenever the "Click Power" upgrade changes the Keeper's click damage.
signal click_power_changed(level: int)
## Asked for when the player wants to leave the kingdom for the main menu.
signal menu_requested

const DESIGN_SIZE: Vector2 = Vector2(1568.0, 882.0)
const ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-transparent.png"
# Our own 16x16 pipe sheet (cap, straight, elbow, cross, tee) used for the
# resource-pipe overlay on the map and for the Pipe tool button's icon.
const PIPE_TILES_PATH: String = "res://assets/pipes/pipe_tiles.png"
const PIPE_ICON_REGION: Rect2 = Rect2(32.0, 0.0, 16.0, 16.0)
const LORA_HEADING_FONT: Font = preload("res://assets/fonts/Lora-SemiBold.ttf")
const CLICK_RETICLE_SCRIPT: GDScript = preload("res://src/ui/click_reticle.gd")
# Tile-hover marker: the four corner brackets live in the outlined 1-bit atlas
# (18px cells), cell col 25, row 14. The sprite also carries a centre dot which
# the hover marker does not want, so only its four 6x6 corner brackets are cut
# out; each one is drawn as its own TextureRect arm, pushed outward from the
# tile edge so the corners frame the tile instead of hugging it.
const HOVER_MARKER_ATLAS_PATH: String = (
	"res://assets/kenney-1bit-pack/Tilesheet/colored-outlined-18.png"
)
const HOVER_MARKER_STEP: int = 18
const HOVER_MARKER_COLUMN: int = 25
const HOVER_MARKER_ROW: int = 14
# Sub-rects of the 18x18 cell, cut tightly around each bracket arm: the centre
# dot at (7..10, 7..10) and its outline fall outside every one of these.
const HOVER_MARKER_CORNER_REGIONS: Array[Rect2] = [
	Rect2(2, 2, 5, 5),    # top-left bracket
	Rect2(11, 2, 5, 5),   # top-right bracket
	Rect2(2, 11, 5, 5),   # bottom-left bracket
	Rect2(11, 11, 5, 5),  # bottom-right bracket
]
# How far the bracket arms sit outside the tile edge, as a fraction of the
# tile's side. Kept tiny so the brackets sit right on the tile's corners.
const HOVER_MARKER_SPREAD: float = 0.10
const COLOR_RETICLE_STRIKE: Color = Color("#e8726c")
const COLOR_RETICLE_GATHER: Color = Color("#c2a66d")
const FLOATING_TEXT_LIFETIME: float = 0.85
const FLOATING_TEXT_RISE: float = 38.0
const ATLAS_STEP: int = 17
const CELL_SIZE: int = 16
const ATLAS_COLUMNS: int = 49
const PANEL: Color = Color("#17161d")
const PANEL_DEEP: Color = Color("#111116")
const BORDER: Color = Color("#403c48")
const GOLD: Color = Color("#c2a66d")
const TEXT: Color = Color("#e9e3d8")
const MUTED: Color = Color("#b8b1b4")
const RED: Color = Color("#853f47")
const BLUE: Color = Color("#65b8db")
const GREEN: Color = Color("#90b984")

const HOTBAR: Array[Dictionary] = [
	{"name": "Hut", "cost": "15 wood", "icon": 1030, "tile": 1030, "key": "1"},
	{"name": "Lumber Camp", "cost": "20 wood", "icon": 49, "tile": 1029, "key": "2"},
	{"name": "Quarry", "cost": "25 wood", "icon": 103, "tile": 1032, "key": "3"},
	{"name": "Farm", "cost": "30 wood", "icon": 915, "tile": 1031, "key": "4"},
	{"name": "Well", "cost": "20 stone", "icon": 690, "tile": 1033, "key": "5"},
	{"name": "Pipe", "cost": "Connect segments", "icon": 659, "tile": 659, "key": "6"},
	{"name": "Watchtower", "cost": "100 wood", "icon": 933, "tile": 933, "key": "7"},
	{"name": "Demolish", "cost": "Refund on destroy", "icon": 789, "tile": 789, "key": "8"},
]

var _atlas: Texture2D
var _gold: int = 12800
var _resource_values: Dictionary = {
	"wood": 486, "stone": 302, "food": 1200, "iron": 0, "gold": 12800, "water": 0
}
var _progression_unlocked: bool = false
var _resource_labels: Dictionary = {}
var _workers: String = "28 / 32"
var _wave_status: String = "Ready for the next wave"
var _wave_button: Button
var _gold_label: Label
var _selected_status: Label
var _objective_label: Label
var _objective_bar: ProgressBar
var _upgrade_button: Button
var _upgrade_level_label: Label
var _speed_button: Button
var _speed_index: int = 1
var _cursor_layer: Control
var _cursor_markers: Array[TextureRect] = []
var _cursor_preview: TextureRect
var _upgrade_level: int = 0
var _upgrade_cost: int = 50
var _tutorial_collapsed: bool = false
var _click_reticle: Control
var _floating_layer: Control
var _floating_labels: Array[Dictionary] = []
var _last_gather_caption: String = ""
var _resource_hover: Dictionary = {}
var _enemy_hover: Dictionary = {}


func _ready() -> void:
	_atlas = load(ATLAS_PATH) as Texture2D
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_create_cursor_overlay()
	_create_click_reticle()
	_create_top_hud()
	_create_left_navigation()
	_create_upgrade_panel()
	_create_tutorial_panel()
	_create_bottom_bar()
	_refresh_resource_labels()
	queue_redraw()


func _draw() -> void:
	# Keep custom-drawn UI geometry proportional and crop the 16:9 composition
	# on non-16:9 screens, matching the world-camera framing policy.
	var ui_scale: float = maxf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var draw_offset: Vector2 = (size - DESIGN_SIZE * ui_scale) * 0.5
	draw_set_transform(draw_offset, 0.0, Vector2(ui_scale, ui_scale))
	_draw_compass_medallion()
	_draw_mini_map()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_compass_medallion() -> void:
	var center: Vector2 = Vector2(783.0, 64.0)
	draw_circle(center, 68.0, Color("#252433"))
	draw_arc(center, 62.0, 0.0, TAU, 64, GOLD, 3.0, false)
	draw_arc(center, 53.0, 0.0, TAU, 64, Color("#6f6477"), 2.0, false)
	draw_circle(center, 46.0, Color("#dfb987"))
	draw_circle(center, 41.0, Color("#e9c99d"))
	# Four tiny compass points echo the ship-wheel medallion in the reference.
	for i: int in range(8):
		var angle: float = float(i) * TAU / 8.0
		var inner: Vector2 = center + Vector2(cos(angle), sin(angle)) * 57.0
		var outer: Vector2 = center + Vector2(cos(angle), sin(angle)) * 76.0
		draw_line(inner, outer, Color("#51475c"), 5.0, false)
		draw_line(inner, outer, GOLD, 1.0, false)


func _draw_mini_map() -> void:
	var r: Rect2 = Rect2(1301.0, 187.0, 230.0, 100.0)
	draw_rect(r, Color("#080b10"))
	draw_rect(Rect2(r.position + Vector2(4, 4), r.size - Vector2(8, 8)), Color("#1c2227"))
	# Little shore/river preview, composed only from crisp vector blocks.
	draw_rect(Rect2(1315, 203, 53, 69), Color("#35afd4"))
	draw_rect(Rect2(1320, 207, 39, 62), Color("#46c3df"))
	draw_rect(Rect2(1375, 198, 105, 76), Color("#34323a"))
	draw_rect(Rect2(1384, 205, 82, 62), Color("#3d3c42"))
	draw_rect(Rect2(1372, 261, 118, 8), Color("#dfcbb3"))
	draw_rect(Rect2(1473, 211, 28, 57), Color("#8e5947"))
	draw_rect(Rect2(1480, 216, 18, 44), Color("#ad7256"))
	draw_rect(Rect2(1398, 222, 8, 8), Color("#dcad43"))
	draw_rect(Rect2(1420, 233, 7, 7), Color("#d77a42"))
	draw_rect(Rect2(1434, 214, 6, 6), Color("#96b77b"))
	draw_rect(Rect2(1449, 243, 7, 7), Color("#c98eb2"))
	draw_rect(Rect2(1387, 240, 6, 6), Color("#eee5d6"))


func _create_cursor_overlay() -> void:
	_cursor_layer = Control.new()
	_cursor_layer.name = "TileHoverOverlay"
	_cursor_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cursor_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_layer.z_index = 100
	add_child(_cursor_layer)
	# The hovered tile is bracketed with the pack's own outlined corner
	# brackets: four separate arms cut out of one atlas cell, so the tile reads
	# as framed by pixel art from the same sheet as the map beneath it.
	var marker_atlas: Texture2D = load(HOVER_MARKER_ATLAS_PATH) as Texture2D
	for corner_index: int in range(HOVER_MARKER_CORNER_REGIONS.size()):
		var region: Rect2 = HOVER_MARKER_CORNER_REGIONS[corner_index]
		var arm_texture: AtlasTexture = AtlasTexture.new()
		arm_texture.atlas = marker_atlas
		arm_texture.region = Rect2(
			float(HOVER_MARKER_COLUMN * HOVER_MARKER_STEP) + region.position.x,
			float(HOVER_MARKER_ROW * HOVER_MARKER_STEP) + region.position.y,
			region.size.x,
			region.size.y
		)
		var arm: TextureRect = TextureRect.new()
		arm.name = "TileHoverCorner%d" % corner_index
		arm.texture = arm_texture
		arm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		arm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		arm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arm.visible = false
		# The building ghost is added after the corners, so lift them above it;
		# they are the tile marker and must stay readable through the ghost.
		arm.z_index = 1
		_cursor_layer.add_child(arm)
		_cursor_markers.append(arm)
	_cursor_preview = TextureRect.new()
	_cursor_preview.name = "BuildingGhost"
	_cursor_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cursor_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cursor_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cursor_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_preview.modulate = Color(1, 1, 1, 0.65)
	_cursor_preview.visible = false
	_cursor_layer.add_child(_cursor_preview)


func set_map_build_cursor(outline_rect: Rect2, preview_rect: Rect2, is_valid: bool, atlas_tile_id: int, has_preview: bool) -> void:
	if outline_rect.size == Vector2.ZERO:
		for arm: TextureRect in _cursor_markers:
			arm.visible = false
		_cursor_preview.visible = false
		return
	# White brackets read as a neutral frame on every terrain; an illegal tile
	# tints them red instead.
	_place_hover_corners(outline_rect, Color(1.0, 1.0, 1.0, 1.0) if is_valid else Color("#ff8f88"))
	if has_preview:
		_cursor_preview.texture = _outlined_atlas_texture(atlas_tile_id)
		_cursor_preview.position = preview_rect.position
		_cursor_preview.size = preview_rect.size
		_cursor_preview.modulate = Color(1, 1, 1, 0.65) if is_valid else Color(1, 0.42, 0.42, 0.72)
		_cursor_preview.visible = true
	else:
		_cursor_preview.visible = false


## Frames the hovered tile with its four outlined corner brackets, inset by
## HOVER_MARKER_SPREAD so the arms sit right on the tile's corners.
func _place_hover_corners(outline_rect: Rect2, color: Color) -> void:
	var side: float = maxf(outline_rect.size.x, outline_rect.size.y)
	# The bracket cell is 6 of the atlas cell's 18 pixels; draw each arm a
	# little over a third of the tile so the outline stays crisp.
	var arm_size: float = maxf(6.0, roundf(side * 0.36))
	var spread: float = roundf(side * HOVER_MARKER_SPREAD)
	var left: float = outline_rect.position.x - spread
	var top: float = outline_rect.position.y - spread
	var right: float = outline_rect.end.x + spread - arm_size
	var bottom: float = outline_rect.end.y + spread - arm_size
	var arm_positions: Array[Vector2] = [
		Vector2(left, top),
		Vector2(right, top),
		Vector2(left, bottom),
		Vector2(right, bottom),
	]
	for i: int in range(_cursor_markers.size()):
		var arm: TextureRect = _cursor_markers[i]
		arm.position = arm_positions[i]
		arm.size = Vector2(arm_size, arm_size)
		arm.modulate = color
		arm.visible = true


func _create_click_reticle() -> void:
	_click_reticle = CLICK_RETICLE_SCRIPT.new() as Control
	_click_reticle.name = "ClickReticleOverlay"
	add_child(_click_reticle)
	_floating_layer = Control.new()
	_floating_layer.name = "FloatingGatherText"
	_floating_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_floating_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floating_layer.z_index = 121
	add_child(_floating_layer)
	set_process(true)


## The overworld reports a terrain resource under the cursor (or clears it).
func set_resource_hover(
	has_target: bool,
	screen_center: Vector2,
	screen_radius: float,
	resource_type: String,
	caption: String,
	tint: Color
) -> void:
	_resource_hover = {} if not has_target else {
		"screen_center": screen_center,
		"screen_radius": screen_radius,
		"resource_type": resource_type,
		"caption": caption,
		"tint": tint,
	}
	_refresh_click_reticle()


## Called every frame from main.gd with the enemy under the cursor (or {}).
func set_enemy_hover(payload: Dictionary) -> void:
	_enemy_hover = payload.duplicate()
	_refresh_click_reticle()


## Enemy strikes win the reticle when both are somehow under the cursor.
func _refresh_click_reticle() -> void:
	if _click_reticle == null:
		return
	if not _enemy_hover.is_empty():
		_click_reticle.call(
			"present",
			_enemy_hover.get("screen_center", Vector2.ZERO) as Vector2,
			maxf(10.0, float(_enemy_hover.get("screen_radius", 10.0)) + 4.0),
			COLOR_RETICLE_STRIKE,
			str(_enemy_hover.get("caption", ""))
		)
		return
	if not _resource_hover.is_empty():
		var tint: Color = _resource_hover.get("tint", COLOR_RETICLE_GATHER) as Color
		_click_reticle.call(
			"present",
			_resource_hover.get("screen_center", Vector2.ZERO) as Vector2,
			maxf(9.0, float(_resource_hover.get("screen_radius", 10.0)) + 3.0),
			tint.lerp(COLOR_RETICLE_GATHER, 0.25),
			str(_resource_hover.get("caption", ""))
		)
		return
	_click_reticle.call("clear")


func notify_enemy_struck(result: Dictionary) -> void:
	_create_selected_status_if_needed()
	var damage: int = int(result.get("damage", 0))
	if bool(result.get("killed", false)):
		var reward: int = int(result.get("reward", 25))
		_selected_status.text = "Raider down!  -%d HP  ·  +%d gold" % [damage, reward]
		_selected_status.add_theme_color_override("font_color", GREEN)
	else:
		_selected_status.text = str(
			"Strike!  -%d HP  ·  enemy %d / %d" % [
				damage, int(result.get("health", 0)), int(result.get("max_health", 1)),
			]
		)
		_selected_status.add_theme_color_override("font_color", COLOR_RETICLE_STRIKE)
	var at: Vector2 = result.get("position", Vector2.ZERO) as Vector2
	_spawn_floating_text(
		_get_viewport_point(at), "-%d" % damage, COLOR_RETICLE_STRIKE
	)


func notify_resource_gathered(resource_type: String, amount: int, at: Vector2) -> void:
	_create_selected_status_if_needed()
	_last_gather_caption = "+%d %s gathered  ·  Click Power %d" % [
		amount, resource_type, _click_damage()
	]
	_selected_status.text = _last_gather_caption
	_selected_status.add_theme_color_override("font_color", GOLD)
	_spawn_floating_text(
		_get_viewport_point(at), "+%d %s" % [amount, resource_type], COLOR_RETICLE_GATHER
	)
	_flash_store_chip(resource_type)


func notify_wave_started_for_clicks() -> void:
	_create_selected_status_if_needed()
	_selected_status.text = "Enemies incoming · click a raider to strike it for %d damage" % _click_damage()
	_selected_status.add_theme_color_override("font_color", COLOR_RETICLE_STRIKE)


func _click_damage() -> int:
	return clampi(1 + _upgrade_level, 1, 8)


## Screen point for a world position, using the live camera transform.
func _get_viewport_point(world_position: Vector2) -> Vector2:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return world_position
	return viewport.get_canvas_transform() * world_position


func _spawn_floating_text(at: Vector2, caption: String, color: Color) -> void:
	if _floating_layer == null:
		return
	var label: Label = Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", color.lightened(0.3))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.z_index = 2
	_floating_layer.add_child(label)
	label.reset_size()
	label.position = at - Vector2(label.size.x * 0.5, 8.0)
	_floating_labels.append({
		"label": label,
		"elapsed": 0.0,
		"origin": label.position,
	})


func _process(delta: float) -> void:
	if _floating_labels.is_empty():
		return
	for index: int in range(_floating_labels.size() - 1, -1, -1):
		var entry: Dictionary = _floating_labels[index]
		var label: Label = entry["label"] as Label
		if not is_instance_valid(label):
			_floating_labels.remove_at(index)
			continue
		var elapsed: float = float(entry["elapsed"]) + delta
		entry["elapsed"] = elapsed
		var ratio: float = clampf(elapsed / FLOATING_TEXT_LIFETIME, 0.0, 1.0)
		var origin: Vector2 = entry["origin"] as Vector2
		label.position = origin - Vector2(0.0, FLOATING_TEXT_RISE * ratio)
		label.modulate = Color(1, 1, 1, 1.0 - ratio * ratio)
		_floating_labels[index] = entry
		if ratio >= 1.0:
			label.queue_free()
			_floating_labels.remove_at(index)


func _flash_store_chip(resource_type: String) -> void:
	var label: Label = _resource_labels.get(resource_type) as Label
	if label == null:
		return
	label.add_theme_color_override("font_color", GOLD.lightened(0.45))


func _create_top_hud() -> void:
	var left_panel: PanelContainer = _panel(Rect2(177, 20, 105, 52), PANEL, BORDER, 1, 4)
	var left_column: VBoxContainer = VBoxContainer.new()
	left_column.add_theme_constant_override("separation", 0)
	var gold_row: Control = _resource_row(218, _format_gold(), GOLD)
	_gold_label = gold_row.get_child(0).get_child(1) as Label
	left_column.add_child(gold_row)
	left_column.add_child(_resource_row(25, "28 / 32", MUTED))
	left_panel.add_child(left_column)

	var resource_panel: PanelContainer = _panel(Rect2(302, 20, 300, 54), PANEL, BORDER, 1, 4)
	var stores: VBoxContainer = VBoxContainer.new()
	stores.add_theme_constant_override("separation", 1)
	stores.add_theme_constant_override("margin_left", 8)
	stores.add_theme_constant_override("margin_right", 8)
	resource_panel.add_child(stores)
	var first_store_row: HBoxContainer = HBoxContainer.new()
	first_store_row.add_theme_constant_override("separation", 20)
	first_store_row.add_child(_store_chip("wood", 49, GREEN))
	first_store_row.add_child(_store_chip("stone", 103, MUTED))
	first_store_row.add_child(_store_chip("food", 915, Color("#e69c4c")))
	stores.add_child(first_store_row)
	var second_store_row: HBoxContainer = HBoxContainer.new()
	second_store_row.add_theme_constant_override("separation", 20)
	second_store_row.add_child(_store_chip("iron", 103, Color("#b8c1ca")))
	second_store_row.add_child(_store_chip("gold", 218, GOLD))
	second_store_row.add_child(_store_chip("water", 896, Color("#65b8db")))
	stores.add_child(second_store_row)

	var coin_panel: PanelContainer = _panel(Rect2(623, 20, 322, 52), PANEL, BORDER, 1, 4)
	var coin_row: HBoxContainer = HBoxContainer.new()
	coin_row.add_theme_constant_override("separation", 12)
	coin_row.add_child(_resource_row(218, "0", GOLD))
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coin_row.add_child(spacer)
	coin_row.add_child(_resource_row(25, "17", TEXT))
	coin_panel.add_child(coin_row)

	var status_panel: PanelContainer = _panel(Rect2(965, 20, 358, 36), PANEL, BORDER, 1, 4)
	var status_row: HBoxContainer = HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_theme_constant_override("separation", 10)
	status_row.add_child(_small_status("1/1", 25))
	status_row.add_child(_small_status("♟", 48))
	status_row.add_child(_small_status("0", 218))
	status_row.add_child(_small_status("1.0", 218))
	status_row.add_child(_small_status("☻", 218))
	status_panel.add_child(status_row)
	var settings: Button = _round_button("⚙", Rect2(1502, 20, 39, 39))
	settings.pressed.connect(_show_notice.bind("Settings", "Open the game options here."))
	var kingdom: Button = _round_button("♛", Rect2(1502, 68, 39, 39))
	kingdom.pressed.connect(func() -> void: kingdom_transition_requested.emit())

	var main_menu: Button = _round_button("⌂", Rect2(1502, 116, 39, 39))
	main_menu.name = "ReturnToMainMenu"
	main_menu.tooltip_text = "Save this kingdom and return to the main menu"
	main_menu.pressed.connect(func() -> void: menu_requested.emit())

	var emblem: Button = Button.new()
	emblem.text = "⚓"
	emblem.focus_mode = Control.FOCUS_NONE
	emblem.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	emblem.add_theme_font_size_override("font_size", _font(35))
	emblem.add_theme_color_override("font_color", Color("#7f4b3d"))
	emblem.add_theme_stylebox_override("normal", _flat(Color("#ebc591"), GOLD, 3, 60))
	emblem.add_theme_stylebox_override("hover", _flat(Color("#f4d5ab"), Color("#e4cc92"), 3, 60))
	_set_rect(emblem, Rect2(719, 0, 128, 128))
	add_child(emblem)


func _create_left_navigation() -> void:
	var tab: Label = _label("Tab", 10, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	tab.add_theme_stylebox_override("normal", _flat(PANEL, BORDER, 1, 4))
	_set_rect(tab, Rect2(24, 142, 40, 18))
	add_child(tab)
	var rail: PanelContainer = _panel(Rect2(20, 157, 44, 187), PANEL, BORDER, 1, 5)
	var column: VBoxContainer = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 3)
	rail.add_child(column)
	for i: int in range(4):
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(34, 34)
		btn.focus_mode = Control.FOCUS_NONE
		btn.icon = _atlas_texture([49, 103, 25, 121][i])
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 20)
		btn.add_theme_stylebox_override("normal", _flat(PANEL_DEEP, BORDER, 1, 3))
		btn.add_theme_stylebox_override("hover", _flat(Color("#29262f"), GOLD, 1, 3))
		btn.add_theme_stylebox_override("pressed", _flat(Color("#3a3033"), GOLD, 1, 3))
		btn.tooltip_text = ["Upgrades", "Defense", "Island", "Chronicle"][i]
		column.add_child(btn)


func _create_upgrade_panel() -> void:
	var card: PanelContainer = _panel(Rect2(75, 157, 265, 132), PANEL, BORDER, 1, 4)
	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	body.add_theme_constant_override("margin_left", 7)
	body.add_theme_constant_override("margin_right", 7)
	body.add_theme_constant_override("margin_top", 4)
	card.add_child(body)
	var title: Label = _label("Upgrades", 17, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", LORA_HEADING_FONT)
	body.add_child(title)
	var divider: ColorRect = ColorRect.new()
	divider.color = Color("#615845")
	divider.custom_minimum_size = Vector2(92, 1)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(divider)
	_upgrade_button = Button.new()
	_upgrade_button.focus_mode = Control.FOCUS_NONE
	_upgrade_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_upgrade_button.custom_minimum_size = Vector2(246, 58)
	_upgrade_button.add_theme_stylebox_override("normal", _flat(Color("#242128"), GOLD, 1, 4))
	_upgrade_button.add_theme_stylebox_override("hover", _flat(Color("#342c30"), Color("#dfc68d"), 2, 4))
	_upgrade_button.add_theme_stylebox_override("pressed", _flat(Color("#3d3032"), GOLD, 2, 4))
	_upgrade_button.pressed.connect(_buy_click_upgrade)
	body.add_child(_upgrade_button)
	_refresh_upgrade_button()


func _create_tutorial_panel() -> void:
	var card: PanelContainer = _panel(Rect2(1286, 154, 260, 487), PANEL, GOLD, 1, 4)
	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	body.add_theme_constant_override("margin_left", 8)
	body.add_theme_constant_override("margin_right", 8)
	body.add_theme_constant_override("margin_top", 8)
	body.add_theme_constant_override("margin_bottom", 8)
	card.add_child(body)
	var title: Label = _label("?", 28, GOLD, HORIZONTAL_ALIGNMENT_CENTER, true)
	body.add_child(title)
	var preview_frame: PanelContainer = _new_panel(PANEL_DEEP, BORDER, 1, 2)
	preview_frame.custom_minimum_size = Vector2(178, 84)
	var preview: ColorRect = ColorRect.new()
	preview.color = Color("#101820")
	preview.custom_minimum_size = Vector2(172, 78)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_frame.add_child(preview)
	_add_mini_patch(preview, Rect2(0.02, 0.16, 0.20, 0.72), Color("#35afd4"))
	_add_mini_patch(preview, Rect2(0.27, 0.08, 0.64, 0.76), Color("#34383a"))
	_add_mini_patch(preview, Rect2(0.25, 0.69, 0.69, 0.10), Color("#d6c6af"))
	_add_mini_patch(preview, Rect2(0.61, 0.43, 0.12, 0.38), Color("#d6c6af"))
	_add_mini_patch(preview, Rect2(0.77, 0.17, 0.18, 0.63), Color("#8b5948"))
	_add_mini_patch(preview, Rect2(0.37, 0.24, 0.035, 0.06), GOLD)
	_add_mini_patch(preview, Rect2(0.48, 0.36, 0.03, 0.06), Color("#d8804d"))
	_add_mini_patch(preview, Rect2(0.55, 0.21, 0.035, 0.06), GREEN)
	_add_mini_patch(preview, Rect2(0.32, 0.53, 0.03, 0.06), Color("#a782d1"))
	body.add_child(preview_frame)
	var greeting: Label = _label("Hello, Majesty!", 12, TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
	greeting.add_theme_font_override("font", LORA_HEADING_FONT)
	body.add_child(greeting)
	var intro: Label = _label("Your goal is to build a thriving kingdom on this island.", 11, TEXT)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size.x = 170.0
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(intro)
	var mission: Label = _label("Place buildings, gather resources, and prepare your defenses.", 11, TEXT)
	mission.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission.custom_minimum_size.x = 170.0
	mission.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(mission)
	var controls: Label = _label("Click a raider to strike it for damage. Click trees, boulders, ore or water on the right-hand side to gather them into your stores. Gatherers need nearby trees, rock, fertile ground, or water. Select Pipe (6) to join them to the red pipe intake at the castle bridge — pipes connect to buildings and the intake on their own. Press 8 (or right-click) to demolish a placed building or pipe segment; the build cost is refunded.", 11, TEXT)
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.custom_minimum_size.x = 170.0
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(controls)
	var camera_tip: Label = _label("Move the camera with WASD or the arrow keys. Scroll to zoom.", 11, TEXT)
	camera_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	camera_tip.custom_minimum_size.x = 170.0
	camera_tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(camera_tip)
	var objective_divider: ColorRect = ColorRect.new()
	objective_divider.color = Color("#685d4a")
	objective_divider.custom_minimum_size = Vector2(100, 1)
	objective_divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(objective_divider)
	_objective_label = _label("WAVE 1  ·  0 / 6 ENEMIES", 11, GOLD, HORIZONTAL_ALIGNMENT_LEFT, true)
	body.add_child(_objective_label)
	_objective_bar = ProgressBar.new()
	_objective_bar.custom_minimum_size.y = 15
	_objective_bar.min_value = 0
	_objective_bar.max_value = 6
	_objective_bar.value = 0
	_objective_bar.show_percentage = false
	_objective_bar.add_theme_stylebox_override("background", _flat(PANEL_DEEP, GOLD, 1, 7))
	_objective_bar.add_theme_stylebox_override("fill", _flat(Color("#c6ab77"), Color("#e1c68e"), 0, 6))
	body.add_child(_objective_bar)
	var note: Label = _label("Goal: Protect the castle at the end of the path.", 10, MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 170.0
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(note)


func _add_mini_patch(parent: Control, normalized_rect: Rect2, color: Color) -> void:
	var patch: ColorRect = ColorRect.new()
	patch.color = color
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patch.anchor_left = normalized_rect.position.x
	patch.anchor_top = normalized_rect.position.y
	patch.anchor_right = normalized_rect.end.x
	patch.anchor_bottom = normalized_rect.end.y
	patch.offset_left = 0.0
	patch.offset_top = 0.0
	patch.offset_right = 0.0
	patch.offset_bottom = 0.0
	parent.add_child(patch)


func _create_bottom_bar() -> void:
	var stage: PanelContainer = _panel(Rect2(404, 743, 133, 111), PANEL, GOLD, 1, 4)
	var stage_body: VBoxContainer = VBoxContainer.new()
	stage_body.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_body.add_theme_constant_override("separation", 2)
	stage_body.add_child(_label("Current Stage", 10, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var stage_name: Label = _label("Camp", 13, TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
	stage_name.add_theme_font_override("font", LORA_HEADING_FONT)
	stage_body.add_child(stage_name)
	var stage_progress: ProgressBar = ProgressBar.new()
	stage_progress.custom_minimum_size.y = 11
	stage_progress.max_value = 5
	stage_progress.value = 2
	stage_progress.show_percentage = false
	stage_progress.add_theme_stylebox_override("background", _flat(PANEL_DEEP, BORDER, 1, 4))
	stage_progress.add_theme_stylebox_override("fill", _flat(GOLD, GOLD, 0, 3))
	stage_body.add_child(stage_progress)
	stage_body.add_child(_label("2 / 5", 9, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	stage.add_child(stage_body)

	_panel(Rect2(544, 824, 510, 23), PANEL_DEEP, BORDER, 1, 4)
	for i: int in range(HOTBAR.size()):
		var entry: Dictionary = HOTBAR[i]
		var slot: Button = Button.new()
		slot.focus_mode = Control.FOCUS_NONE
		slot.tooltip_text = "%s · %s" % [entry["name"], entry["cost"]]
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot.add_theme_stylebox_override("normal", _flat(Color("#27242d"), Color("#51495b"), 1, 32))
		slot.add_theme_stylebox_override("hover", _flat(Color("#393140"), GOLD, 2, 32))
		slot.add_theme_stylebox_override("pressed", _flat(Color("#463846"), GOLD, 2, 32))
		_set_rect(slot, Rect2(548 + i * 62, 757, 56, 74))
		var icon: TextureRect = (
			_pipe_icon(Vector2(27, 27))
			if str(entry["name"]) == "Pipe"
			else _icon(int(entry["icon"]), Vector2(27, 27))
		)
		slot.add_child(icon)
		var key: Label = _label(str(entry["key"]), 10, TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
		key.anchor_left = 0.0
		key.anchor_top = 0.80
		key.anchor_right = 0.30
		key.anchor_bottom = 1.0
		key.offset_left = 0
		key.offset_right = 0
		slot.add_child(key)
		slot.pressed.connect(_select_building.bind(str(entry["name"]), int(entry["tile"])))
		add_child(slot)

	var speed: Button = _make_bottom_action("Ⅱ", Rect2(1060, 757, 49, 58), "Pause / game speed")
	_speed_button = speed
	_speed_button.pressed.connect(_cycle_speed)
	var tool: Button = _make_bottom_action("⚒", Rect2(1112, 757, 49, 58), "Tool")
	tool.pressed.connect(_show_notice.bind("Tool", "Choose a tool for your island."))
	_wave_button = Button.new()
	_wave_button.text = "START WAVE"
	_wave_button.focus_mode = Control.FOCUS_NONE
	_wave_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_wave_button.add_theme_font_size_override("font_size", _font(11))
	_wave_button.add_theme_color_override("font_color", TEXT)
	_wave_button.add_theme_stylebox_override("normal", _flat(RED, GOLD, 1, 4))
	_wave_button.add_theme_stylebox_override("hover", _flat(Color("#a95159"), Color("#e1c68e"), 2, 4))
	_wave_button.add_theme_stylebox_override("pressed", _flat(Color("#592a32"), GOLD, 2, 4))
	_set_rect(_wave_button, Rect2(1292, 792, 248, 42))
	_wave_button.pressed.connect(_on_start_wave)
	add_child(_wave_button)
	var kingdom_badge: Button = _make_bottom_action("♛", Rect2(1170, 757, 64, 64), "Kingdom upgrades")
	kingdom_badge.pressed.connect(func() -> void: kingdom_transition_requested.emit())

	var end_kingdom: Button = Button.new()
	end_kingdom.name = "EndKingdomAndOpenPrestige"
	end_kingdom.text = "END KINGDOM  ·  PRESTIGE"
	end_kingdom.tooltip_text = "Finish this kingdom and open the prestige screen"
	end_kingdom.focus_mode = Control.FOCUS_NONE
	end_kingdom.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	end_kingdom.add_theme_font_size_override("font_size", _font(11))
	end_kingdom.add_theme_color_override("font_color", TEXT)
	end_kingdom.add_theme_stylebox_override("normal", _flat(Color("#30232b"), GOLD, 1, 4))
	end_kingdom.add_theme_stylebox_override("hover", _flat(Color("#55333c"), Color("#e1c68e"), 2, 4))
	end_kingdom.add_theme_stylebox_override("pressed", _flat(Color("#642e39"), GOLD, 2, 4))
	end_kingdom.pressed.connect(func() -> void: kingdom_transition_requested.emit())
	_set_rect(end_kingdom, Rect2(1292, 842, 248, 34))
	add_child(end_kingdom)

	_create_status_label()


func _resource_chip(icon_id: int, value: String, tint: Color) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var icon: TextureRect = _icon(icon_id, Vector2(13, 13))
	icon.modulate = tint
	row.add_child(icon)
	row.add_child(_label(value, 11, TEXT))
	return row


func _store_chip(resource_type: String, icon_id: int, tint: Color) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.tooltip_text = resource_type.capitalize() + " banked at the castle"
	var icon: TextureRect = _icon(icon_id, Vector2(11, 11))
	icon.modulate = tint
	row.add_child(icon)
	var value: int = int(_resource_values.get(resource_type, 0))
	var label: Label = _label(_format_resource(value), 10, TEXT)
	row.add_child(label)
	_resource_labels[resource_type] = label
	return row


func _format_resource(value: int) -> String:
	if value >= 10000:
		return "%.1fk" % (float(value) / 1000.0)
	return str(value)


func _resource_row(icon_id: int, value: String, tint: Color) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.add_child(_resource_chip(icon_id, value, tint))
	return row


func _small_status(caption: String, icon_id: int) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	if caption.length() <= 2 and caption != "1/1":
		var icon: TextureRect = _icon(icon_id, Vector2(12, 12))
		icon.modulate = GOLD
		row.add_child(icon)
	row.add_child(_label(caption, 10, TEXT))
	return row


func _make_bottom_action(caption: String, rect: Rect2, tooltip: String) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", _font(22))
	button.add_theme_color_override("font_color", GOLD)
	button.add_theme_stylebox_override("normal", _flat(Color("#17151c"), BORDER, 2, 28))
	button.add_theme_stylebox_override("hover", _flat(Color("#302a33"), GOLD, 2, 28))
	button.add_theme_stylebox_override("pressed", _flat(Color("#41303a"), GOLD, 2, 28))
	_set_rect(button, rect)
	add_child(button)
	return button


func _round_button(caption: String, rect: Rect2) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", _font(20))
	button.add_theme_color_override("font_color", GOLD)
	button.add_theme_stylebox_override("normal", _flat(RED, GOLD, 2, 24))
	button.add_theme_stylebox_override("hover", _flat(Color("#a45159"), Color("#e1c68e"), 2, 24))
	_set_rect(button, rect)
	add_child(button)
	return button


func _panel(rect: Rect2, fill: Color, edge: Color, border: int = 1, radius: int = 4) -> PanelContainer:
	var panel: PanelContainer = _new_panel(fill, edge, border, radius)
	_set_rect(panel, rect)
	add_child(panel)
	return panel


func _new_panel(fill: Color, edge: Color, border: int = 1, radius: int = 4) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _flat(fill, edge, border, radius))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func _flat(fill: Color, edge: Color, border: int, radius: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 4.0
	style.content_margin_right = 4.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	return style


func _label(caption: String, reference_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, bold: bool = false) -> Label:
	var label: Label = Label.new()
	label.text = caption
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", _font(reference_size))
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bold:
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	return label


func _icon(tile_id: int, icon_size: Vector2) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.texture = _atlas_texture(tile_id)
	icon.custom_minimum_size = icon_size
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	icon.position = -icon_size * 0.5
	icon.size = icon_size
	return icon


## The Pipe tool button shows the elbow from our own pipe sheet instead of a
## Kenney tile, so the button matches the pipe segments it lays down.
func _pipe_icon(icon_size: Vector2) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = load(PIPE_TILES_PATH) as Texture2D
	texture.region = PIPE_ICON_REGION
	icon.texture = texture
	icon.custom_minimum_size = icon_size
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	icon.position = -icon_size * 0.5
	icon.size = icon_size
	return icon


func _atlas_texture(tile_id: int) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = _atlas
	var column: int = tile_id % ATLAS_COLUMNS
	var row: int = int(tile_id / ATLAS_COLUMNS)
	texture.region = Rect2(float(column * ATLAS_STEP), float(row * ATLAS_STEP), CELL_SIZE, CELL_SIZE)
	return texture


func _outlined_atlas_texture(tile_id: int) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = load("res://assets/kenney-1bit-pack/Tilesheet/colored-outlined-18.png") as Texture2D
	var column: int = tile_id % ATLAS_COLUMNS
	var row: int = int(tile_id / ATLAS_COLUMNS)
	texture.region = Rect2(float(column * 18), float(row * 18), CELL_SIZE + 2, CELL_SIZE + 2)
	return texture


func _set_rect(control: Control, rect: Rect2) -> void:
	control.anchor_left = rect.position.x / DESIGN_SIZE.x
	control.anchor_top = rect.position.y / DESIGN_SIZE.y
	control.anchor_right = rect.end.x / DESIGN_SIZE.x
	control.anchor_bottom = rect.end.y / DESIGN_SIZE.y
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0


func _font(reference_size: int) -> int:
	return maxi(8, roundi(float(reference_size) * size.x / DESIGN_SIZE.x))


func _refresh_resource_labels() -> void:
	if _gold_label != null:
		_gold_label.text = _format_gold()


func _format_gold() -> String:
	if _gold >= 1000:
		return "%.1fk" % (float(_gold) / 1000.0)
	return str(_gold)


func _refresh_upgrade_button() -> void:
	if _upgrade_button == null:
		return
	_upgrade_button.text = "✦  Click Power %s\n+1 strike & gather              %d" % [
		_roman(_upgrade_level + 1), _upgrade_cost,
	]
	_upgrade_button.tooltip_text = (
		"Each level adds +1 to every click: more damage per strike, more units per gather."
	)


func _buy_click_upgrade() -> void:
	if _gold < _upgrade_cost:
		_show_notice("Not enough gold", "This upgrade costs %d gold." % _upgrade_cost)
		return
	_gold -= _upgrade_cost
	resource_spend_requested.emit({"gold": _upgrade_cost})
	_upgrade_level += 1
	_upgrade_cost += 25
	_refresh_resource_labels()
	_refresh_upgrade_button()
	click_power_changed.emit(_upgrade_level)
	_show_notice(
		"Upgrade purchased",
		"Click Power increased · strike and gather now %d per click" % _click_damage()
	)


func _roman(value: int) -> String:
	return ["I", "II", "III", "IV", "V", "VI"][clampi(value - 1, 0, 5)]


func _select_building(building_name: String, atlas_id: int) -> void:
	_create_selected_status_if_needed()
	if building_name == "Pipe":
		_selected_status.text = "Pipe selected · segments join buildings and the red intake automatically"
	elif building_name == "Demolish":
		_selected_status.text = "Demolish selected · click or drag over a placed building or pipe (right-click also demolishes)"
	else:
		_selected_status.text = "Selected: " + building_name
	_selected_status.add_theme_color_override("font_color", GOLD)
	building_selected.emit(building_name, atlas_id)


func _create_status_label() -> void:
	_selected_status = _label("Nothing selected", 10, MUTED)
	_set_rect(_selected_status, Rect2(548, 738, 500, 17))
	add_child(_selected_status)


func _create_selected_status_if_needed() -> void:
	if _selected_status == null:
		_create_status_label()


func _create_bottom_action_status() -> void:
	_create_selected_status_if_needed()


func notify_building_placed(building_name: String, cell: Vector2i) -> void:
	if ["Lumber Camp", "Quarry", "Farm", "Well", "Pipe"].has(building_name):
		return
	_create_selected_status_if_needed()
	_selected_status.text = "%s placed [%d, %d]" % [building_name, cell.x, cell.y]
	_selected_status.add_theme_color_override("font_color", GREEN)


func notify_building_destroyed(building_name: String, cell: Vector2i) -> void:
	_create_selected_status_if_needed()
	_selected_status.text = "%s demolished [%d, %d] · cost refunded" % [
		building_name, cell.x, cell.y
	]
	_selected_status.add_theme_color_override("font_color", Color("#ee7777"))


func notify_placement_rejected(reason: String = "Cannot build here") -> void:
	_create_selected_status_if_needed()
	_selected_status.text = reason
	_selected_status.add_theme_color_override("font_color", Color("#ee7777"))


func notify_progression_locked() -> void:
	_show_notice("Prestige locked", "Defeat the final boss in wave 5 to prestige and sail onward.")


func set_progression_unlocked(unlocked: bool) -> void:
	_progression_unlocked = unlocked
	if unlocked:
		_create_selected_status_if_needed()
		_selected_status.text = "Final boss defeated · prestige and next kingdom unlocked"
		_selected_status.add_theme_color_override("font_color", GOLD)


func notify_kingdom_restored(kingdom_number: int, wave_number: int) -> void:
	_create_selected_status_if_needed()
	_selected_status.text = "Kingdom %d restored · wave %d / 15 · click a raider to strike" % [
		kingdom_number, wave_number,
	]
	_selected_status.add_theme_color_override("font_color", GOLD)


func notify_kingdom_started(kingdom_number: int) -> void:
	_create_selected_status_if_needed()
	_selected_status.text = "Kingdom %d · new defenses, three hearts, 15 waves" % kingdom_number
	_selected_status.add_theme_color_override("font_color", GOLD)


func notify_caravan_busy() -> void:
	_create_selected_status_if_needed()
	_selected_status.text = "The trade wagon is returning; your goods arrive shortly."
	_selected_status.add_theme_color_override("font_color", GOLD)


func notify_trade_departed(wave_number: int, terms: Dictionary) -> void:
	_create_selected_status_if_needed()
	var direction: String = str(terms.get("direction", "trade"))
	var resource_type: String = str(terms.get("resource", "goods"))
	var amount: int = int(terms.get("amount", 0))
	_selected_status.text = "Caravan north · Wave %d · %s %d %s" % [
		wave_number, direction.to_upper(), amount, resource_type,
	]
	_selected_status.add_theme_color_override("font_color", GOLD)


func notify_trade_returned(payout: Dictionary, terms: Dictionary) -> void:
	_create_selected_status_if_needed()
	if terms.get("direction", "") == "sell":
		_selected_status.text = "Caravan returned · received %d gold" % int(payout.get("gold", 0))
	else:
		var resource_type: String = str(terms.get("resource", "goods"))
		_selected_status.text = "Caravan returned · received %d %s" % [
			int(payout.get(resource_type, 0)), resource_type,
		]
	_selected_status.add_theme_color_override("font_color", GOLD)


func set_resource_snapshot(resources: Dictionary) -> void:
	for resource_variant: Variant in resources.keys():
		var resource_type: String = str(resource_variant)
		if not _resource_values.has(resource_type):
			continue
		_resource_values[resource_type] = int(resources[resource_variant])
	_gold = int(_resource_values.get("gold", _gold))
	_refresh_resource_labels()
	for resource_type: String in _resource_labels:
		var label: Label = _resource_labels[resource_type] as Label
		if label != null:
			label.text = _format_resource(int(_resource_values[resource_type]))


func award_gold(amount: int) -> void:
	add_resource("gold", amount)


func add_resource(resource_type: String, amount: int) -> void:
	if not _resource_values.has(resource_type):
		return
	_resource_values[resource_type] = int(_resource_values[resource_type]) + maxi(0, amount)
	if resource_type == "gold":
		_gold = int(_resource_values[resource_type])
	var label: Label = _resource_labels.get(resource_type) as Label
	if label != null:
		label.text = _format_resource(int(_resource_values[resource_type]))


func notify_logistics_status(status: String) -> void:
	_create_selected_status_if_needed()
	_selected_status.text = status
	_selected_status.add_theme_color_override("font_color", GOLD)


func set_wave_status(status: String, button_text: String, can_start: bool) -> void:
	_wave_status = status
	var translated_status: String = status.to_upper()
	if _wave_button != null:
		_wave_button.text = button_text.to_upper()
		_wave_button.disabled = not can_start
	if _objective_label != null:
		_objective_label.text = translated_status
		var count_match: RegEx = RegEx.new()
		count_match.compile("(\\d+)\\s*/\\s*(\\d+)")
		var result: RegExMatch = count_match.search(status)
		if result != null:
			_objective_bar.max_value = float(result.get_string(2))
			_objective_bar.value = float(result.get_string(1))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode >= KEY_1 and key_event.keycode <= KEY_8:
			var index: int = key_event.keycode - KEY_1
			if index < HOTBAR.size():
				var entry: Dictionary = HOTBAR[index]
				_select_building(str(entry["name"]), int(entry["tile"]))


func _on_start_wave() -> void:
	start_wave_requested.emit()


func _cycle_speed() -> void:
	_speed_index = (_speed_index + 1) % 3
	var captions: Array[String] = ["Ⅱ", "▶", "▶▶"]
	_speed_button.text = captions[_speed_index]


func _show_notice(title: String, message: String) -> void:
	if _objective_label != null:
		_objective_label.text = title.to_upper()
	if _selected_status != null:
		_selected_status.text = message
		_selected_status.add_theme_color_override("font_color", GOLD)
