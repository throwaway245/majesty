extends Control

signal depart_requested(payout: Dictionary, terms: Dictionary)
signal skip_requested

const PANEL: Color = Color("#18171d")
const PANEL_INNER: Color = Color("#211f27")
const BORDER: Color = Color("#554d5a")
const BRASS: Color = Color("#c2a66d")
const BRASS_BRIGHT: Color = Color("#e0c58c")
const TEXT: Color = Color("#eee8dd")
const MUTED: Color = Color("#bab2b5")
const RED: Color = Color("#a85055")
const RESOURCE_TYPES: Array[String] = ["wood", "stone", "food", "iron", "water"]
const RESOURCE_ICONS: Dictionary = {"wood": 49, "stone": 103, "food": 915, "iron": 103, "water": 896}
const SELL_RATES: Dictionary = {"wood": 5, "stone": 7, "food": 2, "iron": 10, "water": 4}
const BUY_RATES: Dictionary = {"wood": 10, "stone": 14, "food": 4, "iron": 20, "water": 8}
const ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-transparent.png"
const LORA_HEADING_FONT: Font = preload("res://assets/fonts/Lora-SemiBold.ttf")
const ATLAS_STEP: int = 17
const ATLAS_COLUMNS: int = 49

var _economy: Node
var _atlas: Texture2D
var _round_label: Label
var _sell_button: Button
var _buy_button: Button
var _resource_buttons: Dictionary = {}
var _resource_amount_labels: Dictionary = {}
var _cargo_icon: TextureRect
var _cargo_name: Label
var _amount: SpinBox
var _balance_label: Label
var _quote_label: Label
var _delivery_label: Label
var _depart_button: Button
var _selected_resource: String = "wood"
var _selling: bool = true
var _wave_number: int = 1
var _total_waves: int = 15
var _is_retry: bool = false


func configure(economy: Node) -> void:
	_economy = economy


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_atlas = load(ATLAS_PATH) as Texture2D
	_build_interface()
	if _economy != null:
		_economy.connect("resources_changed", Callable(self, "_on_resources_changed"))


func _build_interface() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.025, 0.025, 0.035, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var panel: PanelContainer = PanelContainer.new()
	panel.name = "KingdomTradeManifest"
	panel.anchor_left = 0.5
	panel.anchor_top = 0.0
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.0
	panel.offset_left = -260
	panel.offset_top = 65
	panel.offset_right = 260
	panel.offset_bottom = 420
	panel.add_theme_stylebox_override("panel", _panel_style(PANEL, BRASS, 2, 8))
	add_child(panel)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	content.add_theme_constant_override("margin_left", 12)
	content.add_theme_constant_override("margin_right", 12)
	content.add_theme_constant_override("margin_top", 48)
	content.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(content)

	var headers: HBoxContainer = HBoxContainer.new()
	headers.add_theme_constant_override("separation", 8)
	var warehouse_header: Label = _label("KINGDOM WAREHOUSE", 10, BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	warehouse_header.add_theme_font_override("font", LORA_HEADING_FONT)
	warehouse_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	headers.add_child(warehouse_header)
	var cargo_header: Label = _label("CARAVAN CARGO", 10, BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	cargo_header.add_theme_font_override("font", LORA_HEADING_FONT)
	cargo_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	headers.add_child(cargo_header)
	content.add_child(headers)

	var divider: HSeparator = HSeparator.new()
	content.add_child(divider)

	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 8)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(columns)
	columns.add_child(_build_warehouse_column())
	var split: VSeparator = VSeparator.new()
	columns.add_child(split)
	columns.add_child(_build_cargo_column())

	_balance_label = _label("TREASURY  ·  0 GOLD", 9, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(_balance_label)

	var action_row: HBoxContainer = HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	var cancel: Button = _button("CANCEL", PANEL_INNER)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.custom_minimum_size.y = 32
	cancel.pressed.connect(func() -> void: visible = false)
	action_row.add_child(cancel)
	_depart_button = _button("SEND CARAVAN  ·  START WAVE", RED)
	_depart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_depart_button.custom_minimum_size.y = 32
	_depart_button.pressed.connect(_commit_trade)
	action_row.add_child(_depart_button)
	content.add_child(action_row)

	var skip: Button = Button.new()
	skip.text = "SKIP TRADE · START WAVE WITHOUT A CARAVAN"
	skip.flat = true
	skip.focus_mode = Control.FOCUS_NONE
	skip.add_theme_font_size_override("font_size", 8)
	skip.add_theme_color_override("font_color", MUTED)
	skip.add_theme_color_override("font_hover_color", BRASS_BRIGHT)
	skip.pressed.connect(_skip_trade)
	content.add_child(skip)

	var medallion: PanelContainer = PanelContainer.new()
	medallion.name = "CaravanMedallion"
	medallion.anchor_left = 0.5
	medallion.anchor_top = 0.0
	medallion.anchor_right = 0.5
	medallion.anchor_bottom = 0.0
	medallion.offset_left = -39
	medallion.offset_top = 18
	medallion.offset_right = 39
	medallion.offset_bottom = 96
	medallion.add_theme_stylebox_override("panel", _panel_style(Color("#d5b578"), Color("#5b4830"), 3, 39))
	add_child(medallion)
	var medallion_icon: Label = _label("♞", 35, Color("#322a27"), HORIZONTAL_ALIGNMENT_CENTER)
	medallion_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	medallion.add_child(medallion_icon)


func _build_warehouse_column() -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	var column_hint: HBoxContainer = HBoxContainer.new()
	column_hint.add_theme_constant_override("separation", 4)
	column_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var resource_heading: Label = _label("RESOURCE", 7, MUTED)
	resource_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column_hint.add_child(resource_heading)
	column_hint.add_child(_label("STOCK", 7, MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	var rate_heading: Label = _label("SELL / BUY", 7, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	rate_heading.custom_minimum_size.x = 44
	column_hint.add_child(rate_heading)
	column.add_child(column_hint)
	for resource_type: String in RESOURCE_TYPES:
		var row: Button = Button.new()
		row.custom_minimum_size.y = 29
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.add_theme_stylebox_override("normal", _panel_style(PANEL_INNER, BORDER, 1, 3))
		row.add_theme_stylebox_override("hover", _panel_style(Color("#302b34"), BRASS, 1, 3))
		row.add_theme_stylebox_override("pressed", _panel_style(Color("#39323a"), BRASS_BRIGHT, 1, 3))
		var row_content: HBoxContainer = HBoxContainer.new()
		row_content.add_theme_constant_override("separation", 4)
		row_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon: TextureRect = _icon(int(RESOURCE_ICONS[resource_type]), Vector2(16, 16))
		row_content.add_child(icon)
		var name_label: Label = _label(resource_type.capitalize(), 9, TEXT)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_content.add_child(name_label)
		var amount_label: Label = _label("0", 9, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		amount_label.custom_minimum_size.x = 32
		row_content.add_child(amount_label)
		var rate_label: Label = _label("", 9, BRASS, HORIZONTAL_ALIGNMENT_RIGHT)
		rate_label.custom_minimum_size.x = 34
		row_content.add_child(rate_label)
		row.add_child(row_content)
		row.pressed.connect(_select_resource.bind(resource_type))
		column.add_child(row)
		_resource_buttons[resource_type] = row
		_resource_amount_labels[resource_type] = {"amount": amount_label, "rate": rate_label}
	return column


func _build_cargo_column() -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 5)
	_round_label = _label("TRADE BEFORE WAVE 1 / 15", 8, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(_round_label)
	var direction_row: HBoxContainer = HBoxContainer.new()
	direction_row.add_theme_constant_override("separation", 4)
	_sell_button = _button("SELL FOR GOLD", PANEL_INNER)
	_sell_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_button.custom_minimum_size.y = 28
	_sell_button.pressed.connect(_set_selling.bind(true))
	direction_row.add_child(_sell_button)
	_buy_button = _button("BUY WITH GOLD", PANEL_INNER)
	_buy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_button.custom_minimum_size.y = 28
	_buy_button.pressed.connect(_set_selling.bind(false))
	direction_row.add_child(_buy_button)
	column.add_child(direction_row)

	var cargo_card: PanelContainer = PanelContainer.new()
	cargo_card.add_theme_stylebox_override("panel", _panel_style(Color("#201e24"), BORDER, 1, 4))
	var cargo_row: HBoxContainer = HBoxContainer.new()
	cargo_row.add_theme_constant_override("separation", 7)
	cargo_row.add_theme_constant_override("margin_left", 7)
	cargo_row.add_theme_constant_override("margin_right", 7)
	cargo_row.add_theme_constant_override("margin_top", 5)
	cargo_row.add_theme_constant_override("margin_bottom", 5)
	cargo_card.add_child(cargo_row)
	_cargo_icon = _icon(int(RESOURCE_ICONS[_selected_resource]), Vector2(25, 25))
	cargo_row.add_child(_cargo_icon)
	_cargo_name = _label("Wood", 11, TEXT)
	_cargo_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cargo_row.add_child(_cargo_name)
	cargo_row.add_child(_label("×", 11, MUTED))
	_amount = SpinBox.new()
	_amount.min_value = 1
	_amount.max_value = 1
	_amount.value = 1
	_amount.step = 1
	_amount.custom_minimum_size.x = 72
	_amount.value_changed.connect(_refresh_quote)
	cargo_row.add_child(_amount)
	column.add_child(cargo_card)

	var rate_hint: Label = _label("Rates shown per unit in the warehouse list", 8, MUTED)
	rate_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(rate_hint)
	_quote_label = _label("", 10, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_quote_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_quote_label)
	_delivery_label = _label("Cargo arrives when this wave ends.", 8, BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	_delivery_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_delivery_label)
	return column


func open_for_wave(wave_number: int, total_waves: int, is_retry: bool) -> void:
	_wave_number = wave_number
	_total_waves = total_waves
	_is_retry = is_retry
	_round_label.text = (
		"RETRY WAVE %d / %d · NEW CONTRACT" % [_wave_number, _total_waves]
		if _is_retry
		else "TRADE BEFORE WAVE %d / %d" % [_wave_number, _total_waves]
	)
	visible = true
	_refresh_quote()


func _select_resource(resource_type: String) -> void:
	_selected_resource = resource_type
	_cargo_name.text = resource_type.capitalize()
	_cargo_icon.texture = _atlas_texture(int(RESOURCE_ICONS[resource_type]))
	_refresh_quote()


func _set_selling(selling: bool) -> void:
	_selling = selling
	_refresh_quote()


func _refresh_quote(_unused: Variant = null) -> void:
	if _amount == null or _economy == null:
		return
	var available_resource: int = _balance_for(_selected_resource)
	var gold_available: int = _balance_for("gold")
	var unit_rate: int = int(SELL_RATES[_selected_resource] if _selling else BUY_RATES[_selected_resource])
	var available_for_deal: int = available_resource if _selling else int(gold_available / maxi(1, unit_rate))
	_amount.max_value = float(maxi(1, available_for_deal))
	_amount.value = clampf(_amount.value, 1.0, _amount.max_value)
	var amount: int = int(_amount.value)
	var total: int = amount * unit_rate
	for resource_type: String in RESOURCE_TYPES:
		var row_labels: Dictionary = _resource_amount_labels[resource_type]
		row_labels["amount"].text = _format_amount(_balance_for(resource_type))
		var row_button: Button = _resource_buttons[resource_type] as Button
		var is_selected: bool = resource_type == _selected_resource
		row_button.add_theme_stylebox_override(
			"normal",
			_panel_style(Color("#37313a") if is_selected else PANEL_INNER, BRASS if is_selected else BORDER, 1, 3)
		)
		var sell_rate: int = int(SELL_RATES[resource_type])
		var buy_rate: int = int(BUY_RATES[resource_type])
		row_labels["rate"].text = "%d/%dg" % [sell_rate, buy_rate]
		row_labels["rate"].tooltip_text = "Sell %d gold / buy %d gold per unit" % [sell_rate, buy_rate]
	_balance_label.text = "TREASURY  ·  %s GOLD" % _format_amount(gold_available)
	_quote_label.text = (
		"Send %d %s  →  receive %s gold" % [amount, _selected_resource, _format_amount(total)]
		if _selling
		else "Pay %s gold  →  receive %d %s" % [_format_amount(total), amount, _selected_resource]
	)
	_delivery_label.text = (
		"Caravan departs at wave start · cargo returns at wave end."
		if available_for_deal > 0
		else "Not enough %s for this deal." % (_selected_resource if _selling else "gold")
	)
	_depart_button.disabled = available_for_deal < 1
	_depart_button.text = "SEND CARAVAN  ·  START WAVE" if available_for_deal > 0 else "INSUFFICIENT FUNDS"
	_sell_button.add_theme_stylebox_override(
		"normal", _panel_style(Color("#3a3030") if _selling else PANEL_INNER, BRASS if _selling else BORDER, 1, 3)
	)
	_buy_button.add_theme_stylebox_override(
		"normal", _panel_style(Color("#3a3030") if not _selling else PANEL_INNER, BRASS if not _selling else BORDER, 1, 3)
	)


func _commit_trade() -> void:
	var amount: int = int(_amount.value)
	var unit_rate: int = int(SELL_RATES[_selected_resource] if _selling else BUY_RATES[_selected_resource])
	var costs: Dictionary = {_selected_resource: amount} if _selling else {"gold": amount * unit_rate}
	if not bool(_economy.call("spend", costs)):
		_refresh_quote()
		return
	var payout: Dictionary = {"gold": amount * unit_rate} if _selling else {_selected_resource: amount}
	var terms: Dictionary = {
		"direction": "sell" if _selling else "buy",
		"resource": _selected_resource,
		"amount": amount,
		"unit_rate": unit_rate,
	}
	visible = false
	depart_requested.emit(payout, terms)


func _skip_trade() -> void:
	visible = false
	skip_requested.emit()


func _on_resources_changed(_resources: Dictionary) -> void:
	if visible:
		_refresh_quote()


func _balance_for(resource_type: String) -> int:
	if _economy == null:
		return 0
	return int(_economy.call("get_balance", resource_type))


func _format_amount(amount: int) -> String:
	if amount >= 10000:
		return "%.1fk" % (float(amount) / 1000.0)
	return str(amount)


func _icon(tile_id: int, icon_size: Vector2) -> TextureRect:
	var texture_rect: TextureRect = TextureRect.new()
	texture_rect.texture = _atlas_texture(tile_id)
	texture_rect.custom_minimum_size = icon_size
	texture_rect.size = icon_size
	texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return texture_rect


func _atlas_texture(tile_id: int) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = _atlas
	var column: int = tile_id % ATLAS_COLUMNS
	var row: int = int(tile_id / ATLAS_COLUMNS)
	texture.region = Rect2(float(column * ATLAS_STEP), float(row * ATLAS_STEP), 16, 16)
	return texture


func _label(text: String, size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, fill: Color) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size.y = 28
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 8)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_stylebox_override("normal", _panel_style(fill, BRASS, 1, 3))
	button.add_theme_stylebox_override("hover", _panel_style(Color("#57403a"), BRASS_BRIGHT, 2, 3))
	button.add_theme_stylebox_override("pressed", _panel_style(Color("#412d2f"), BRASS, 2, 3))
	button.add_theme_stylebox_override("disabled", _panel_style(Color("#343038"), BORDER, 1, 3))
	return button


func _panel_style(fill: Color, border: Color, border_size: int, corner: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_size)
	style.set_corner_radius_all(corner)
	return style
