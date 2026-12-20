extends Control

signal building_selected(building_name: String, atlas_tile_id: int)
signal start_wave_requested

const ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-transparent.png"
const ATLAS_CELL_SIZE: int = 16
const ATLAS_COLUMNS: int = 49
const TRANSPARENT_ATLAS_STEP: int = 17
const OUTLINED_ATLAS_STEP: int = 18
const OUTLINED_ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-outlined-18.png"
# Charcoal panels, warm ivory text, and brass accents keep the pixel-art map in focus.
const PANEL: Color = Color("#191a1e")
const PANEL_LIGHT: Color = Color("#24262b")
const PANEL_RAISED: Color = Color("#303239")
const PANEL_BORDER: Color = Color("#4a4c53")
const TEXT_PRIMARY: Color = Color("#eee8dc")
const TEXT_MUTED: Color = Color("#b0ada7")
const GOLD: Color = Color("#f0bf68")
const RED: Color = Color("#914650")
const GREEN: Color = Color("#8ec98c")
const SEA: Color = Color("#83aaa9")
const SIDE_WIDTH: float = 302.0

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
var _gold_value_label: Label
var _gold_amount: int = 12800
var _wave_status_label: Label
var _wave_button: Button
var _stage_progress: ProgressBar
var _charter_progress: ProgressBar
var _charter_count: Label
var _stage_label: Label
var _stage_objective: Label
var _stage_button: Button
var _upgrade_feedback: Label
var _speed_button: Button
var _speed_index: int = 1
var _stage_level: int = 2
var _build_cards: HBoxContainer
var _tab_buttons: Dictionary = {}
var _map_cursor_overlay: Control
var _cursor_outline_edges: Array[ColorRect] = []
var _cursor_preview: TextureRect


func _ready() -> void:
	_atlas = load(ATLAS_PATH) as Texture2D
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_create_map_cursor_overlay()
	_build_top_bar()
	_build_charter_card()
	_build_island_sidebar()
	_build_bottom_bar()
	_refresh_build_cards()


func _create_map_cursor_overlay() -> void:
	_map_cursor_overlay = Control.new()
	_map_cursor_overlay.name = "MapPlacementCursorOverlay"
	_map_cursor_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_cursor_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_cursor_overlay.z_index = 100
	add_child(_map_cursor_overlay)

	for edge_name: String in ["Top", "Bottom", "Left", "Right"]:
		var edge: ColorRect = ColorRect.new()
		edge.name = "TileHoverOutline" + edge_name
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		edge.color = GOLD
		edge.visible = false
		_map_cursor_overlay.add_child(edge)
		_cursor_outline_edges.append(edge)

	_cursor_preview = TextureRect.new()
	_cursor_preview.name = "SelectedBuildingPreview"
	_cursor_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_cursor_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cursor_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cursor_preview.modulate = Color(1.0, 1.0, 1.0, 0.65)
	_cursor_preview.visible = false
	_map_cursor_overlay.add_child(_cursor_preview)


func set_map_build_cursor(
	outline_rect: Rect2,
	preview_rect: Rect2,
	is_valid: bool,
	atlas_tile_id: int,
	has_preview: bool
) -> void:
	if outline_rect.size == Vector2.ZERO:
		for edge: ColorRect in _cursor_outline_edges:
			edge.visible = false
		_cursor_preview.visible = false
		return

	var border_color: Color = GOLD if is_valid else Color("#ed7979")
	var thickness: float = 3.0
	var edge_rects: Array[Rect2] = [
		Rect2(outline_rect.position, Vector2(outline_rect.size.x, thickness)),
		Rect2(
			Vector2(outline_rect.position.x, outline_rect.end.y - thickness),
			Vector2(outline_rect.size.x, thickness)
		),
		Rect2(outline_rect.position, Vector2(thickness, outline_rect.size.y)),
		Rect2(
			Vector2(outline_rect.end.x - thickness, outline_rect.position.y),
			Vector2(thickness, outline_rect.size.y)
		),
	]
	for i: int in range(_cursor_outline_edges.size()):
		var edge: ColorRect = _cursor_outline_edges[i]
		edge.position = edge_rects[i].position
		edge.size = edge_rects[i].size
		edge.color = border_color
		edge.visible = true

	if has_preview:
		var atlas_texture: AtlasTexture = AtlasTexture.new()
		atlas_texture.atlas = load(OUTLINED_ATLAS_PATH) as Texture2D
		atlas_texture.region = Rect2(
			float((atlas_tile_id % ATLAS_COLUMNS) * OUTLINED_ATLAS_STEP),
			float(int(atlas_tile_id / ATLAS_COLUMNS) * OUTLINED_ATLAS_STEP),
			float(ATLAS_CELL_SIZE + 2),
			float(ATLAS_CELL_SIZE + 2)
		)
		_cursor_preview.texture = atlas_texture
		_cursor_preview.position = preview_rect.position
		_cursor_preview.size = preview_rect.size
		_cursor_preview.modulate = Color(1.0, 1.0, 1.0, 0.65) if is_valid else Color(1.0, 0.42, 0.42, 0.75)
		_cursor_preview.visible = true
	else:
		_cursor_preview.visible = false


func _build_top_bar() -> void:
	var bar: PanelContainer = _make_panel(PANEL, PANEL_BORDER)
	bar.name = "ResourceAndNavigationBar"
	bar.anchor_right = 1.0
	bar.offset_left = 12.0
	bar.offset_top = 10.0
	bar.offset_right = -12.0
	bar.offset_bottom = 66.0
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
	island_title.custom_minimum_size.x = 190.0
	island_title.add_child(_make_label("NORTHWATCH", 16, TEXT_PRIMARY))
	island_title.add_child(_make_label("THE GREEN ISLES   ·   DAY 08", 9, GOLD))
	row.add_child(island_title)

	var second_spacer: Control = Control.new()
	second_spacer.custom_minimum_size.x = 22.0
	row.add_child(second_spacer)
	row.add_child(_make_small_button("⚙", "Settings"))
	row.add_child(_make_small_button("♛", "Kingdom overview"))


func _make_resource_chip(resource: Dictionary) -> Control:
	var chip: PanelContainer = _make_panel(PANEL_LIGHT, Color("#393942"))
	chip.custom_minimum_size = Vector2(116.0, 42.0)
	var content: HBoxContainer = HBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	chip.add_child(content)
	var resource_icon: TextureRect = _make_icon(int(resource["icon"]), Vector2(24.0, 24.0))
	resource_icon.modulate = resource["tint"]
	content.add_child(resource_icon)
	var labels: VBoxContainer = VBoxContainer.new()
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_child(_make_label(str(resource["name"]), 8, TEXT_MUTED))
	var value_label: Label = _make_label(str(resource["value"]), 12, TEXT_PRIMARY)
	if str(resource["name"]) == "GOLD":
		_gold_value_label = value_label
	labels.add_child(value_label)
	content.add_child(labels)
	return chip


func _build_charter_card() -> void:
	var card: PanelContainer = _make_panel(PANEL, PANEL_BORDER)
	card.name = "KingsCharter"
	card.offset_left = 12.0
	card.offset_top = 76.0
	card.offset_right = 244.0
	card.offset_bottom = 217.0
	add_child(card)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	card.add_child(content)
	var title_row: HBoxContainer = HBoxContainer.new()
	var charter_title: Label = _make_label("TODAY'S CHARTER", 10, GOLD)
	charter_title.custom_minimum_size.x = 126.0
	title_row.add_child(charter_title)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(spacer)
	var charter_badge: Label = _make_label("✦ 03", 9, SEA)
	charter_badge.custom_minimum_size.x = 34.0
	title_row.add_child(charter_badge)
	content.add_child(title_row)
	content.add_child(_make_label("A village fit for a crown.", 11, TEXT_PRIMARY))
	content.add_child(_make_label("Raise the island to its next era.", 8, TEXT_MUTED))
	_charter_progress = ProgressBar.new()
	_charter_progress.custom_minimum_size.y = 10.0
	_charter_progress.max_value = 5.0
	_charter_progress.value = 3.0
	_charter_progress.show_percentage = false
	_charter_progress.add_theme_stylebox_override("background", _flat_style(PANEL_LIGHT, PANEL_BORDER, 1))
	_charter_progress.add_theme_stylebox_override("fill", _flat_style(GREEN, GREEN, 0))
	content.add_child(_charter_progress)
	var footer: HBoxContainer = HBoxContainer.new()
	var settlers_label: Label = _make_label("SETTLERS READY", 8, TEXT_MUTED)
	settlers_label.custom_minimum_size.x = 100.0
	footer.add_child(settlers_label)
	var footer_spacer: Control = Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	_charter_count = _make_label("3 / 5", 9, GOLD)
	_charter_count.custom_minimum_size.x = 34.0
	footer.add_child(_charter_count)
	content.add_child(footer)


func _build_island_sidebar() -> void:
	var sidebar: PanelContainer = _make_panel(PANEL, PANEL_BORDER)
	sidebar.name = "IslandAndUpgradePanel"
	sidebar.anchor_left = 1.0
	sidebar.anchor_right = 1.0
	sidebar.anchor_bottom = 1.0
	sidebar.offset_left = -SIDE_WIDTH - 12.0
	sidebar.offset_top = 74.0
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
	var journal_title: Label = _make_label("KINGDOM JOURNAL", 12, TEXT_PRIMARY)
	journal_title.custom_minimum_size.x = 160.0
	heading.add_child(journal_title)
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
	overview_rows.add_child(_make_label("✦  NORTHWATCH ISLAND", 11, GOLD))
	overview_rows.add_child(
		_make_label("Settlers          28 / 32     ·     12 at work", 9, TEXT_PRIMARY)
	)
	overview_rows.add_child(
		_make_label("Land              64 tiles    ·     3 districts", 9, TEXT_MUTED)
	)

	var stage_header: HBoxContainer = HBoxContainer.new()
	var current_stage_caption: Label = _make_label("CURRENT STAGE", 10, TEXT_MUTED)
	current_stage_caption.custom_minimum_size.x = 130.0
	stage_header.add_child(current_stage_caption)
	var stage_spacer: Control = Control.new()
	stage_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_header.add_child(stage_spacer)
	_stage_label = _make_label("VILLAGE II", 10, GOLD)
	_stage_label.custom_minimum_size.x = 82.0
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
	_stage_progress.add_theme_stylebox_override("fill", _flat_style(GOLD, GOLD, 0))
	sections.add_child(_stage_progress)

	_stage_objective = _make_label(
		"GOAL  ·  Build a thriving village  [ 3 / 5 ]", 9, TEXT_MUTED
	)
	sections.add_child(_stage_objective)
	_stage_button = _make_stage_button()
	_stage_button.custom_minimum_size.y = 30.0
	sections.add_child(_stage_button)
	sections.add_child(_make_section_divider())
	sections.add_child(_make_label("ISLAND IMPROVEMENTS", 11, TEXT_PRIMARY))

	sections.add_child(_make_upgrade_card("Efficient Hands", "+15% gathering speed", "240 gold"))
	sections.add_child(_make_upgrade_card("Bountiful Fields", "+10% food production", "180 gold"))
	sections.add_child(_make_upgrade_card("Busy Harbor", "+1 merchant ship", "320 gold"))

	_upgrade_feedback = _make_label("Select an upgrade to preview its effect.", 8, TEXT_MUTED)
	sections.add_child(_upgrade_feedback)
	sections.add_child(_make_section_divider())
	var traits_heading: HBoxContainer = HBoxContainer.new()
	var traits_title: Label = _make_label("ISLAND BLESSINGS", 10, TEXT_PRIMARY)
	traits_title.custom_minimum_size.x = 144.0
	traits_heading.add_child(traits_title)
	var traits_spacer: Control = Control.new()
	traits_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	traits_heading.add_child(traits_spacer)
	var traits_badge: Label = _make_label("NORTHWARD", 8, SEA)
	traits_badge.custom_minimum_size.x = 64.0
	traits_heading.add_child(traits_badge)
	sections.add_child(traits_heading)
	sections.add_child(_make_trait_row(49, "Pinewood thicket", "Wood gathering  +12%", GREEN))
	sections.add_child(_make_trait_row(103, "Granite shelf", "Stone yield  +8%", TEXT_MUTED))


func _make_trait_row(icon_id: int, title: String, detail: String, tint: Color) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var icon: TextureRect = _make_icon(icon_id, Vector2(20.0, 20.0))
	icon.modulate = tint
	row.add_child(icon)
	var labels: VBoxContainer = VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_child(_make_label(title, 9, TEXT_PRIMARY))
	labels.add_child(_make_label(detail, 8, TEXT_MUTED))
	row.add_child(labels)
	return row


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
	_selected_label.custom_minimum_size.x = 175.0
	top_row.add_child(_selected_label)
	_wave_status_label = _make_label("DEFENSE READY", 9, SEA)
	_wave_status_label.custom_minimum_size.x = 130.0
	top_row.add_child(_wave_status_label)
	_wave_button = _make_button("START WAVE", true)
	_wave_button.custom_minimum_size = Vector2(112.0, 24.0)
	_wave_button.add_theme_font_size_override("font_size", 9)
	_wave_button.pressed.connect(_on_start_wave_pressed)
	top_row.add_child(_wave_button)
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
		card.pressed.connect(_on_building_pressed.bind(building_name, icon_id))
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
	label.custom_minimum_size.y = float(font_size + 5)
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
	var atlas_column: int = tile_id % ATLAS_COLUMNS
	var atlas_row: int = int(tile_id / ATLAS_COLUMNS)
	texture.region = Rect2(
		float(atlas_column * TRANSPARENT_ATLAS_STEP),
		float(atlas_row * TRANSPARENT_ATLAS_STEP),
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
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return icon


func _on_tab_pressed(tab_name: String) -> void:
	_category = tab_name
	_refresh_build_cards()


func _on_building_pressed(building_name: String, atlas_tile_id: int) -> void:
	_selected_building = building_name
	_selected_label.text = "BUILD   ·   " + _selected_building
	_selected_label.add_theme_color_override("font_color", GOLD)
	building_selected.emit(building_name, atlas_tile_id)


func award_gold(amount: int) -> void:
	_gold_amount += maxi(0, amount)
	if _gold_value_label != null:
		_gold_value_label.text = _format_gold_amount(_gold_amount)


func set_wave_status(status: String, button_text: String, can_start: bool) -> void:
	if _wave_status_label != null:
		_wave_status_label.text = status
	if _wave_button != null:
		_wave_button.text = button_text
		_wave_button.disabled = not can_start


func _format_gold_amount(amount: int) -> String:
	if amount >= 1000:
		return str(snappedf(float(amount) / 1000.0, 0.01)) + "k"
	return str(amount)


func _on_start_wave_pressed() -> void:
	start_wave_requested.emit()


func notify_building_placed(building_name: String, cell: Vector2i) -> void:
	_selected_label.text = "PLACED   ·   %s  [%d, %d]" % [building_name, cell.x, cell.y]
	_selected_label.add_theme_color_override("font_color", GREEN)


func notify_placement_rejected() -> void:
	_selected_label.text = "CAN'T BUILD HERE"
	_selected_label.add_theme_color_override("font_color", RED)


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
	if _stage_progress.value >= _stage_progress.max_value:
		return
	_stage_level = mini(_stage_level + 1, 5)
	_stage_progress.value = minf(_stage_progress.value + 1.0, _stage_progress.max_value)
	_charter_progress.value = _stage_progress.value
	_charter_count.text = "%d / %d" % [int(_charter_progress.value), int(_charter_progress.max_value)]
	_stage_objective.text = "GOAL  ·  Build a thriving village  [ %d / %d ]" % [
		int(_stage_progress.value), int(_stage_progress.max_value)
	]
	_stage_label.text = "VILLAGE " + ("II" if _stage_level < 3 else "III")
	if _stage_progress.value >= _stage_progress.max_value:
		_stage_button.text = "KINGDOM THRIVING"
		_stage_button.disabled = true
		_upgrade_feedback.text = "The King may soon grant a new charter."
		_upgrade_feedback.add_theme_color_override("font_color", GOLD)
