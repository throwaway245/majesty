extends Node2D

## Resolves the Keeper's direct clicks against the horde.
##
## The wave director owns the enemies; this node only answers two questions:
## "is there a living raider under this world position?" and "strike it".
## Keeping the pick math in one place means the HUD reticle and the actual
## damage click always agree on what is being targeted.

signal enemy_struck(result: Dictionary)

const ENEMY_HIT_RADIUS: float = 11.0
const BOSS_HIT_RADIUS: float = 19.0

var _wave_director: Node
var _click_command: RefCounted


func configure(wave_director: Node, click_command: RefCounted) -> void:
	_wave_director = wave_director
	_click_command = click_command


func get_live_enemies() -> Array:
	if _wave_director == null:
		return []
	if not _wave_director.has_method("get_live_enemies"):
		return []
	var live: Array = _wave_director.call("get_live_enemies")
	return live


func _hit_radius(enemy: Variant) -> float:
	if enemy == null:
		return ENEMY_HIT_RADIUS
	if bool(enemy.get("is_boss")):
		return BOSS_HIT_RADIUS
	return ENEMY_HIT_RADIUS


func _enemy_position(enemy: Variant) -> Vector2:
	if enemy is Node2D:
		return (enemy as Node2D).global_position
	return Vector2.ZERO


## Returns the living enemy closest to `world_position`, or an empty Dictionary.
func find_enemy_at(world_position: Vector2) -> Dictionary:
	var best_enemy: Variant = null
	var best_ratio: float = INF
	var best_distance: float = INF
	for enemy_variant: Variant in get_live_enemies():
		if not is_instance_valid(enemy_variant):
			continue
		if not bool(enemy_variant.get("is_alive")):
			continue
		var enemy_position: Vector2 = _enemy_position(enemy_variant)
		var distance: float = enemy_position.distance_to(world_position)
		var radius: float = _hit_radius(enemy_variant)
		if distance > radius:
			continue
		var ratio: float = distance / radius
		if ratio < best_ratio:
			best_ratio = ratio
			best_distance = distance
			best_enemy = enemy_variant
	if best_enemy == null:
		return {}
	return {
		"enemy": best_enemy,
		"position": _enemy_position(best_enemy),
		"radius": _hit_radius(best_enemy),
		"distance": best_distance,
	}


## Describes the enemy under the cursor for the hover reticle (or {} if none).
func describe_hover(world_position: Vector2) -> Dictionary:
	var target: Dictionary = find_enemy_at(world_position)
	if target.is_empty():
		return {}
	var enemy: Variant = target["enemy"]
	return {
		"kind": "enemy",
		"position": target["position"],
		"radius": target["radius"],
		"health": int(enemy.get("health")),
		"max_health": int(enemy.get("max_health")),
		"is_boss": bool(enemy.get("is_boss")),
	}


## Applies one click strike. Returns {} when nothing was under the cursor.
func try_strike(world_position: Vector2) -> Dictionary:
	var target: Dictionary = find_enemy_at(world_position)
	if target.is_empty():
		return {}
	var enemy: Variant = target["enemy"]
	if not is_instance_valid(enemy) or not bool(enemy.get("is_alive")):
		return {}
	var damage: int = 1
	if _click_command != null:
		damage = int(_click_command.call("get_strike_damage", bool(enemy.get("is_boss"))))
	var max_health: int = maxi(1, int(enemy.get("max_health")))
	var is_boss: bool = bool(enemy.get("is_boss"))
	enemy.call("take_damage", damage)
	var killed: bool = not bool(enemy.get("is_alive"))
	var health: int = maxi(0, int(enemy.get("health")))
	var result: Dictionary = {
		"damage": damage,
		"killed": killed,
		"is_boss": is_boss,
		"health": health,
		"max_health": max_health,
		"position": target["position"],
	}
	enemy_struck.emit(result)
	return result
