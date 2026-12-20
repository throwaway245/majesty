extends Control

## Native UI recreation of the supplied inter-kingdom upgrade screen.
## Layout is authored against the reference composition, but every panel,
## connector, icon, and control below is drawn/built in the running game.

signal voyage_requested

const DESIGN_SIZE: Vector2 = Vector2(1568.0, 882.0)
const INITIAL_REPUTATION: int = 22743
const START_UNITS_COST: int = 350
const ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-transparent.png"
const LORA_HEADING_FONT: Font = preload("res://assets/fonts/Lora-SemiBold.ttf")
const ATLAS_STEP: int = 17
const ATLAS_CELL: int = 16
const ATLAS_COLUMNS: int = 49

const INK: Color = Color("#101115")
const PANEL: Color = Color("#17161b")
const PANEL_DEEP: Color = Color("#141318")
const PANEL_EDGE: Color = Color("#3b3942")
const GOLD: Color = Color("#b49a68")
const GOLD_BRIGHT: Color = Color("#d2b676")
const RED: Color = Color("#91434b")
const RED_BRIGHT: Color = Color("#b45a61")
const WHITE: Color = Color("#e7e2dc")
const MUTED: Color = Color("#c0bac1")
const BLUE: Color = Color("#54b7df")
const GREEN: Color = Color("#84ba79")
const PURPLE: Color = Color("#9b76ce")

const NODES: Array[Dictionary] = [
	{"id": "scout", "pos": Vector2(600, 277), "icon": 26, "tier": "1"},
	{"id": "trade", "pos": Vector2(679, 277), "icon": 218, "tier": "1"},
	{"id": "wood", "pos": Vector2(888, 277), "icon": 49, "tier": "1"},
	{"id": "store", "pos": Vector2(967, 277), "icon": 121, "tier": "1"},
	{"id": "food", "pos": Vector2(600, 356), "icon": 915, "tier": "1"},
	{"id": "boat", "pos": Vector2(679, 356), "icon": 1000, "tier": "1"},
	{"id": "root", "pos": Vector2(783, 356), "icon": 400, "tier": "1", "root": true},
	{"id": "berries", "pos": Vector2(888, 356), "icon": 936, "tier": ""},
	{"id": "housing", "pos": Vector2(600, 409), "icon": 1030, "tier": "1"},
	{"id": "cache", "pos": Vector2(679, 435), "icon": 52, "tier": ""},
	{"id": "wisdom", "pos": Vector2(679, 514), "icon": 121, "tier": "1"},
	{"id": "workshop", "pos": Vector2(600, 590), "icon": 49, "tier": "2"},
	{"id": "workers", "pos": Vector2(679, 590), "icon": 25, "tier": "2"},
	{"id": "scout_plus", "pos": Vector2(888, 590), "icon": 26, "tier": "2"},
	{"id": "start_units", "pos": Vector2(967, 538), "icon": 25, "tier": "", "featured": true},
	{"id": "gold", "pos": Vector2(679, 669), "icon": 218, "tier": "1"},
	{"id": "root_two", "pos": Vector2(783, 669), "icon": 400, "tier": "2", "root": true},
	{"id": "merchant", "pos": Vector2(888, 669), "icon": 1000, "tier": ""},
	{"id": "combat", "pos": Vector2(967, 669), "icon": 934, "tier": "1"},
	{"id": "forest", "pos": Vector2(679, 746), "icon": 49, "tier": ""},
	{"id": "cart", "pos": Vector2(888, 746), "icon": 52, "tier": "2"},
	{"id": "reserve", "pos": Vector2(679, 826), "icon": 218, "tier": ""},
	{"id": "hall", "pos": Vector2(967, 826), "icon": 121, "tier": ""},
]

const TREE_LINKS: Array[Array] = [
	[Vector2(600, 277), Vector2(679, 277)],
	[Vector2(679, 277), Vector2(730, 277)],
	[Vector2(730, 277), Vector2(730, 356)],
	[Vector2(730, 356), Vector2(679, 356)],
	[Vector2(730, 356), Vector2(783, 356)],
	[Vector2(783, 356), Vector2(888, 356)],
	[Vector2(888, 356), Vector2(888, 277)],
	[Vector2(888, 277), Vector2(967, 277)],
	[Vector2(600, 356), Vector2(679, 356)],
	[Vector2(679, 356), Vector2(783, 356)],
	[Vector2(600, 409), Vector2(600, 356)],
	[Vector2(679, 356), Vector2(679, 435)],
	[Vector2(679, 435), Vector2(730, 435)],
	[Vector2(730, 435), Vector2(730, 356)],
	[Vector2(783, 356), Vector2(783, 669)],
	[Vector2(679, 514), Vector2(679, 590)],
	[Vector2(600, 590), Vector2(679, 590)],
	[Vector2(679, 590), Vector2(679, 669)],
	[Vector2(679, 590), Vector2(730, 590)],
	[Vector2(730, 590), Vector2(730, 669)],
	[Vector2(730, 669), Vector2(783, 669)],
	[Vector2(783, 669), Vector2(888, 669)],
	[Vector2(888, 669), Vector2(888, 590)],
	[Vector2(888, 590), Vector2(967, 590)],
	[Vector2(967, 590), Vector2(967, 669)],
	[Vector2(679, 669), Vector2(679, 746)],
	[Vector2(679, 746), Vector2(679, 826)],
	[Vector2(888, 669), Vector2(888, 746)],
]

var _atlas: Texture2D
var _reputation: int = INITIAL_REPUTATION
var _purchased: Dictionary = {}
var _node_buttons: Dictionary = {}
var _rep_values: Array[Label] = []
var _rep_titles: Array[Label] = []
var _detail_panel: PanelContainer
var _detail_title: Label
var _detail_body: Label
var _detail_cost: Label
var _hovered_node: String = "start_units"
var _tooltip_is_purchase_result: bool = false
var _prestige_multiplier: float = 1.0


func set_hearts_lost(hearts_lost: int) -> void:
	var penalty_fraction: float = clampf(float(hearts_lost) * 0.25, 0.0, 0.75)
	_prestige_multiplier = 1.0 - penalty_fraction
	_reputation = roundi(float(INITIAL_REPUTATION) * _prestige_multiplier)
	var penalty_percent: int = roundi(penalty_fraction * 100.0)
	for title_label: Label in _rep_titles:
		title_label.text = "REPUTATION" if penalty_percent == 0 else "REPUTATION · -%d%%" % penalty_percent
	_update_reputation_values()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_atlas = load(ATLAS_PATH) as Texture2D
	_create_backdrop()
	_create_top_controls()
	_create_left_rail()
	_create_reputation_cards()
	_create_tree_nodes()
	_create_right_sidebar()
	_create_reset_card()
	_create_drag_hint()
	_create_detail_tooltip()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var sx: float = size.x / DESIGN_SIZE.x
	var sy: float = size.y / DESIGN_SIZE.y
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))
	draw_rect(Rect2(Vector2.ZERO, DESIGN_SIZE), INK)
	_draw_starfield()
	_draw_water_and_boat()
	_draw_tree_links()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_starfield() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 89023
	for i: int in range(250):
		var p: Vector2 = Vector2(rng.randf_range(5.0, 1560.0), rng.randf_range(5.0, 875.0))
		if p.y > 58.0 and p.y < 169.0 and p.x < 855.0:
			continue
		var shade: float = rng.randf_range(0.035, 0.10)
		draw_rect(Rect2(p, Vector2(rng.randi_range(1, 3), 1)), Color(0.55, 0.56, 0.62, shade))
	for i: int in range(70):
		var x: float = rng.randf_range(4.0, 1564.0)
		var y: float = rng.randf_range(0.0, 880.0)
		if y > 60.0 and y < 170.0 and x < 855.0:
			continue
		draw_rect(Rect2(x, y, rng.randf_range(3.0, 14.0), 1.0), Color(0.55, 0.56, 0.62, 0.025))


func _draw_water_and_boat() -> void:
	var water_rect: Rect2 = Rect2(0.0, 66.0, 850.0, 98.0)
	draw_rect(water_rect, Color("#38a9d0"))
	for y: int in range(70, 164, 6):
		var stripe_color: Color = Color("#54c5e3") if (y / 6) % 2 == 0 else Color("#46b5d7")
		draw_rect(Rect2(0.0, float(y), 850.0, 2.0), stripe_color)
	for x: int in range(0, 850, 18):
		draw_rect(Rect2(float(x), 64.0, 7.0, 3.0), Color("#79d5ec"))
		draw_rect(Rect2(float(x + 8), 162.0, 7.0, 3.0), Color("#64c9e4"))
	# Foamy wake and a small pixel-sail boat made from crisp polygon layers.
	for i: int in range(7):
		draw_rect(Rect2(680.0 + float(i % 2) * 9.0, 104.0 + float(i) * 5.0, 74.0 - float(i) * 8.0, 2.0), Color(0.76, 0.91, 0.96, 0.28 - float(i) * 0.025))
	_draw_polygon([Vector2(746, 87), Vector2(805, 88), Vector2(844, 103), Vector2(808, 127), Vector2(755, 123)], Color("#70473f"))
	_draw_polygon([Vector2(750, 91), Vector2(805, 93), Vector2(831, 104), Vector2(805, 119), Vector2(758, 116)], Color("#ba8064"))
	_draw_polygon([Vector2(763, 111), Vector2(798, 115), Vector2(819, 105), Vector2(801, 124), Vector2(762, 120)], Color("#46352f"))
	_draw_line(Vector2(782, 91), Vector2(782, 38), Color("#49352f"), 7.0)
	_draw_line(Vector2(783, 91), Vector2(783, 38), Color("#d3b089"), 3.0)
	_draw_polygon([Vector2(786, 43), Vector2(807, 52), Vector2(804, 91), Vector2(788, 89)], Color("#e0d5c7"))
	_draw_polygon([Vector2(778, 52), Vector2(755, 87), Vector2(778, 86)], Color("#d0ad82"))
	_draw_rect(Rect2(775, 34, 16, 6), Color("#4d3933"))
	_draw_rect(Rect2(778, 31, 9, 6), Color("#c39574"))
	_draw_rect(Rect2(781, 34, 3, 2), Color("#342925"))


func _draw_polygon(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)


func _draw_line(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	draw_line(a, b, color, width, false)


func _draw_rect(rect: Rect2, color: Color) -> void:
	draw_rect(rect, color)


func _draw_tree_links() -> void:
	for link: Array in TREE_LINKS:
		_draw_dotted_link(link[0], link[1])


func _draw_dotted_link(a: Vector2, b: Vector2) -> void:
	var distance: float = a.distance_to(b)
	var direction: Vector2 = (b - a).normalized()
	var cursor: float = 0.0
	while cursor < distance:
		var end_point: Vector2 = a + direction * minf(cursor + 2.4, distance)
		draw_line(a + direction * cursor, end_point, Color("#eee8df"), 1.5, false)
		cursor += 4.2


func _create_backdrop() -> void:
	# A full-screen pass-through control reserves the drawing layer beneath UI.
	var backing: Control = Control.new()
	backing.name = "NativeDrawnBackdrop"
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backing)
	move_child(backing, 0)


func _create_top_controls() -> void:
	var save_button: Button = _make_circle_button("▤", Rect2(1440, 20, 42, 44), "Save")
	var settings_button: Button = _make_circle_button("⚙", Rect2(1494, 20, 42, 44), "Settings")
	save_button.pressed.connect(_show_status.bind("Game saved", "Your progress is saved."))
	settings_button.pressed.connect(_show_status.bind("Kingdom passage", "Choose upgrades for your next kingdom."))
	var voyage: Button = _make_button("SAIL TO NEXT KINGDOM", Rect2(1280, 229, 264, 38), true)
	voyage.add_theme_font_size_override("font_size", _font(15))
	voyage.pressed.connect(_on_voyage_pressed)


func _make_circle_button(caption: String, rect: Rect2, tooltip: String) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", _font(20))
	button.add_theme_color_override("font_color", GOLD_BRIGHT)
	var normal: StyleBoxFlat = _flat_style(Color("#824249"), GOLD, 2, 22)
	var hover: StyleBoxFlat = _flat_style(Color("#a34f55"), GOLD_BRIGHT, 2, 22)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	_set_rect(button, rect)
	add_child(button)
	return button


func _create_left_rail() -> void:
	var tab: Label = _label("Tab", 10, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	tab.add_theme_stylebox_override("normal", _flat_style(Color("#28252d"), PANEL_EDGE, 1, 3))
	_set_rect(tab, Rect2(35, 213, 32, 19))
	add_child(tab)
	var rail: PanelContainer = _panel(Rect2(26, 230, 49, 230), PANEL, PANEL_EDGE, 1, 5)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.add_theme_constant_override("margin_left", 3)
	column.add_theme_constant_override("margin_right", 3)
	column.add_theme_constant_override("margin_top", 4)
	column.add_theme_constant_override("margin_bottom", 4)
	rail.add_child(column)
	var ids: Array[int] = [26, 103, 218, 1000, 121]
	for i: int in range(ids.size()):
		var tab_button: Button = Button.new()
		tab_button.custom_minimum_size = Vector2(39, 39)
		tab_button.focus_mode = Control.FOCUS_NONE
		tab_button.icon = _atlas_texture(ids[i])
		tab_button.expand_icon = true
		tab_button.add_theme_constant_override("icon_max_width", 23)
		tab_button.add_theme_stylebox_override("normal", _flat_style(PANEL_DEEP, Color("#393641"), 1, 3))
		tab_button.add_theme_stylebox_override("hover", _flat_style(Color("#29262f"), GOLD, 1, 3))
		tab_button.add_theme_stylebox_override("pressed", _flat_style(Color("#332a30"), GOLD_BRIGHT, 1, 3))
		tab_button.tooltip_text = ["Upgrades", "Expedition", "Supplies", "Troops", "Chronicle"][i]
		column.add_child(tab_button)


func _create_reputation_cards() -> void:
	var tree_rep: PanelContainer = _panel(Rect2(304, 229, 232, 39), PANEL, PANEL_EDGE, 1, 4)
	_add_reputation_content(tree_rep, 22)
	var side_rep: PanelContainer = _panel(Rect2(1280, 292, 264, 40), PANEL, PANEL_EDGE, 1, 4)
	_add_reputation_content(side_rep, 22)


func _add_reputation_content(panel: PanelContainer, icon_size: int) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_theme_constant_override("margin_left", 9)
	row.add_theme_constant_override("margin_right", 9)
	row.add_theme_constant_override("margin_top", 2)
	row.add_theme_constant_override("margin_bottom", 2)
	panel.add_child(row)
	var icon: TextureRect = _icon(218, Vector2(icon_size, icon_size))
	icon.modulate = BLUE
	row.add_child(icon)
	var title: Label = _label("REPUTATION", 14, WHITE)
	title.add_theme_font_override("font", LORA_HEADING_FONT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	_rep_titles.append(title)
	var value: Label = _label(_format_reputation(), 16, WHITE, HORIZONTAL_ALIGNMENT_RIGHT, true)
	value.custom_minimum_size.x = 55
	row.add_child(value)
	_rep_values.append(value)


func _create_tree_nodes() -> void:
	for node_variant: Variant in NODES:
		var node: Dictionary = node_variant
		var button: Button = Button.new()
		button.name = "Perk_" + str(node["id"])
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.tooltip_text = str(node["id"])
		var edge: Color = GREEN if bool(node.get("featured", false)) else GOLD
		if bool(node.get("root", false)):
			edge = Color("#c8b588")
		var normal: StyleBoxFlat = _flat_style(Color("#17151b"), edge, 2, 6)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", _flat_style(Color("#2b2730"), GOLD_BRIGHT, 2, 6))
		button.add_theme_stylebox_override("pressed", _flat_style(Color("#342c35"), GOLD_BRIGHT, 2, 6))
		var side: float = 41.0 if not bool(node.get("root", false)) else 54.0
		_set_rect(button, Rect2(Vector2(node["pos"]) - Vector2(side * 0.5, side * 0.5), Vector2(side, side)))
		var icon: TextureRect = _icon(int(node["icon"]), Vector2(side - 14.0, side - 14.0))
		if bool(node.get("featured", false)):
			icon.modulate = Color("#eeeeef")
		elif bool(node.get("root", false)):
			icon.modulate = Color("#f0e8d9")
		button.add_child(icon)
		if str(node.get("tier", "")) != "":
			var tier: Label = _label(str(node["tier"]), 9, WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
			tier.anchor_left = 0.58
			tier.anchor_top = 0.70
			tier.anchor_right = 0.96
			tier.anchor_bottom = 0.98
			tier.offset_left = 0
			tier.offset_top = 0
			tier.offset_right = 0
			tier.offset_bottom = 0
			button.add_child(tier)
		button.pressed.connect(_on_perk_pressed.bind(str(node["id"])))
		button.mouse_entered.connect(_on_perk_hovered.bind(str(node["id"])))
		_node_buttons[str(node["id"])] = button
		add_child(button)


func _create_right_sidebar() -> void:
	# Next-island settings card.
	var settings: PanelContainer = _panel(Rect2(1280, 345, 264, 172), PANEL, PANEL_EDGE, 1, 4)
	var settings_box: VBoxContainer = VBoxContainer.new()
	settings_box.add_theme_constant_override("separation", 5)
	settings_box.add_theme_constant_override("margin_left", 8)
	settings_box.add_theme_constant_override("margin_right", 8)
	settings_box.add_theme_constant_override("margin_top", 6)
	settings_box.add_theme_constant_override("margin_bottom", 5)
	settings.add_child(settings_box)
	settings_box.add_child(_label("Next Island Settings", 15, WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	settings_box.add_child(_label("Size: 64 × 64", 11, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	settings_box.add_child(_label("Resources", 14, WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	settings_box.add_child(_label("Estimated resources: 136", 11, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var resources: GridContainer = GridContainer.new()
	resources.columns = 5
	resources.add_theme_constant_override("h_separation", 4)
	resources.add_theme_constant_override("v_separation", 3)
	settings_box.add_child(resources)
	var resource_colors: Array[Color] = [GREEN, Color("#ddd2b1"), PURPLE, GOLD, GREEN, GOLD, RED_BRIGHT, GREEN, WHITE]
	var resource_values: Array[String] = ["31%", "9%", "12%", "12%", "3%", "6%", "6%", "11%", "9%"]
	var resource_icons: Array[int] = [49, 103, 936, 218, 400, 915, 52, 49, 103]
	for i: int in range(resource_values.size()):
		var cell: PanelContainer = _new_panel(PANEL_DEEP, PANEL_EDGE, 1, 4)
		cell.custom_minimum_size = Vector2(43, 24)
		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 1)
		cell.add_child(row)
		var glyph: TextureRect = _icon(resource_icons[i], Vector2(12, 12))
		glyph.modulate = resource_colors[i]
		row.add_child(glyph)
		row.add_child(_label(resource_values[i], 10, WHITE, HORIZONTAL_ALIGNMENT_CENTER))
		resources.add_child(cell)

	var artifacts: PanelContainer = _panel(Rect2(1280, 530, 264, 99), PANEL, PANEL_EDGE, 1, 4)
	var artifact_box: VBoxContainer = VBoxContainer.new()
	artifact_box.add_theme_constant_override("separation", 4)
	artifact_box.add_theme_constant_override("margin_left", 8)
	artifact_box.add_theme_constant_override("margin_right", 8)
	artifact_box.add_theme_constant_override("margin_top", 5)
	artifact_box.add_theme_constant_override("margin_bottom", 4)
	artifacts.add_child(artifact_box)
	artifact_box.add_child(_label("Selected Artifacts 4/8", 15, WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	var artifact_row: HBoxContainer = HBoxContainer.new()
	artifact_row.alignment = BoxContainer.ALIGNMENT_CENTER
	artifact_row.add_theme_constant_override("separation", 14)
	artifact_box.add_child(artifact_row)
	for pair: Array in [[121, GOLD], [915, Color("#ca795f")], [1030, Color("#e1a322")], [218, GOLD]]:
		var artifact: TextureRect = _icon(int(pair[0]), Vector2(28, 28))
		artifact.modulate = pair[1]
		artifact_row.add_child(artifact)

	var challenges: PanelContainer = _panel(Rect2(1280, 642, 264, 85), PANEL, PANEL_EDGE, 1, 4)
	var challenge_box: VBoxContainer = VBoxContainer.new()
	challenge_box.add_theme_constant_override("separation", 8)
	challenge_box.add_theme_constant_override("margin_left", 8)
	challenge_box.add_theme_constant_override("margin_right", 8)
	challenge_box.add_theme_constant_override("margin_top", 6)
	challenges.add_child(challenge_box)
	challenge_box.add_child(_label("Challenges 0/3", 15, WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	challenge_box.add_child(_label("None", 11, MUTED, HORIZONTAL_ALIGNMENT_CENTER))


func _create_reset_card() -> void:
	var card: PanelContainer = _panel(Rect2(314, 755, 248, 101), PANEL, PANEL_EDGE, 1, 4)
	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	body.add_theme_constant_override("margin_left", 8)
	body.add_theme_constant_override("margin_right", 8)
	body.add_theme_constant_override("margin_top", 7)
	body.add_theme_constant_override("margin_bottom", 6)
	card.add_child(body)
	var reset: Button = Button.new()
	reset.text = "Reset Upgrades"
	reset.custom_minimum_size = Vector2(230, 34)
	reset.focus_mode = Control.FOCUS_NONE
	reset.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	reset.add_theme_font_size_override("font_size", _font(15))
	reset.add_theme_color_override("font_color", WHITE)
	reset.add_theme_stylebox_override("normal", _flat_style(RED, GOLD, 1, 4))
	reset.add_theme_stylebox_override("hover", _flat_style(RED_BRIGHT, GOLD_BRIGHT, 1, 4))
	reset.add_theme_stylebox_override("pressed", _flat_style(Color("#642e39"), GOLD_BRIGHT, 2, 4))
	reset.pressed.connect(_reset_perks)
	body.add_child(reset)
	var copy: Label = _label("Reset your upgrades at any time\nand try a different path", 10, WHITE)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_rect(copy, Rect2(325, 800, 226, 43))
	add_child(copy)


func _create_drag_hint() -> void:
	var hint: PanelContainer = _panel(Rect2(1152, 788, 76, 48), Color("#111116"), PANEL_EDGE, 1, 5)
	var glyph: Label = _label("↕", 25, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	hint.add_child(glyph)
	var caption: Label = _label("Drag to move", 10, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_set_rect(caption, Rect2(1105, 837, 170, 18))
	add_child(caption)


func _create_detail_tooltip() -> void:
	_detail_panel = _panel(Rect2(944, 546, 247, 100), PANEL_DEEP, Color("#75684f"), 1, 2)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 3)
	stack.add_theme_constant_override("margin_left", 10)
	stack.add_theme_constant_override("margin_right", 8)
	stack.add_theme_constant_override("margin_top", 7)
	stack.add_theme_constant_override("margin_bottom", 5)
	_detail_panel.add_child(stack)
	_detail_title = _label("Starting Units II", 16, WHITE)
	_detail_title.add_theme_font_override("font", LORA_HEADING_FONT)
	_detail_body = _label("Start with +2 units", 12, WHITE)
	_detail_cost = _label("✦  350", 12, BLUE)
	stack.add_child(_detail_title)
	stack.add_child(_detail_body)
	stack.add_child(_detail_cost)


func _on_perk_hovered(perk_id: String) -> void:
	if _tooltip_is_purchase_result:
		return
	_hovered_node = perk_id
	_set_perk_detail(perk_id)


func _on_perk_pressed(perk_id: String) -> void:
	_hovered_node = perk_id
	if perk_id == "start_units":
		if _purchased.has(perk_id):
			_detail_title.text = "Starting Units II"
			_detail_body.text = "Already unlocked: +2 units"
			_detail_cost.text = "✓  Already purchased"
			_detail_cost.add_theme_color_override("font_color", GREEN)
			_tooltip_is_purchase_result = true
			return
		if _reputation < START_UNITS_COST:
			_detail_title.text = "Not enough reputation"
			_detail_body.text = "You need 350 reputation."
			_detail_cost.text = "✦  " + _format_reputation()
			_tooltip_is_purchase_result = true
			return
		_reputation -= START_UNITS_COST
		_purchased[perk_id] = true
		_update_reputation_values()
		_detail_title.text = "Starting Units II"
		_detail_body.text = "+2 starting units unlocked"
		_detail_cost.text = "✓  350 reputation spent"
		_detail_cost.add_theme_color_override("font_color", GREEN)
		var button: Button = _node_buttons[perk_id] as Button
		button.add_theme_stylebox_override("normal", _flat_style(Color("#1d2822"), GREEN, 2, 6))
	else:
		_set_perk_detail(perk_id)
		_detail_body.text = "Choose this path for your next kingdom."
		_detail_cost.text = "✦  Upgrade"
		_detail_cost.add_theme_color_override("font_color", BLUE)
	_tooltip_is_purchase_result = true


func _set_perk_detail(perk_id: String) -> void:
	if perk_id == "start_units":
		_detail_title.text = "Starting Units II"
		_detail_body.text = "Start with +2 units"
		_detail_cost.text = "✦  350"
		_detail_cost.add_theme_color_override("font_color", BLUE)
	else:
		_detail_title.text = "Kingdom upgrade"
		_detail_body.text = "Permanent bonus for the next island"
		_detail_cost.text = "✦  Reputation"
		_detail_cost.add_theme_color_override("font_color", BLUE)


func _reset_perks() -> void:
	if _purchased.has("start_units"):
		_reputation += START_UNITS_COST
		_purchased.erase("start_units")
		var button: Button = _node_buttons["start_units"] as Button
		button.add_theme_stylebox_override("normal", _flat_style(Color("#17151b"), GREEN, 2, 6))
	_update_reputation_values()
	_detail_title.text = "Upgrades reset"
	_detail_body.text = "Your reputation has been refunded."
	_detail_cost.text = "✦  " + _format_reputation()
	_detail_cost.add_theme_color_override("font_color", BLUE)
	_tooltip_is_purchase_result = true


func _show_status(title: String, body: String) -> void:
	_detail_title.text = title
	_detail_body.text = body
	_detail_cost.text = "✦  " + _format_reputation()
	_detail_cost.add_theme_color_override("font_color", BLUE)
	_tooltip_is_purchase_result = true


func _on_voyage_pressed() -> void:
	voyage_requested.emit()
	hide()


func _update_reputation_values() -> void:
	for label: Label in _rep_values:
		label.text = _format_reputation()


func _format_reputation() -> String:
	return str(_reputation)


func _font(reference_size: int) -> int:
	return maxi(8, roundi(float(reference_size) * size.x / DESIGN_SIZE.x))


func _label(text: String, reference_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, bold: bool = false) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", _font(reference_size))
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _panel(rect: Rect2, fill: Color, edge: Color, border: int = 1, radius: int = 4) -> PanelContainer:
	var panel: PanelContainer = _new_panel(fill, edge, border, radius)
	_set_rect(panel, rect)
	add_child(panel)
	return panel


func _new_panel(fill: Color, edge: Color, border: int = 1, radius: int = 4) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _flat_style(fill, edge, border, radius))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func _flat_style(fill: Color, edge: Color, border: int, radius: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 4.0
	style.content_margin_right = 4.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	return style


func _make_button(caption: String, rect: Rect2, accent: bool) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", _font(13))
	button.add_theme_color_override("font_color", WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	var fill: Color = RED if accent else PANEL
	button.add_theme_stylebox_override("normal", _flat_style(fill, GOLD, 1, 4))
	button.add_theme_stylebox_override("hover", _flat_style(RED_BRIGHT if accent else Color("#29262d"), GOLD_BRIGHT, 1, 4))
	button.add_theme_stylebox_override("pressed", _flat_style(Color("#642e39"), GOLD_BRIGHT, 2, 4))
	_set_rect(button, rect)
	add_child(button)
	return button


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


func _atlas_texture(tile_id: int) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = _atlas
	var column: int = tile_id % ATLAS_COLUMNS
	var row: int = int(tile_id / ATLAS_COLUMNS)
	texture.region = Rect2(float(column * ATLAS_STEP), float(row * ATLAS_STEP), ATLAS_CELL, ATLAS_CELL)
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
