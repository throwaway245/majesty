extends Control

## Screen-space hover reticle for the Keeper's click tools.
##
## The overworld reports what the cursor is over (an enemy or a terrain
## resource) in *viewport* coordinates — the same space the build cursor
## overlay uses — so the reticle lines up with the world camera at any zoom.

const COLOR_STRIKE: Color = Color("#e8726c")
const COLOR_GATHER: Color = Color("#c2a66d")
const COLOR_EXHAUSTED: Color = Color("#7d7680")
const RING_STEP: float = 4.0
const CAPTION_GAP: float = 12.0
const Z_ORDER: int = 120

var _fill: ColorRect
var _edges: Array[ColorRect] = []
var _label: Label
var _visible_state: bool = false
var _color: Color = COLOR_GATHER


func _ready() -> void:
	name = "ClickReticle"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = Z_ORDER
	_fill = ColorRect.new()
	_fill.name = "ReticleGlow"
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.visible = false
	add_child(_fill)
	for side: String in ["Top", "Bottom", "Left", "Right"]:
		var edge: ColorRect = ColorRect.new()
		edge.name = "Reticle" + side
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		edge.visible = false
		add_child(edge)
		_edges.append(edge)
	_label = Label.new()
	_label.name = "ReticleCaption"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	_label.visible = false
	add_child(_label)
	set_process(false)


## `center` is the target in viewport coordinates; `radius` its pick radius in
## viewport pixels. An empty caption hides the label.
func present(center: Vector2, radius: float, color: Color, caption: String) -> void:
	var rect: Rect2 = Rect2(center - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))
	var thickness: float = 2.0
	var rects: Array[Rect2] = [
		Rect2(rect.position, Vector2(rect.size.x, thickness)),
		Rect2(Vector2(rect.position.x, rect.end.y - thickness), Vector2(rect.size.x, thickness)),
		Rect2(rect.position, Vector2(thickness, rect.size.y)),
		Rect2(Vector2(rect.end.x - thickness, rect.position.y), Vector2(thickness, rect.size.y)),
	]
	for i: int in range(_edges.size()):
		_edges[i].position = rects[i].position
		_edges[i].size = rects[i].size
		_edges[i].color = color
		_edges[i].visible = true
	_fill.position = rect.position
	_fill.size = rect.size
	_fill.color = Color(color.r, color.g, color.b, 0.16)
	_fill.visible = true
	_color = color
	if caption.is_empty():
		_label.visible = false
	else:
		_label.text = caption
		_label.add_theme_color_override("font_color", color.lightened(0.35))
		_label.visible = true
		_label.reset_size()
		# Sit the caption just under the ring so it never covers the sprite.
		_label.position = Vector2(
			center.x - _label.size.x * 0.5, rect.end.y + CAPTION_GAP
		)
	if not _visible_state:
		_visible_state = true
		set_process(true)


func clear() -> void:
	if not _visible_state:
		return
	_visible_state = false
	for edge: ColorRect in _edges:
		edge.visible = false
	_fill.visible = false
	_label.visible = false
	set_process(false)


func _process(_delta: float) -> void:
	if not _visible_state:
		return
	# Gentle pulse so the reticle reads as "live" without becoming noisy.
	var pulse: float = 0.78 + 0.22 * sin(float(Time.get_ticks_msec()) * 0.006)
	for edge: ColorRect in _edges:
		edge.color = Color(_color.r, _color.g, _color.b, pulse)
	_fill.color = Color(_color.r, _color.g, _color.b, 0.14 * pulse)
	_label.modulate = Color(1, 1, 1, 0.7 + 0.3 * pulse)
