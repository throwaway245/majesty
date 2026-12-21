extends Node2D

signal killed(gold_reward: int)
signal escaped

const OUTLINED_ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-outlined-18.png"
const ATLAS_COLUMNS: int = 49
const ATLAS_STEP: int = 18
const ENEMY_TILE_ID: int = 124
const RAIDER_SPRITE_SCALE: float = 0.78
const BOSS_SPRITE_SCALE: float = 1.25

var route: Array[Vector2] = []
var move_speed: float = 48.0
var health: int = 3
var max_health: int = 3
var gold_reward: int = 25
var is_alive: bool = true
var _target_waypoint: int = 1
var _sprite: Sprite2D
var is_boss: bool = false


func configure(
	path_points: Array[Vector2], enemy_health: int, speed: float, reward: int, boss: bool = false
) -> void:
	route = path_points.duplicate()
	health = enemy_health
	max_health = enemy_health
	move_speed = speed
	gold_reward = reward
	is_boss = boss
	_target_waypoint = 1
	if not route.is_empty():
		position = route[0]


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.name = "RaiderSprite"
	_sprite.texture = _make_enemy_texture()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.modulate = Color("#c65356") if is_boss else Color("#e76f61")
	# Raiders were drawn at native 18px which read as large as a tower; both
	# regular and boss variants are scaled down so the horde looks like a horde.
	_sprite.scale = Vector2(BOSS_SPRITE_SCALE, BOSS_SPRITE_SCALE) if is_boss else Vector2(RAIDER_SPRITE_SCALE, RAIDER_SPRITE_SCALE)
	_sprite.position = Vector2(0.0, -1.0)
	add_child(_sprite)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_alive or route.size() < 2:
		return

	var distance_to_travel: float = move_speed * delta
	while distance_to_travel > 0.0 and _target_waypoint < route.size():
		var destination: Vector2 = route[_target_waypoint]
		var offset: Vector2 = destination - position
		var distance_to_waypoint: float = offset.length()
		if distance_to_waypoint <= distance_to_travel:
			position = destination
			distance_to_travel -= distance_to_waypoint
			_target_waypoint += 1
		else:
			position += offset / distance_to_waypoint * distance_to_travel
			distance_to_travel = 0.0

	if _target_waypoint >= route.size():
		is_alive = false
		escaped.emit()
		queue_free()


func take_damage(amount: int) -> void:
	if not is_alive:
		return
	health -= amount
	queue_redraw()
	if health <= 0:
		is_alive = false
		killed.emit(gold_reward)
		queue_free()


func get_route_progress() -> float:
	if route.size() < 2:
		return 0.0
	var segment_end: int = mini(_target_waypoint, route.size() - 1)
	var segment_start: int = maxi(0, segment_end - 1)
	var segment_length: float = route[segment_start].distance_to(route[segment_end])
	if segment_length <= 0.0:
		return float(segment_end)
	var progress_on_segment: float = (
		route[segment_start].distance_to(position) / segment_length
	)
	return float(segment_start) + progress_on_segment


func _draw() -> void:
	# The health bar follows the sprite scale so it stays snug above the
	# raider's head instead of floating over a full-size sprite's width.
	var sprite_scale: float = BOSS_SPRITE_SCALE if is_boss else RAIDER_SPRITE_SCALE
	var bar_width: float = roundf(16.0 * sprite_scale)
	var bar_top: float = roundf(-5.0 - 9.0 * sprite_scale)
	var bar_rect: Rect2 = Rect2(-bar_width * 0.5, bar_top, bar_width, 3.0)
	draw_rect(bar_rect, Color("#191a1e"))
	draw_rect(Rect2(bar_rect.position.x + 1.0, bar_top + 1.0, bar_width - 2.0, 1.0), Color("#713540"))
	var health_ratio: float = clampf(float(health) / float(maxi(1, max_health)), 0.0, 1.0)
	if health_ratio > 0.0:
		draw_rect(
			Rect2(bar_rect.position.x + 1.0, bar_top + 1.0, (bar_width - 2.0) * health_ratio, 1.0),
			Color("#ed7979")
		)


func _make_enemy_texture() -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = load(OUTLINED_ATLAS_PATH) as Texture2D
	var atlas_column: int = ENEMY_TILE_ID % ATLAS_COLUMNS
	var atlas_row: int = int(ENEMY_TILE_ID / ATLAS_COLUMNS)
	texture.region = Rect2(
		float(atlas_column * ATLAS_STEP),
		float(atlas_row * ATLAS_STEP),
		float(ATLAS_STEP),
		float(ATLAS_STEP)
	)
	return texture
