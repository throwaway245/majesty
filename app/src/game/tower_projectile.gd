extends Node2D

const PROJECTILE_SPEED: float = 300.0

var target: Variant
var damage: int = 1
var _direction: Vector2 = Vector2.RIGHT


func launch(origin: Vector2, target_enemy: Variant, hit_damage: int) -> void:
	position = origin
	target = target_enemy
	damage = hit_damage
	queue_redraw()


func _process(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_alive:
		queue_free()
		return

	var offset: Vector2 = target.position - position
	var distance: float = offset.length()
	if distance <= PROJECTILE_SPEED * delta:
		target.take_damage(damage)
		queue_free()
		return

	_direction = offset / distance
	position += _direction * PROJECTILE_SPEED * delta
	rotation = _direction.angle()
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(-9.0, 0.0), Vector2(2.0, 0.0), Color("#f0bf68"), 3.0, true)
	draw_circle(Vector2.ZERO, 3.0, Color("#fff0bb"))
