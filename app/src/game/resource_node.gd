extends Node2D

## A clickable terrain resource on the eastern side of the valley.
##
## Each node owns a small reserve (`_reserve` clicks) so one outcrop cannot be
## strip-mined forever. With `_respawns` set, the reserve refills after a short
## rest, which keeps the Wilds a renewable click-gathering field without timers
## the player has to babysit.

signal depleted(resource_type: String)

const RESPAWN_SECONDS: float = 18.0
const HIT_FLASH_SECONDS: float = 0.22
const HIT_SHAKE_SECONDS: float = 0.18
const HIT_SHAKE_OFFSET: float = 1.6
const PARTICLE_COUNT: int = 6
const PARTICLE_LIFETIME: float = 0.42
const PARTICLE_GRAVITY: float = 42.0
const PARTICLE_SPEED: float = 26.0

var resource_type: String = "wood"
var tile_size: int = 16
var hit_radius: float = 10.0
var display_name: String = "Resource"
var tint: Color = Color.WHITE
var max_reserve: int = 12
var reserve: int = 12
var respawns: bool = false

var _respawn_timer: float = 0.0
var _flash_timer: float = 0.0
var _shake_timer: float = 0.0
var _particles: Array[Dictionary] = []
var _sprite: Sprite2D
var _has_animated_props: bool = false


func configure_node(resource_type_name: String, node_tile_size: int, node_tint: Color) -> void:
	resource_type = resource_type_name
	tile_size = node_tile_size
	tint = node_tint
	display_name = resource_type_name.capitalize()
	match resource_type_name:
		"wood":
			hit_radius = 10.5
			max_reserve = 14
			respawns = true
		"stone":
			hit_radius = 11.0
			max_reserve = 12
			respawns = true
		"food":
			hit_radius = 10.0
			max_reserve = 10
			respawns = true
		"iron":
			hit_radius = 10.5
			max_reserve = 8
			respawns = false
		"gold":
			hit_radius = 10.5
			max_reserve = 7
			respawns = false
		"water":
			hit_radius = 12.0
			max_reserve = 16
			respawns = true
	reserve = max_reserve


func register_visual(sprite: Sprite2D) -> void:
	_sprite = sprite
	_sprite.position = Vector2.ZERO
	_sprite.modulate = tint


func is_depleted() -> bool:
	return reserve <= 0


func is_resting() -> bool:
	return reserve <= 0 and respawns


## Called when a click lands: spends one reserve and reports the yield.
func harvest(yield_amount: int) -> int:
	if reserve <= 0 or yield_amount <= 0:
		return 0
	reserve -= 1
	_has_animated_props = true
	_flash_timer = HIT_FLASH_SECONDS
	_shake_timer = HIT_SHAKE_SECONDS
	_spawn_particles()
	if reserve <= 0:
		if respawns:
			_respawn_timer = RESPAWN_SECONDS
		depleted.emit(resource_type)
	_refresh_sprite()
	return yield_amount


## Short label shown under the hover reticle.
func describe_hover() -> String:
	if reserve <= 0:
		return "%s exhausted" % display_name.to_lower()
	return "Click to gather %s  ·  %d left" % [display_name.to_lower(), reserve]


## True when a click at `world_position` lands on this node.
func contains_point(world_position: Vector2) -> bool:
	if reserve <= 0:
		return false
	return global_position.distance_to(world_position) <= hit_radius


func _process(delta: float) -> void:
	if not _has_animated_props:
		return
	if _respawn_timer > 0.0:
		_respawn_timer = maxf(0.0, _respawn_timer - delta)
		if _respawn_timer <= 0.0:
			reserve = max_reserve
			_refresh_sprite()
	_flash_timer = maxf(0.0, _flash_timer - delta)
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
	_tick_particles(delta)
	if _flash_timer <= 0.0 and _shake_timer <= 0.0 and _particles.is_empty():
		_has_animated_props = false
		_apply_rest_state()
	queue_redraw()


func _spawn_particles() -> void:
	for particle_index: int in range(PARTICLE_COUNT):
		var angle: float = TAU * float(particle_index) / float(PARTICLE_COUNT) + randf() * 0.6
		var speed: float = PARTICLE_SPEED * (0.6 + randf() * 0.7)
		_particles.append(
			{
				"position": Vector2(randf_range(-3.0, 3.0), randf_range(-4.0, 1.0)),
				"velocity": Vector2(cos(angle), sin(angle)) * speed + Vector2(0.0, -18.0),
				"life": PARTICLE_LIFETIME,
			}
		)


func _tick_particles(delta: float) -> void:
	for particle_index: int in range(_particles.size() - 1, -1, -1):
		var particle: Dictionary = _particles[particle_index]
		particle["life"] = float(particle["life"]) - delta
		if float(particle["life"]) <= 0.0:
			_particles.remove_at(particle_index)
			continue
		var velocity: Vector2 = particle["velocity"] as Vector2
		velocity.y += PARTICLE_GRAVITY * delta
		particle["velocity"] = velocity
		particle["position"] = (particle["position"] as Vector2) + velocity * delta
		_particles[particle_index] = particle


func _apply_rest_state() -> void:
	if _sprite == null:
		return
	var rested: bool = is_depleted() and not respawns
	_sprite.position = Vector2.ZERO
	_sprite.modulate = tint
	if rested:
		# Worked-out deposits stay in the world as a dim stub so the map does
		# not visibly change shape under the player's feet.
		_sprite.modulate = Color(tint.r, tint.g, tint.b, 0.28)
		_sprite.scale = Vector2(0.78, 0.78)


func _refresh_sprite() -> void:
	if _sprite == null:
		return
	if _flash_timer > 0.0:
		_sprite.modulate = tint.lerp(Color.WHITE, 0.75)
	elif is_depleted():
		_sprite.modulate = Color(tint.r, tint.g, tint.b, 0.34 if not respawns else 0.6)
	else:
		_sprite.modulate = tint
	if _shake_timer > 0.0:
		_sprite.position = Vector2(
			randf_range(-HIT_SHAKE_OFFSET, HIT_SHAKE_OFFSET),
			randf_range(-HIT_SHAKE_OFFSET, HIT_SHAKE_OFFSET)
		)
	else:
		_sprite.position = Vector2.ZERO


func _draw() -> void:
	var half: float = float(tile_size) * 0.5
	if _flash_timer > 0.0:
		var flash_ratio: float = _flash_timer / HIT_FLASH_SECONDS
		draw_rect(
			Rect2(-half - 1.0, -half - 1.0, float(tile_size) + 2.0, float(tile_size) + 2.0),
			Color(1.0, 1.0, 1.0, 0.22 * flash_ratio),
			true
		)
	for particle: Dictionary in _particles:
		var life: float = clampf(float(particle["life"]) / PARTICLE_LIFETIME, 0.0, 1.0)
		var alpha: float = clampf(life * 1.4, 0.0, 1.0)
		draw_circle(particle["position"] as Vector2, 1.1 + life * 0.9, Color(tint.r, tint.g, tint.b, alpha))
