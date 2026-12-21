extends Control

# NOTE: the logo textures are loaded at runtime in _ready(), not preload()ed.
# preload() turns a missing import-cache entry (res://.godot/imported/*.ctex,
# which is git-ignored and absent on a fresh clone until the project is
# imported) into a fatal GDScript parse error that kills this scene before
# _ready() ever runs. A runtime load() failure is recoverable: we warn and
# simply skip the logo, so the game still hands off to the main menu.
const STUDIO_LOGO_PATH: String = "res://assets/branding/studio-logo.png"
const GODOT_LOGO_PATH: String = "res://assets/branding/godot-engine-logo.png"
const MAIN_SCENE_PATH: String = "res://src/ui/main_menu.tscn"
const STUDIO_HOLD_SECONDS: float = 0.65
const GODOT_HOLD_SECONDS: float = 0.75
const FADE_SECONDS: float = 0.5
const STUDIO_LOGO_SIZE: Vector2 = Vector2(430.0, 430.0)
const GODOT_LOGO_SIZE: Vector2 = Vector2(420.0, 170.0)

var _logo: TextureRect


func _load_logo_texture(path: String) -> Texture2D:
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		push_warning(
			"Boot logo unavailable, skipping it: " + path
			+ " (the project import cache is missing — open the project in the Godot editor once, or launch via run.bat / run.sh)"
		)
	return texture


func _ready() -> void:
	var background: ColorRect = ColorRect.new()
	background.color = Color("#101010")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var logo_center: CenterContainer = CenterContainer.new()
	logo_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(logo_center)

	_logo = TextureRect.new()
	_logo.name = "StartupLogo"
	_logo.texture = _load_logo_texture(STUDIO_LOGO_PATH)
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = STUDIO_LOGO_SIZE
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_center.add_child(_logo)

	await get_tree().create_timer(STUDIO_HOLD_SECONDS).timeout
	await _fade_logo_to(0.0)

	_logo.texture = _load_logo_texture(GODOT_LOGO_PATH)
	_logo.custom_minimum_size = GODOT_LOGO_SIZE
	_logo.modulate = Color(1.0, 1.0, 1.0, 0.0)
	await get_tree().process_frame
	await _fade_logo_to(1.0)
	await get_tree().create_timer(GODOT_HOLD_SECONDS).timeout
	await _fade_logo_to(0.0)
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func _fade_logo_to(alpha: float) -> void:
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_logo, "modulate", Color(1.0, 1.0, 1.0, alpha), FADE_SECONDS)
	await tween.finished
