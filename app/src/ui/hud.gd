extends Control

const ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-transparent.png"
const ATLAS_CELL_SIZE: int = 16
const ATLAS_STEP: int = 17
const PANEL: Color = Color("#17191f")
const PANEL_LIGHT: Color = Color("#22252d")
const PANEL_RAISED: Color = Color("#2a2d36")
const PANEL_BORDER: Color = Color("#49454a")
const TEXT_PRIMARY: Color = Color("#e8e0d0")
const TEXT_MUTED: Color = Color("#aaa6a0")
const GOLD: Color = Color("#e9c16f")
const RED: Color = Color("#82343d")
const GREEN: Color = Color("#81c79c")
const SIDE_WIDTH: float = 286.0

const RESOURCE_ROWS: Array[Dictionary] = [
	{"name": "GOLD", "value": "12.8k", "icon": 218, "tint": GOLD},
	{"name": "WOOD", "value": "486", "icon": 49, "tint": Color("#ca986f")},
	{"name": "STONE", "value": "302", "icon": 103, "tint": Color("#d3d0c7")},
	{"name": "FOOD", "value": "1.2k", "icon": 915, "tint": Color("#83c980")},
	{"name": "WORKERS", "value": "28 / 32", "icon": 25, "tint": TEXT_PRIMARY},
]

const BUILDING_CATALOG: Dictionary = {
	"Camp":
	[
		{"name": "Hut", "cost": "15 wood", "icon": 1030},
		{"name": "Lumber Camp", "cost": "20 wood", "icon": 49},
		{"name": "Quarry", "cost": "25 wood", "icon": 103},
		{"name": "Farm", "cost": "30 wood", "icon": 915},
		{"name": "Well", "cost": "20 stone", "icon": 690},
		{"name": "Storehouse", "cost": "35 wood", "icon": 121},
	],
	"Settlement":
	[
		{"name": "Cottage", "cost": "40 wood", "icon": 1030},
		{"name": "Sawmill", "cost": "60 wood", "icon": 52},
		{"name": "Stonecutter", "cost": "55 wood", "icon": 103},
		{"name": "Granary", "cost": "50 wood", "icon": 915},
		{"name": "Market", "cost": "80 gold", "icon": 237},
		{"name": "Harbor", "cost": "90 wood", "icon": 1000},
	],
	"Village":
	[
		{"name": "Watchtower", "cost": "100 wood", "icon": 933},
		{"name": "Bakery", "cost": "120 gold", "icon": 400},
		{"name": "Carpenter", "cost": "110 wood", "icon": 52},
		{"name": "Tavern", "cost": "140 gold", "icon": 400},
		{"name": "Chapel", "cost": "160 stone", "icon": 931},
		{"name": "Town Hall", "cost": "220 wood", "icon": 934},
	],
	"Specials":
	[
		{"name": "Campfire", "cost": "40 wood", "icon": 400},
		{"name": "Scarecrow", "cost": "70 wood", "icon": 151},
		{"name": "Shrine", "cost": "130 stone", "icon": 931},
		{"name": "Mine", "cost": "90 wood", "icon": 789},
		{"name": "Harbor", "cost": "90 wood", "icon": 1000},
		{"name": "Watchtower", "cost": "100 wood", "icon": 933},
	],
}

var _atlas: Texture2D
var _category: String = "Camp"
var _selected_building: String = "Nothing selected"
var _selected_label: Label
var _stage_progress: ProgressBar
var _stage_label: Label
var _upgrade_feedback: Label
var _speed_button: Button
var _speed_index: int = 1
var _stage_level: int = 2
var _build_cards: HBoxContainer
var _tab_buttons: Dictionary = {}


func _ready() -> void:
	_atlas = load(ATLAS_PATH) as Texture2D
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_top_bar()
	_build_island_sidebar()
	_build_bottom_bar()
	_refresh_build_cards()


func _build_top_bar() -> void:
	var bar: PanelContainer = _make_panel(PANEL, PANEL_BORDER)
	bar.name = "ResourceAndNavigationBar"
	bar.anchor_right = 1.0
	bar.offset_left = 12.0
	bar.offset_top = 10.0
	bar.offset_right = -12.0
	bar.offset_bottom = 62.0
	add_child(bar)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	for resource_variant: Variant in RESOURCE_ROWS:
		var resource: Dictionary = resource_variant
		row.add_child(_make_resource_chip(resource))

	var flexible_space: Control = Control.new()
	flexible_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(flexible_space)

	var island_title: VBoxContainer = VBoxContainer.new()
	island_title.alignment = BoxContainer.ALIGNMENT_CENTER
	island_title.add_child(_make_label("NORTHWATCH", 15, TEXT_PRIMARY))
	island_title.add_child(_make_label("VILLAGE II  ·  DAY 08", 9, GOLD))
	row.add_child(island_title)

	var second_spacer: Control = Control.new()
	second_spacer.custom_minimum_size.x = 22.0
	row.add_child(second_spacer)
	row.add_child(_make_small_button("⚙", "Settings"))
	row.add_child(_make_small_button("♛", "Kingdom overview"))


func _make_resource_chip(resource: Dictionary) -> Control:
	var chip: PanelContainer = _make_panel(PANEL_LIGHT, Color("#393942"))
	chip.custom_minimum_size = Vector2(112.0, 38.0)
	var content: HBoxContainer = HBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	chip.add_child(content)
	var resource_icon: TextureRect = _make_icon(int(resource["icon"]), Vector2(24.0, 24.0))
	resource_icon.modulate = resource["tint"]
	content.add_child(resource_icon)
	var labels: VBoxContainer = VBoxContainer.new()
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.add_child(_make_label(str(resource["name"]), 8, TEXT_MUTED))
	labels.add_child(_make_label(str(resource["value"]), 12, TEXT_PRIMARY))
	content.add_child(labels)
	return chip


func _build_island_sidebar() -> void:
	var sidebar: PanelContainer = _make_panel(PANEL, PANEL_BORDER)
	sidebar.name = "IslandAndUpgradePanel"
	sidebar.anchor_left = 1.0
	sidebar.anchor_right = 1.0
	sidebar.offset_left = -SIDE_WIDTH - 12.0
	sidebar.offset_top = 70.0
	sidebar.offset_right = -12.0
	sidebar.offset_bottom = -104.0
	add_child(sidebar)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 9)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 9)
	sidebar.add_child(margin)
	var sections: VBoxContainer = VBoxContainer.new()
	sections.add_theme_constant_override("separation", 8)
	margin.add_child(sections)

	var heading: HBoxContainer = HBoxContainer.new()
	heading.add_child(_make_label("ISLAND OVERVIEW", 12, TEXT_PRIMARY))
	var heading_spacer: Control = Control.new()
	heading_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(heading_spacer)
	heading.add_child(_make_label("III", 10, GOLD))
	sections.add_child(heading)

	var overview: PanelContainer = _make_panel(PANEL_LIGHT, Color("#393942"))
	sections.add_child(overview)
	var overview_rows: VBoxContainer = VBoxContainer.new()
	overview_rows.add_theme_constant_override("separation", 4)
	overview.add_child(overview_rows)
	overview_rows.add_child(_make_label("NORTHWATCH ISLAND", 11, GOLD))
	overview_rows.add_child(
		_make_label("Population      28 / 32     ·     12 working", 9, TEXT_PRIMARY)
	)
	overview_rows.add_child(
		_make_label("Island size       64 tiles     ·     3 regions", 9, TEXT_MUTED)
	)

	var stage_header: HBoxContainer = HBoxContainer.new()
	stage_header.add_child(_make_label("CURRENT STAGE", 10, TEXT_MUTED))
	var stage_spacer: Control = Control.new()
	stage_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_header.add_child(stage_spacer)
	_stage_label = _make_label("VILLAGE II", 10, GOLD)
	stage_header.add_child(_stage_label)
	sections.add_child(stage_header)
	_stage_progress = ProgressBar.new()
	_stage_progress.custom_minimum_size.y = 12.0
	_stage_progress.max_value = 5.0
	_stage_progress.value = 3.0
	_stage_progress.show_percentage = false
	_stage_progress.add_theme_stylebox_override(
		"background", _flat_style(PANEL_LIGHT, PANEL_BORDER, 1)
	)
	_stage_progress.add_theme_stylebox_override("fill", _flat_style(RED, RED, 0))
	sections.add_child(_stage_progress)

	var objective: Label = _make_label(
		"GOAL  ·  Build a thriving village  [ 3 / 5 ]", 9, TEXT_MUTED
	)
	sections.add_child(objective)
	var advance_button: Button = _make_stage_button()
	advance_button.custom_minimum_size.y = 28.0
	sections.add_child(advance_button)
	sections.add_child(_make_section_divider())
	sections.add_child(_make_label("ISLAND UPGRADES", 11, TEXT_PRIMARY))

	sections.add_child(_make_upgrade_card("Efficient Hands", "+15% gathering speed", "240 gold"))
	sections.add_child(_make_upgrade_card("Bountiful Fields", "+10% food production", "180 gold"))
	sections.add_child(_make_upgrade_card("Busy Harbor", "+1 merchant ship", "320 gold"))

	_upgrade_feedback = _make_label("Select an upgrade to preview its effect.", 8, TEXT_MUTED)
	sections.add_child(_upgrade_feedback)


func _make_upgrade_card(title: String, description: String, cost: String) -> Control:
	var card: PanelContainer = _make_panel(PANEL_LIGHT, Color("#383941"))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	card.add_child(row)
	var badge: TextureRect = _make_icon(218, Vector2(21.0, 21.0))
	badge.modulate = GOLD
	row.add_child(badge)
	var text_column: VBoxContainer = VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.add_child(_make_label(title, 10, TEXT_PRIMARY))
	text_column.add_child(_make_label(description, 8, TEXT_MUTED))
	row.add_child(text_column)
	var buy: Button = _make_button(cost, true)
	buy.custom_minimum_size = Vector2(66.0, 30.0)
	buy.add_theme_font_size_override("font_size", 8)
	buy.pressed.connect(_on_upgrade_pressed.bind(title, cost))
	row.add_child(buy)
	return card


func _build_bottom_bar() -> void:
	var bar: PanelContainer = _make_panel(PANEL, PANEL_BORDER)
	bar.name = "ConstructionToolbar"
	bar.anchor_top = 1.0
	bar.anchor_right = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = 12.0
	bar.offset_top = -96.0
	bar.offset_right = -12.0
	bar.offset_bottom = -10.0
	add_child(bar)

	var contents: VBoxContainer = VBoxContainer.new()
	contents.add_theme_constant_override("separation", 4)
	bar.add_child(contents)
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 5)
	contents.add_child(top_row)
	for tab_name: String in ["Camp", "Settlement", "Village", "Specials"]:
		var tab: Button = _make_button(tab_name, false)
		tab.toggle_mode = true
		tab.custom_minimum_size = Vector2(88.0, 24.0)
		tab.add_theme_font_size_override("font_size", 9)
		tab.pressed.connect(_on_tab_pressed.bind(tab_name))
		_tab_buttons[tab_name] = tab
		top_row.add_child(tab)
	var status_spacer: Control = Control.new()
	status_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(status_spacer)
	_selected_label = _make_label("BUILD   ·   Nothing selected", 9, TEXT_MUTED)
	top_row.add_child(_selected_label)
	_speed_button = _make_button("▶  1×", true)
	_speed_button.custom_minimum_size = Vector2(90.0, 24.0)
	_speed_button.add_theme_font_size_override("font_size", 9)
	_speed_button.pressed.connect(_on_speed_pressed)
	top_row.add_child(_speed_button)

	_build_cards = HBoxContainer.new()
	_build_cards.add_theme_constant_override("separation", 6)
	contents.add_child(_build_cards)


func _refresh_build_cards() -> void:
	if _build_cards == null:
		return
	for old_card: Node in _build_cards.get_children():
		_build_cards.remove_child(old_card)
		old_card.queue_free()
	for tab_name_variant: Variant in _tab_buttons.keys():
		var tab_name: String = str(tab_name_variant)
		var tab: Button = _tab_buttons[tab_name] as Button
		tab.button_pressed = tab_name == _category
	var entries: Array = BUILDING_CATALOG[_category]
	for entry_variant: Variant in entries:
		var entry: Dictionary = entry_variant
		var building_name: String = str(entry["name"])
		var icon_id: int = int(entry["icon"])
		var icon_texture: AtlasTexture = _make_atlas_texture(icon_id)
		var card: Button = _make_button(building_name + "\n" + str(entry["cost"]), false)
		card.custom_minimum_size = Vector2(110.0, 43.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_font_size_override("font_size", 8)
		card.icon = icon_texture
		card.expand_icon = true
		card.add_theme_constant_override("icon_max_width", 21)
		card.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.pressed.connect(_on_building_pressed.bind(building_name))
		_build_cards.add_child(card)


func _make_small_button(caption: String, description: String) -> Button:
	var button: Button = _make_button(caption, false)
	button.tooltip_text = description
	button.pressed.connect(_on_utility_pressed.bind(description))
	button.custom_minimum_size = Vector2(32.0, 30.0)
	button.add_theme_font_size_override("font_size", 14)
	return button


func _make_label(caption: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	return label


func _make_button(caption: String, accent: bool) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 10)
	button.add_theme_color_override("font_color", TEXT_PRIMARY)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_stylebox_override(
		"normal", _flat_style(RED if accent else PANEL_RAISED, PANEL_BORDER, 1)
	)
	button.add_theme_stylebox_override(
		"hover",
		_flat_style(
			Color("#a1434b") if accent else Color("#343842"),
			GOLD if accent else Color("#69636a"),
			1
		)
	)
	button.add_theme_stylebox_override("pressed", _flat_style(Color("#632a34"), GOLD, 1))
	button.add_theme_stylebox_override("focus", _flat_style(PANEL_RAISED, GOLD, 1))
	return button


func _make_panel(background: Color, border: Color) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _flat_style(background, border, 1))
	return panel


func _make_section_divider() -> HSeparator:
	var divider: HSeparator = HSeparator.new()
	divider.add_theme_stylebox_override("separator", _flat_style(PANEL_BORDER, PANEL_BORDER, 0))
	return divider


func _flat_style(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(2)
	style.content_margin_left = 7.0
	style.content_margin_top = 4.0
	style.content_margin_right = 7.0
	style.content_margin_bottom = 4.0
	return style


func _make_atlas_texture(tile_id: int) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = _atlas
	var atlas_column: int = tile_id % 49
	var atlas_row: int = int(tile_id / 49)
	texture.region = Rect2(
		float(atlas_column * ATLAS_STEP),
		float(atlas_row * ATLAS_STEP),
		float(ATLAS_CELL_SIZE),
		float(ATLAS_CELL_SIZE)
	)
	return texture


func _make_icon(tile_id: int, icon_size: Vector2) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.texture = _make_atlas_texture(tile_id)
	icon.custom_minimum_size = icon_size
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return icon


func _on_tab_pressed(tab_name: String) -> void:
	_category = tab_name
	_refresh_build_cards()


func _on_building_pressed(building_name: String) -> void:
	_selected_building = building_name
	_selected_label.text = "BUILD   ·   " + _selected_building
	_selected_label.add_theme_color_override("font_color", GOLD)


func _on_utility_pressed(action_name: String) -> void:
	_selected_label.text = "OPEN   ·   " + action_name
	_selected_label.add_theme_color_override("font_color", TEXT_PRIMARY)


func _on_upgrade_pressed(upgrade_name: String, cost: String) -> void:
	_upgrade_feedback.text = "Queued: " + upgrade_name + "  ·  " + cost
	_upgrade_feedback.add_theme_color_override("font_color", GREEN)


func _on_speed_pressed() -> void:
	_speed_index = (_speed_index + 1) % 3
	var speed_labels: Array[String] = ["Ⅱ  PAUSE", "▶  1×", "▶▶  2×"]
	_speed_button.text = speed_labels[_speed_index]


func _make_stage_button() -> Button:
	var button: Button = _make_button("ADVANCE STAGE", true)
	button.pressed.connect(_advance_stage)
	return button


func _advance_stage() -> void:
	_stage_level += 1
	_stage_progress.value = minf(_stage_progress.value + 1.0, _stage_progress.max_value)
	_stage_label.text = "VILLAGE " + ("II" if _stage_level < 4 else "III")
