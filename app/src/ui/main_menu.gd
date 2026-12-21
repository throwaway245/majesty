extends Control

## The game's front door.
##
## Layout follows the in-game reference screen: a single full-bleed wallpaper
## (the promotional key art, copied into assets/branding/) behind the whole
## menu, a left icon rail, a centered serif heading, a column of primary
## actions, and stacked info cards on the right. Every control is built in code
## — no scene files — and the wallpaper is the one and only background image
## the menu draws.

signal continue_requested(slot_id: String)
signal load_requested(slot_id: String)
signal new_game_requested(slot_id: String)
signal quit_requested

const DESIGN_SIZE: Vector2 = Vector2(1568.0, 882.0)
const WALLPAPER_PATH: String = "res://assets/branding/main_menu_wallpaper.png"
const LOGO_PATH: String = "res://assets/branding/main_menu_logo.png"
const ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-transparent.png"
const LORA_HEADING_FONT: Font = preload("res://assets/fonts/Lora-SemiBold.ttf")
const ATLAS_STEP: int = 17
const ATLAS_CELL: int = 16
const ATLAS_COLUMNS: int = 49
# Outlined heart sprites (full / hollow) for the save-card hearts, from the
# 18px outlined atlas that the in-game castle hearts also use.
const OUTLINED_ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-outlined-18.png"
const OUTLINED_ATLAS_STEP: int = 18
const HEART_FULL_TILE_ID: int = 529
const HEART_EMPTY_TILE_ID: int = 530
const SAVE_SLOTS_SCRIPT: GDScript = preload("res://src/core/save_slots.gd")

# Palette lifted from the in-game screens so the menu belongs to the same game.
const INK: Color = Color("#0d0d0f")
const PANEL: Color = Color("#17161d")
const PANEL_DEEP: Color = Color("#111116")
const SLOT_FILL: Color = Color("#161419")
const BORDER: Color = Color("#403c48")
const BORDER_SOFT: Color = Color("#2b2831")
const GOLD: Color = Color("#c2a66d")
const GOLD_BRIGHT: Color = Color("#e1c68e")
const RED: Color = Color("#8d3b40")
const RED_BRIGHT: Color = Color("#a95159")
const TEXT: Color = Color("#e9e3d8")
const MUTED: Color = Color("#b8b1b4")
const DIM: Color = Color("#7d7680")
const GREEN: Color = Color("#90b984")

# Reference-art atlas tiles reused for rail glyphs and slot icons.
const ICON_CROWN_OPEN: int = 140
const ICON_CHEST_CLOSED: int = 302
const ICON_CHEST_OPEN: int = 303
const ICON_DOOR_CLOSED: int = 444
const ICON_DOOR_OPEN: int = 448
const ICON_SCROLL: int = 768
const ICON_SWIRL: int = 1000
const ICON_BANNER: int = 409
const ICON_TROPHY: int = 824
const ICON_COIN: int = 218
const ICON_KING: int = 175
const ICON_HEART_CANDIDATE: int = 32
const ICON_WOOD: int = 49
const ICON_STONE: int = 103
const ICON_FOOD: int = 915
const ICON_IRON: int = 103
const ICON_GOLD: int = 218
const ICON_WATER: int = 896

const RESOURCE_ICONS: Dictionary = {
	"wood": ICON_WOOD,
	"stone": ICON_STONE,
	"food": ICON_FOOD,
	"iron": ICON_IRON,
	"gold": ICON_GOLD,
	"water": ICON_WATER,
}
const RESOURCE_ORDER: Array[String] = ["wood", "stone", "food", "iron", "gold", "water"]

var _atlas: Texture2D
var _save_slots: RefCounted
var _session_state: RefCounted

var _continue_button: Button
var _load_button: Button
var _new_button: Button
var _quit_button: Button
var _rail_buttons: Array[Button] = []
var _slot_buttons: Dictionary = {}
var _slot_frames: Dictionary = {}

var _load_dialog: Control
var _load_rows: VBoxContainer
var _confirm_dialog: Control
var _confirm_body: Label
var _confirm_yes: Button
var _confirm_no: Button
var _confirm_row: HBoxContainer
var _pending_action: Callable
var _pending_slot_id: String = ""

var _select_panel_title: Label
var _select_panel_summary: Label
var _select_panel_hearts: HBoxContainer
var _select_panel_state: Label
var _select_panel_resources: HBoxContainer
var _details_title: Label
var _details_body: Label
var _details_footer: Label
var _capacity_label: Label

var _selected_slot_id: String = ""
var _hover_reticle: Panel
var _status_label: Label
var _title_logo: TextureRect
var _built: bool = false


func configure(save_slots: RefCounted, session_state: RefCounted) -> void:
	_save_slots = save_slots
	_session_state = session_state
	if _built:
		_refresh_from_disk()


func _ready() -> void:
	_adopt_session()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_atlas = load(ATLAS_PATH) as Texture2D
	_create_wallpaper()
	_create_scrim()
	_create_left_rail()
	_create_header()
	_create_action_column()
	_create_right_cards()
	_create_load_dialog()
	_create_confirm_dialog()
	_create_status_line()
	_built = true
	_refresh_from_disk()
	_connect_session()


## The menu runs standalone in tests and inside the game under the Session
## autoload. When the autoload is present it owns saves and scene changes.
func _adopt_session() -> void:
	var session: Node = _get_session()
	if session != null:
		if _save_slots == null:
			_save_slots = session.get("save_slots") as RefCounted
		if _session_state == null:
			_session_state = session.get("run_state") as RefCounted
	if _save_slots == null:
		_save_slots = SAVE_SLOTS_SCRIPT.new()


func _get_session() -> Node:
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("Session")


func _connect_session() -> void:
	var session: Node = _get_session()
	if session == null:
		return
	# The autoload routes every command; the menu only announces intent, so it
	# stays usable on its own in tests where no Session exists.
	if not continue_requested.is_connected(_on_continue_slot_chosen):
		continue_requested.connect(_on_continue_slot_chosen)
	if not load_requested.is_connected(_on_load_slot_chosen):
		load_requested.connect(_on_load_slot_chosen)
	if not new_game_requested.is_connected(_on_new_game_slot_chosen):
		new_game_requested.connect(_on_new_game_slot_chosen)
	if not quit_requested.is_connected(Callable(session, "quit_game")):
		quit_requested.connect(Callable(session, "quit_game"))


func _on_continue_slot_chosen(slot_id: String) -> void:
	# "Continue" always resumes the newest save, whatever slot it lives in.
	var session: Node = _get_session()
	if session == null:
		return
	if not bool(session.call("load_game", slot_id)):
		session.call("continue_game")


func _on_load_slot_chosen(slot_id: String) -> void:
	var session: Node = _get_session()
	if session != null:
		session.call("load_game", slot_id)


func _on_new_game_slot_chosen(_slot_id: String) -> void:
	var session: Node = _get_session()
	if session != null:
		session.call("start_new_game")


# --------------------------------------------------------------------------
# Wallpaper
# --------------------------------------------------------------------------

func _create_wallpaper() -> void:
	# One single image covers the entire menu; it is never tiled or repeated.
	var wallpaper: TextureRect = TextureRect.new()
	wallpaper.name = "Wallpaper"
	wallpaper.texture = load(WALLPAPER_PATH) as Texture2D
	wallpaper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wallpaper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# The promotional art is a smooth painting (unlike the 1-bit sprites), so it
	# is filtered linearly even though the project default is nearest.
	wallpaper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	wallpaper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallpaper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wallpaper.z_index = -20
	add_child(wallpaper)


func _create_scrim() -> void:
	# Two stacked shades keep the painted wallpaper bright in the middle while
	# giving the heading, the action column, and the right-hand cards a dark
	# bed to sit on.
	var shade: TextureRect = TextureRect.new()
	shade.name = "ReadingVignette"
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.z_index = -19
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(0.03, 0.03, 0.06, 0.05))
	gradient.set_color(1, Color(0.03, 0.03, 0.06, 0.55))
	gradient.add_point(0.45, Color(0.03, 0.03, 0.06, 0.18))
	gradient.add_point(0.72, Color(0.03, 0.03, 0.06, 0.52))
	gradient.add_point(0.90, Color(0.03, 0.03, 0.06, 0.70))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.30)
	texture.fill_to = Vector2(1.02, 1.12)
	shade.texture = texture
	add_child(shade)

	# Even darkening behind the central column so the serif title stays legible
	# over the brightest part of the castle.
	var column_shade: TextureRect = TextureRect.new()
	column_shade.name = "ColumnShade"
	column_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column_shade.z_index = -18
	var column_gradient: Gradient = Gradient.new()
	column_gradient.set_color(0, Color(0.02, 0.02, 0.05, 0.0))
	column_gradient.set_color(1, Color(0.02, 0.02, 0.05, 0.0))
	column_gradient.add_point(0.30, Color(0.02, 0.02, 0.05, 0.0))
	column_gradient.add_point(0.48, Color(0.02, 0.02, 0.05, 0.42))
	column_gradient.add_point(0.65, Color(0.02, 0.02, 0.05, 0.46))
	column_gradient.add_point(0.80, Color(0.02, 0.02, 0.05, 0.0))
	var column_texture: GradientTexture2D = GradientTexture2D.new()
	column_texture.gradient = column_gradient
	column_texture.width = 256
	column_texture.height = 8
	column_texture.fill = GradientTexture2D.FILL_LINEAR
	column_texture.fill_from = Vector2(0.0, 0.5)
	column_texture.fill_to = Vector2(1.0, 0.5)
	column_shade.texture = column_texture
	add_child(column_shade)


# --------------------------------------------------------------------------
# Chrome
# --------------------------------------------------------------------------

func _create_left_rail() -> void:
	var caption: Label = _label("Tab", 10, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	caption.add_theme_stylebox_override("normal", _flat(PANEL, BORDER, 1, 4))
	_set_rect(caption, Rect2(26, 120, 40, 18))
	add_child(caption)

	var rail: PanelContainer = _panel(Rect2(22, 136, 46, 214), PANEL, BORDER, 1, 5)
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "RailSlots"
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 4)
	rail.add_child(column)
	var rail_entries: Array[Dictionary] = [
		{"icon": ICON_CROWN_OPEN, "tooltip": "Kingdom overview", "name": "Overview"},
		{"icon": ICON_SWIRL, "tooltip": "Royal pantry & intake rule", "name": "Pantry"},
		{"icon": ICON_CHEST_CLOSED, "tooltip": "Saves", "name": "Saves", "selected": true},
		{"icon": ICON_BANNER, "tooltip": "The Chronicle", "name": "Chronicle"},
		{"icon": ICON_SCROLL, "tooltip": "Reliquary", "name": "Reliquary"},
	]
	for entry: Dictionary in rail_entries:
		var is_selected: bool = bool(entry.get("selected", false))
		var slot: Button = Button.new()
		slot.name = "Rail" + str(entry["name"])
		slot.focus_mode = Control.FOCUS_NONE
		slot.tooltip_text = str(entry["tooltip"])
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot.custom_minimum_size = Vector2(34, 34)
		slot.icon = _atlas_texture(int(entry["icon"]))
		slot.expand_icon = true
		slot.add_theme_constant_override("icon_max_width", 22)
		slot.modulate = Color(1, 1, 1, 1.0) if is_selected else Color(1, 1, 1, 0.42)
		slot.add_theme_stylebox_override("normal", _flat(PANEL_DEEP, BORDER, 1, 3))
		slot.add_theme_stylebox_override("hover", _flat(Color("#24222b"), GOLD, 1, 3))
		slot.add_theme_stylebox_override("pressed", _flat(Color("#33292d"), GOLD, 1, 3))
		slot.pressed.connect(_on_rail_pressed.bind(str(entry["name"]), str(entry["tooltip"])))
		column.add_child(slot)
		_rail_buttons.append(slot)
		if is_selected:
			# Gold outline + "!" pip, exactly like the reference rail.
			var frame: Panel = Panel.new()
			frame.name = "RailSelection"
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			frame.add_theme_stylebox_override("panel", _flat(Color(0, 0, 0, 0), GOLD, 2, 3))
			frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			frame.offset_left = -1.0
			frame.offset_top = -1.0
			frame.offset_right = 1.0
			frame.offset_bottom = 1.0
			slot.add_child(frame)
			_add_notice_pip(slot)


func _add_notice_pip(parent: Button) -> void:
	var pip: Label = Label.new()
	pip.name = "NoticePip"
	pip.text = "!"
	pip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pip.add_theme_font_size_override("font_size", 10)
	pip.add_theme_color_override("font_color", INK)
	pip.add_theme_stylebox_override("normal", _flat(GOLD_BRIGHT, GOLD_BRIGHT, 0, 8))
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip.anchor_left = 1.0
	pip.anchor_top = 0.0
	pip.anchor_right = 1.0
	pip.anchor_bottom = 0.0
	pip.offset_left = -5.0
	pip.offset_top = -6.0
	pip.offset_right = 11.0
	pip.offset_bottom = 10.0
	parent.add_child(pip)


func _create_header() -> void:
	# The logo lockup *is* the title: the promotional art already carries the
	# weathered serif wordmark and the gold crown, so the menu draws it once
	# instead of re-typesetting the name underneath it.
	_title_logo = TextureRect.new()
	_title_logo.name = "MenuTitleLogo"
	_title_logo.texture = load(LOGO_PATH) as Texture2D
	_title_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Painted lockup, not a 1-bit sprite: filter it linearly like the wallpaper.
	_title_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_title_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_rect(_title_logo, Rect2(468, 136, 632, 216))
	add_child(_title_logo)

	var subtitle: Label = _label(
		"Feed the Heart  ·  hold the Wall  ·  reign again", 13, MUTED, HORIZONTAL_ALIGNMENT_CENTER
	)
	subtitle.name = "MenuSubtitle"
	subtitle.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	subtitle.add_theme_constant_override("shadow_offset_y", 2)
	subtitle.add_theme_constant_override("shadow_outline_size", 4)
	_set_rect(subtitle, Rect2(400, 368, 768, 20))
	add_child(subtitle)

	var rule: ColorRect = ColorRect.new()
	rule.name = "HeaderRule"
	rule.color = Color("#5a5340")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_rect(rule, Rect2(744, 396, 80, 1))
	add_child(rule)


func _create_action_column() -> void:
	_continue_button = _action_button(
		"CONTINUE GAME", 30, Rect2(430, 442, 300, 52), _on_continue_pressed
	)
	_continue_button.name = "ContinueGameButton"
	_new_button = _action_button(
		"NEW GAME", 16, Rect2(430, 506, 300, 44), _on_new_game_pressed
	)
	_new_button.name = "NewGameButton"
	_load_button = _action_button(
		"LOAD GAME", 16, Rect2(430, 560, 300, 44), _on_load_pressed
	)
	_load_button.name = "LoadGameButton"
	_quit_button = _action_button(
		"QUIT GAME", 16, Rect2(430, 614, 300, 44), _on_quit_pressed
	)
	_quit_button.name = "QuitGameButton"


func _action_button(
	caption: String, reference_size: int, rect: Rect2, handler: Callable
) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", _font(reference_size))
	button.add_theme_font_override("font", LORA_HEADING_FONT)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", Color("#fff6e4"))
	button.add_theme_color_override("font_pressed_color", GOLD_BRIGHT)
	button.add_theme_color_override("font_disabled_color", DIM)
	button.add_theme_stylebox_override("normal", _flat(RED, Color("#b0544f"), 1, 4))
	button.add_theme_stylebox_override("hover", _flat(Color("#a8525a"), GOLD_BRIGHT, 2, 4))
	button.add_theme_stylebox_override("pressed", _flat(Color("#6f2f35"), GOLD_BRIGHT, 2, 4))
	button.add_theme_stylebox_override("disabled", _flat(Color("#242229"), BORDER_SOFT, 1, 4))
	button.pressed.connect(handler)
	_set_rect(button, rect)
	add_child(button)
	return button


func _create_right_cards() -> void:
	var column: Panel = Panel.new()
	column.name = "RightColumn"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_stylebox_override("panel", _flat(Color(0.04, 0.04, 0.06, 0.82), Color(0, 0, 0, 0), 0, 8))
	_set_rect(column, Rect2(1282, 336, 262, 464))
	add_child(column)

	# --- save selection card ------------------------------------------------
	var select_panel: PanelContainer = _panel(Rect2(1290, 344, 246, 214), PANEL, BORDER, 1, 4)
	select_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var select_body: VBoxContainer = VBoxContainer.new()
	select_body.add_theme_constant_override("separation", 5)
	select_body.add_theme_constant_override("margin_left", 8)
	select_body.add_theme_constant_override("margin_right", 8)
	select_body.add_theme_constant_override("margin_top", 6)
	select_body.add_theme_constant_override("margin_bottom", 6)
	select_panel.add_child(select_body)

	var select_caption: Label = _label("SELECTED SAVE", 10, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	select_body.add_child(select_caption)
	_select_panel_title = _label("—", 15, TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
	_select_panel_title.add_theme_font_override("font", LORA_HEADING_FONT)
	select_body.add_child(_select_panel_title)
	_select_panel_summary = _label("no save selected", 11, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	select_body.add_child(_select_panel_summary)
	_select_panel_hearts = HBoxContainer.new()
	_select_panel_hearts.alignment = BoxContainer.ALIGNMENT_CENTER
	_select_panel_hearts.add_theme_constant_override("separation", 4)
	_select_panel_hearts.visible = false
	select_body.add_child(_select_panel_hearts)
	_select_panel_state = _label("select a slot below", 10, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	select_body.add_child(_select_panel_state)

	var divider: ColorRect = ColorRect.new()
	divider.color = Color("#5a5340")
	divider.custom_minimum_size = Vector2(90, 1)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	select_body.add_child(divider)

	var store_caption: Label = _label("Royal stores", 10, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	select_body.add_child(store_caption)
	_select_panel_resources = HBoxContainer.new()
	_select_panel_resources.alignment = BoxContainer.ALIGNMENT_CENTER
	_select_panel_resources.add_theme_constant_override("separation", 8)
	select_body.add_child(_select_panel_resources)

	# --- save slot grid -----------------------------------------------------
	var slots_panel: PanelContainer = _panel(Rect2(1290, 566, 246, 124), PANEL, BORDER, 1, 4)
	slots_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slots_body: VBoxContainer = VBoxContainer.new()
	slots_body.add_theme_constant_override("separation", 5)
	slots_body.add_theme_constant_override("margin_left", 8)
	slots_body.add_theme_constant_override("margin_right", 8)
	slots_body.add_theme_constant_override("margin_top", 6)
	slots_body.add_theme_constant_override("margin_bottom", 6)
	slots_panel.add_child(slots_body)
	slots_body.add_child(_label("SAVE SLOTS", 10, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var slot_row: HBoxContainer = HBoxContainer.new()
	slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slot_row.add_theme_constant_override("separation", 6)
	slots_body.add_child(slot_row)
	_capacity_label = _label("0 / 3 manual slots in use", 10, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	slots_body.add_child(_capacity_label)

	# --- details card -------------------------------------------------------
	var details_panel: PanelContainer = _panel(Rect2(1290, 698, 246, 94), PANEL, BORDER, 1, 4)
	details_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var details_body: VBoxContainer = VBoxContainer.new()
	details_body.add_theme_constant_override("separation", 4)
	details_body.add_theme_constant_override("margin_left", 8)
	details_body.add_theme_constant_override("margin_right", 8)
	details_body.add_theme_constant_override("margin_top", 6)
	details_body.add_theme_constant_override("margin_bottom", 6)
	details_panel.add_child(details_body)
	_details_title = _label("CURRENT RUN", 10, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	details_body.add_child(_details_title)
	_details_body = _label("nothing played yet", 11, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_details_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details_body.custom_minimum_size.x = 210.0
	_details_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_body.add_child(_details_body)
	_details_footer = _label("", 10, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	details_body.add_child(_details_footer)

	# The slot grid buttons live on the root control so they can use real
	# Button styling; add them after the panels so they draw on top.
	for slot_id: String in _save_slots.call("get_slot_ids") as Array:
		slot_row.add_child(_build_slot_button(slot_id))


func _build_slot_button(slot_id: String) -> Button:
	var is_auto: bool = slot_id == "autosave"
	var button: Button = Button.new()
	button.name = "SlotButton_%s" % slot_id
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(48, 48)
	button.icon = _atlas_texture(ICON_CHEST_OPEN if is_auto else ICON_CHEST_CLOSED)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 26)
	button.add_theme_stylebox_override("normal", _flat(SLOT_FILL, BORDER, 1, 3))
	button.add_theme_stylebox_override("hover", _flat(Color("#221f28"), GOLD, 2, 3))
	button.add_theme_stylebox_override("pressed", _flat(Color("#2c2530"), GOLD_BRIGHT, 2, 3))
	button.tooltip_text = "Auto save" if is_auto else "Save slot %s" % slot_id.trim_prefix("slot_")
	button.pressed.connect(_on_slot_pressed.bind(slot_id))
	_slot_buttons[slot_id] = button

	var key: Label = _label("A" if is_auto else slot_id.trim_prefix("slot_"), 9, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	key.name = "KeyLabel"
	key.anchor_right = 1.0
	key.anchor_bottom = 1.0
	key.offset_left = 0.0
	key.offset_top = -14.0
	key.offset_right = -2.0
	key.offset_bottom = -1.0
	button.add_child(key)
	return button


func _create_status_line() -> void:
	_status_label = _label("", 11, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_status_label.name = "MenuStatus"
	_status_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_status_label.add_theme_constant_override("shadow_offset_y", 2)
	_status_label.add_theme_constant_override("shadow_outline_size", 4)
	_set_rect(_status_label, Rect2(360, 692, 760, 22))
	add_child(_status_label)

	var hint: Label = _label(
		"Enter · continue     N · new game     L · load game     Esc · quit",
		10, Color("#d6cfd9"), HORIZONTAL_ALIGNMENT_CENTER
	)
	hint.name = "MenuKeyHints"
	hint.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	hint.add_theme_constant_override("shadow_outline_size", 4)
	_set_rect(hint, Rect2(360, 780, 760, 18))
	add_child(hint)

	var footer: Label = _label(
		"HIS HUNGRY MAJESTY  ·  pre-production build", 9, Color("#c9c2cf"), HORIZONTAL_ALIGNMENT_CENTER
	)
	footer.name = "MenuFooter"
	footer.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	footer.add_theme_constant_override("shadow_offset_y", 1)
	footer.add_theme_constant_override("shadow_outline_size", 4)
	_set_rect(footer, Rect2(360, 842, 760, 16))
	add_child(footer)


# --------------------------------------------------------------------------
# Load dialog + confirmation
# --------------------------------------------------------------------------

func _create_load_dialog() -> void:
	_load_dialog = Control.new()
	_load_dialog.name = "LoadGameDialog"
	_load_dialog.visible = false
	_load_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_load_dialog)

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.04, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_dialog.add_child(shade)

	var card: PanelContainer = PanelContainer.new()
	card.name = "LoadCard"
	card.add_theme_stylebox_override("panel", _flat(PANEL, BORDER, 2, 5))
	_set_rect(card, Rect2(444, 210, 680, 430))
	_load_dialog.add_child(card)

	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.add_theme_constant_override("margin_left", 14)
	body.add_theme_constant_override("margin_right", 14)
	body.add_theme_constant_override("margin_top", 12)
	body.add_theme_constant_override("margin_bottom", 12)
	card.add_child(body)

	var title: Label = _label("Load game", 24, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", LORA_HEADING_FONT)
	body.add_child(title)
	var subtitle: Label = _label("Choose a kingdom to restore.", 11, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	body.add_child(subtitle)
	var rule: ColorRect = ColorRect.new()
	rule.color = Color("#5a5340")
	rule.custom_minimum_size = Vector2(0, 1)
	body.add_child(rule)

	var scroller: ScrollContainer = ScrollContainer.new()
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroller)
	_load_rows = VBoxContainer.new()
	_load_rows.name = "LoadRows"
	_load_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_load_rows.add_theme_constant_override("separation", 6)
	scroller.add_child(_load_rows)

	var back: Button = Button.new()
	back.name = "CloseLoadButton"
	back.text = "BACK"
	back.focus_mode = Control.FOCUS_NONE
	back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back.add_theme_font_size_override("font_size", _font(11))
	back.add_theme_color_override("font_color", TEXT)
	back.add_theme_stylebox_override("normal", _flat(Color("#242229"), BORDER, 1, 4))
	back.add_theme_stylebox_override("hover", _flat(Color("#332c3a"), GOLD, 1, 4))
	back.custom_minimum_size = Vector2(0, 34)
	back.pressed.connect(_close_load_dialog)
	body.add_child(back)


func _create_confirm_dialog() -> void:
	_confirm_dialog = Control.new()
	_confirm_dialog.name = "ConfirmDialog"
	_confirm_dialog.visible = false
	_confirm_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_confirm_dialog)

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.04, 0.76)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_dialog.add_child(shade)

	var card: PanelContainer = PanelContainer.new()
	card.name = "ConfirmCard"
	card.add_theme_stylebox_override("panel", _flat(PANEL, GOLD, 1, 5))
	_set_rect(card, Rect2(504, 320, 560, 210))
	_confirm_dialog.add_child(card)

	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.add_theme_constant_override("margin_left", 16)
	body.add_theme_constant_override("margin_right", 16)
	body.add_theme_constant_override("margin_top", 14)
	body.add_theme_constant_override("margin_bottom", 14)
	card.add_child(body)

	var title: Label = _label("Are you sure?", 20, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", LORA_HEADING_FONT)
	body.add_child(title)
	_confirm_body = _label("", 12, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_confirm_body)

	_confirm_row = HBoxContainer.new()
	_confirm_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_confirm_row.add_theme_constant_override("separation", 14)
	body.add_child(_confirm_row)
	_confirm_yes = _dialog_button("YES", RED, _on_confirm_yes)
	_confirm_no = _dialog_button("CANCEL", Color("#242229"), _on_confirm_no)


func _dialog_button(caption: String, fill: Color, handler: Callable) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(150, 38)
	button.add_theme_font_size_override("font_size", _font(12))
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_stylebox_override("normal", _flat(fill, BORDER, 1, 4))
	button.add_theme_stylebox_override("hover", _flat(fill.lightened(0.12), GOLD_BRIGHT, 2, 4))
	button.add_theme_stylebox_override("pressed", _flat(fill.darkened(0.2), GOLD_BRIGHT, 2, 4))
	button.pressed.connect(handler)
	_confirm_row.add_child(button)
	return button


# --------------------------------------------------------------------------
# State from disk
# --------------------------------------------------------------------------

func _refresh_from_disk() -> void:
	if _save_slots == null:
		return
	var summaries: Array = _save_slots.call("get_slot_summaries") as Array
	var most_recent: Dictionary = _save_slots.call("get_most_recent_slot") as Dictionary
	var manual_used: int = 0
	for summary_variant: Variant in summaries:
		var summary: Dictionary = summary_variant as Dictionary
		var slot_id: String = str(summary.get("slot_id", ""))
		if not bool(summary.get("empty", true)) and not bool(summary.get("is_autosave", false)):
			manual_used += 1

	# Continue follows the freshest save on disk; without one it falls back to
	# the run that was just played.
	var continue_slot: String = str(most_recent.get("slot", ""))
	if continue_slot.is_empty() and _session_state != null and not bool(_session_state.call("is_fresh")):
		continue_slot = str(_session_state.get("slot_id"))

	if _continue_button != null:
		var has_continue: bool = not continue_slot.is_empty()
		_continue_button.disabled = not has_continue
		if has_continue:
			var recent_kingdom: int = int(most_recent.get("kingdom", 0))
			if recent_kingdom <= 0 and _session_state != null:
				recent_kingdom = int(_session_state.get("kingdom"))
			_continue_button.text = "CONTINUE  ·  KINGDOM %d" % recent_kingdom
			_continue_button.tooltip_text = (
				"Resume Kingdom %d at wave %d" % [
					recent_kingdom, int(most_recent.get("wave", 0)),
				]
			)
		else:
			_continue_button.text = "CONTINUE GAME"
			_continue_button.tooltip_text = "No saved kingdom yet — start a new game."

	if _load_button != null:
		var has_any: bool = not most_recent.is_empty() or (
			_session_state != null and not bool(_session_state.call("is_fresh"))
		)
		_load_button.disabled = not has_any
		_load_button.tooltip_text = (
			"Browse every saved kingdom" if has_any else "No saves on disk yet."
		)

	if _capacity_label != null:
		_capacity_label.text = "%d / %d manual slots in use" % [
			manual_used, int(_save_slots.get("MANUAL_SLOT_COUNT")),
		]

	for summary_variant: Variant in summaries:
		_update_slot_button(summary_variant as Dictionary)

	_refresh_current_run_card()
	# Keep the selection pointing at something real.
	if _selected_slot_id.is_empty() or not _slot_buttons.has(_selected_slot_id):
		_select_slot(continue_slot if not continue_slot.is_empty() else "autosave", false)
	else:
		_select_slot(_selected_slot_id, false)


func _update_slot_button(summary: Dictionary) -> void:
	var slot_id: String = str(summary.get("slot_id", ""))
	var button: Button = _slot_buttons.get(slot_id) as Button
	if button == null:
		return
	var is_auto: bool = bool(summary.get("is_autosave", false))
	var is_empty: bool = bool(summary.get("empty", true))
	button.modulate = Color(1, 1, 1, 0.5) if is_empty else Color(1, 1, 1, 1)
	button.tooltip_text = (
		"Auto save · no kingdom yet"
		if is_empty and is_auto else (
			"Auto save · Kingdom %d · wave %d" % [
				int(summary.get("kingdom", 1)), int(summary.get("wave", 0)),
			]
			if is_auto else (
				"Save slot %s · empty" % slot_id.trim_prefix("slot_")
				if is_empty else "Save slot %s · Kingdom %d · wave %d" % [
					slot_id.trim_prefix("slot_"),
					int(summary.get("kingdom", 1)),
					int(summary.get("wave", 0)),
				]
			)
		)
	)


func _refresh_current_run_card() -> void:
	if _details_body == null or _session_state == null:
		return
	if bool(_session_state.call("is_fresh")):
		_details_body.text = "No kingdom played yet.\nStart a new game to plant the Heart."
		_details_footer.text = ""
		return
	var state: String = str(_session_state.get("state"))
	_details_body.text = "Kingdom %d  ·  wave %d / %d\n%d hearts  ·  %s" % [
		int(_session_state.get("kingdom")),
		int(_session_state.get("wave")),
		int(_session_state.get("wave_total")),
		int(_session_state.get("hearts")),
		str(_save_slots.call("format_play_time", float(_session_state.get("play_seconds")))),
	]
	_details_footer.text = str(_save_slots.call("describe_state", state))


func _select_slot(slot_id: String, refresh_buttons: bool = true) -> void:
	_selected_slot_id = slot_id
	if _slot_buttons.is_empty():
		return
	if refresh_buttons:
		_refresh_from_disk()
		return
	var summary: Dictionary = {}
	for summary_variant: Variant in _save_slots.call("get_slot_summaries") as Array:
		var candidate: Dictionary = summary_variant as Dictionary
		if str(candidate.get("slot_id", "")) == slot_id:
			summary = candidate
			break
	for other_id: Variant in _slot_buttons.keys():
		var button: Button = _slot_buttons[other_id] as Button
		var is_selected: bool = str(other_id) == slot_id
		button.add_theme_stylebox_override(
			"normal",
			_flat(SLOT_FILL, GOLD_BRIGHT if is_selected else BORDER, 2 if is_selected else 1, 3)
		)
		button.modulate = Color(1, 1, 1, 1.0 if is_selected else (0.5 if _is_slot_empty(str(other_id)) else 1.0))

	if summary.is_empty() or bool(summary.get("empty", true)):
		_select_panel_title.text = "AUTO SAVE" if slot_id == "autosave" else "SAVE SLOT %s" % slot_id.trim_prefix("slot_")
		_select_panel_summary.text = "empty"
		_set_select_hearts(-1)
		_select_panel_state.text = "start a new game to fill it"
		_select_panel_state.add_theme_color_override("font_color", DIM)
		_set_select_resources({})
		return
	_select_panel_title.text = "Kingdom %d" % int(summary.get("kingdom", 1))
	_select_panel_summary.text = "Wave %d / %d" % [
		int(summary.get("wave", 0)),
		int(summary.get("wave_total", 15)),
	]
	_set_select_hearts(int(summary.get("hearts", 0)))
	_select_panel_state.text = "%s  ·  %s" % [
		str(_save_slots.call("describe_state", str(summary.get("state", "")))),
		str(_save_slots.call("format_relative_time", int(summary.get("saved_at_unix", 0)))),
	]
	_select_panel_state.add_theme_color_override("font_color", GOLD)
	_set_select_resources(summary.get("resources", {}) as Dictionary)


## Hearts are drawn as pixel sprites next to the wave readout. A negative
## count hides the row (empty slot).
func _set_select_hearts(hearts: int) -> void:
	if _select_panel_hearts == null:
		return
	for child: Node in _select_panel_hearts.get_children():
		child.queue_free()
	if hearts < 0:
		_select_panel_hearts.visible = false
		return
	_select_panel_hearts.visible = true
	for heart_index: int in range(3):
		var heart: TextureRect = TextureRect.new()
		var is_alive: bool = heart_index < hearts
		heart.name = "SaveHeart%d" % heart_index
		heart.texture = _outlined_atlas_texture(
			HEART_FULL_TILE_ID if is_alive else HEART_EMPTY_TILE_ID
		)
		heart.custom_minimum_size = Vector2(14, 14)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_select_panel_hearts.add_child(heart)


func _outlined_atlas_texture(tile_id: int) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = load(OUTLINED_ATLAS_PATH) as Texture2D
	var column: int = tile_id % ATLAS_COLUMNS
	var row: int = int(tile_id / ATLAS_COLUMNS)
	texture.region = Rect2(
		float(column * OUTLINED_ATLAS_STEP), float(row * OUTLINED_ATLAS_STEP), 18.0, 18.0
	)
	return texture


func _is_slot_empty(slot_id: String) -> bool:
	return not bool(_save_slots.call("has_slot", slot_id))


func _set_select_resources(resources: Dictionary) -> void:
	for child: Node in _select_panel_resources.get_children():
		child.queue_free()
	if resources.is_empty():
		var placeholder: Label = _label("—", 11, DIM, HORIZONTAL_ALIGNMENT_CENTER)
		_select_panel_resources.add_child(placeholder)
		return
	for resource_type: String in RESOURCE_ORDER:
		var chip: HBoxContainer = HBoxContainer.new()
		chip.add_theme_constant_override("separation", 3)
		var icon: TextureRect = TextureRect.new()
		icon.texture = _atlas_texture(int(RESOURCE_ICONS.get(resource_type, ICON_COIN)))
		icon.custom_minimum_size = Vector2(12, 12)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.modulate = _resource_tint(resource_type)
		chip.add_child(icon)
		var value: Label = _label(_short_number(int(resources.get(resource_type, 0))), 10, TEXT)
		chip.add_child(value)
		_select_panel_resources.add_child(chip)


func _resource_tint(resource_type: String) -> Color:
	match resource_type:
		"wood":
			return GREEN
		"stone":
			return MUTED
		"food":
			return Color("#e69c4c")
		"iron":
			return Color("#b8c1ca")
		"gold":
			return GOLD
		"water":
			return Color("#65b8db")
	return MUTED


func _short_number(value: int) -> String:
	if value >= 10000:
		return "%.1fk" % (float(value) / 1000.0)
	return str(value)


# --------------------------------------------------------------------------
# Actions
# --------------------------------------------------------------------------

func _on_continue_pressed() -> void:
	if _save_slots == null:
		return
	var most_recent: Dictionary = _save_slots.call("get_most_recent_slot") as Dictionary
	var slot_id: String = str(most_recent.get("slot", ""))
	if slot_id.is_empty() and _session_state != null and not bool(_session_state.call("is_fresh")):
		slot_id = str(_session_state.get("slot_id"))
	if slot_id.is_empty():
		_set_status("No saved kingdom to continue yet.", DIM)
		return
	continue_requested.emit(slot_id)


func _on_new_game_pressed() -> void:
	if _save_slots == null:
		return
	var most_recent: Dictionary = _save_slots.call("get_most_recent_slot") as Dictionary
	if most_recent.is_empty():
		# Nothing to overwrite yet; start straight away.
		_on_new_game_confirmed("")
		return
	var target_slot: String = str(_save_slots.call("get_next_free_manual_slot"))
	var replaces_existing: bool = target_slot.is_empty()
	if replaces_existing:
		target_slot = "slot_1"
	var slot_label: String = "save slot %s" % target_slot.trim_prefix("slot_")
	var body_text: String = (
		"All three save slots are full. Starting a new game replaces the kingdom in %s. "
		% slot_label
		if replaces_existing else
		"Starting a new game begins a fresh Kingdom 1 in %s. " % slot_label
	)
	body_text += "The auto save is kept until the next wave ends."
	_ask_confirmation(body_text, _on_new_game_confirmed.bind(target_slot))


func _on_new_game_confirmed(slot_id: String) -> void:
	new_game_requested.emit(slot_id)


func _on_load_pressed() -> void:
	if _load_dialog == null:
		return
	_populate_load_rows()
	_load_dialog.visible = true
	_load_dialog.move_to_front()


func _close_load_dialog() -> void:
	if _load_dialog != null:
		_load_dialog.visible = false


func _on_quit_pressed() -> void:
	quit_requested.emit()


func _on_slot_pressed(slot_id: String) -> void:
	_select_slot(slot_id)


func _on_rail_pressed(entry_name: String, tooltip: String) -> void:
	_set_status("%s — %s" % [entry_name, tooltip], MUTED)


func _populate_load_rows() -> void:
	for child: Node in _load_rows.get_children():
		child.queue_free()
	var summaries: Array = _save_slots.call("get_slot_summaries") as Array
	var any_save: bool = false
	for summary_variant: Variant in summaries:
		var summary: Dictionary = summary_variant as Dictionary
		if bool(summary.get("empty", true)):
			continue
		any_save = true
		_load_rows.add_child(_build_load_row(summary))
	if not any_save:
		var empty: Label = _label(
			"No saved kingdoms on disk yet.\nPlay a wave — the auto save appears here.",
			12, MUTED, HORIZONTAL_ALIGNMENT_CENTER
		)
		empty.custom_minimum_size.y = 120.0
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_load_rows.add_child(empty)


func _build_load_row(summary: Dictionary) -> PanelContainer:
	var slot_id: String = str(summary.get("slot_id", ""))
	var is_auto: bool = bool(summary.get("is_autosave", false))
	var row: PanelContainer = PanelContainer.new()
	row.name = "LoadRow_%s" % slot_id
	row.add_theme_stylebox_override("panel", _flat(SLOT_FILL, BORDER, 1, 3))
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.add_theme_constant_override("margin_left", 10)
	body.add_theme_constant_override("margin_right", 10)
	body.add_theme_constant_override("margin_top", 8)
	body.add_theme_constant_override("margin_bottom", 8)
	row.add_child(body)

	var icon_frame: PanelContainer = PanelContainer.new()
	icon_frame.add_theme_stylebox_override("panel", _flat(PANEL_DEEP, BORDER, 1, 3))
	icon_frame.custom_minimum_size = Vector2(42, 42)
	var icon: TextureRect = TextureRect.new()
	icon.texture = _atlas_texture(ICON_CHEST_OPEN if is_auto else ICON_CHEST_CLOSED)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.modulate = GOLD if is_auto else TEXT
	icon_frame.add_child(icon)
	body.add_child(icon_frame)

	var text_column: VBoxContainer = VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.add_theme_constant_override("separation", 2)
	body.add_child(text_column)

	var headline: String = "AUTO SAVE" if is_auto else "SAVE SLOT %s" % slot_id.trim_prefix("slot_")
	var title: Label = _label(headline, 13, GOLD if is_auto else TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
	title.add_theme_font_override("font", LORA_HEADING_FONT)
	text_column.add_child(title)
	var detail: Label = _label(
		"Kingdom %d  ·  wave %d / %d  ·  %d hearts" % [
			int(summary.get("kingdom", 1)),
			int(summary.get("wave", 0)),
			int(summary.get("wave_total", 15)),
			int(summary.get("hearts", 0)),
		],
		11, MUTED
	)
	text_column.add_child(detail)
	var stamp: Label = _label(
		"%s  ·  %s  ·  %s" % [
			str(_save_slots.call("describe_state", str(summary.get("state", "")))),
			str(_save_slots.call("format_timestamp", int(summary.get("saved_at_unix", 0)))),
			str(_save_slots.call("format_play_time", float(summary.get("play_seconds", 0.0)))),
		],
		10, DIM
	)
	text_column.add_child(stamp)

	var load_button: Button = _small_button("LOAD", RED, _on_load_row_pressed.bind(slot_id))
	load_button.name = "LoadButton"
	body.add_child(load_button)
	var delete_button: Button = _small_button("DELETE", Color("#242229"), _on_delete_row_pressed.bind(slot_id))
	delete_button.name = "DeleteButton"
	body.add_child(delete_button)
	return row


func _small_button(caption: String, fill: Color, handler: Callable) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(84, 34)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", _font(10))
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_stylebox_override("normal", _flat(fill, BORDER, 1, 4))
	button.add_theme_stylebox_override("hover", _flat(fill.lightened(0.14), GOLD, 1, 4))
	button.add_theme_stylebox_override("pressed", _flat(fill.darkened(0.2), GOLD, 1, 4))
	button.pressed.connect(handler)
	return button


func _on_load_row_pressed(slot_id: String) -> void:
	_close_load_dialog()
	load_requested.emit(slot_id)


func _on_delete_row_pressed(slot_id: String) -> void:
	_ask_confirmation(
		"Delete the kingdom saved in %s? This cannot be undone." % slot_id.replace("_", " "),
		_on_delete_confirmed.bind(slot_id)
	)


func _on_delete_confirmed(slot_id: String) -> void:
	_save_slots.call("delete_slot", slot_id)
	_populate_load_rows()
	_refresh_from_disk()


func _ask_confirmation(body_text: String, confirmed: Callable) -> void:
	if _confirm_dialog == null:
		confirmed.call()
		return
	_pending_action = confirmed
	_confirm_body.text = body_text
	_confirm_dialog.visible = true
	_confirm_dialog.move_to_front()


func _on_confirm_yes() -> void:
	_confirm_dialog.visible = false
	var action: Callable = _pending_action
	_pending_action = Callable()
	if action.is_valid():
		action.call()


func _on_confirm_no() -> void:
	_confirm_dialog.visible = false
	_pending_action = Callable()


func _set_status(message: String, color: Color) -> void:
	if _status_label == null:
		return
	_status_label.text = message
	_status_label.add_theme_color_override("font_color", color)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if _confirm_dialog != null and _confirm_dialog.visible:
		if key_event.keycode == KEY_ESCAPE:
			_on_confirm_no()
			get_viewport().set_input_as_handled()
		return
	if _load_dialog != null and _load_dialog.visible:
		if key_event.keycode == KEY_ESCAPE:
			_close_load_dialog()
			get_viewport().set_input_as_handled()
		return
	match key_event.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not _continue_button.disabled:
				_on_continue_pressed()
			get_viewport().set_input_as_handled()
		KEY_N:
			_on_new_game_pressed()
			get_viewport().set_input_as_handled()
		KEY_L:
			_on_load_pressed()
			get_viewport().set_input_as_handled()
		KEY_ESCAPE, KEY_Q:
			_on_quit_pressed()
			get_viewport().set_input_as_handled()


# --------------------------------------------------------------------------
# Widget helpers (same vocabulary as the in-game HUD)
# --------------------------------------------------------------------------

func _panel(rect: Rect2, fill: Color, edge: Color, border: int, radius: int) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _flat(fill, edge, border, radius))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_rect(panel, rect)
	add_child(panel)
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


func _label(
	caption: String,
	reference_size: int,
	color: Color,
	alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	bold: bool = false
) -> Label:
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


func _atlas_texture(tile_id: int) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = _atlas
	var column: int = tile_id % ATLAS_COLUMNS
	var row: int = int(tile_id / ATLAS_COLUMNS)
	texture.region = Rect2(
		float(column * ATLAS_STEP), float(row * ATLAS_STEP), ATLAS_CELL, ATLAS_CELL
	)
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
