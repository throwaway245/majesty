extends Node2D

signal gold_earned(amount: int)
signal wave_status_changed(status: String, button_text: String, can_start: bool)
signal wave_activity_changed(active: bool)

const ENEMY_SCRIPT: GDScript = preload("res://src/game/enemy_unit.gd")
const PROJECTILE_SCRIPT: GDScript = preload("res://src/game/tower_projectile.gd")
const GOLD_PER_KILL: int = 25
const BASE_WAVE_SIZE: int = 6
const ENEMY_SPAWN_INTERVAL: float = 0.95
const ENEMY_MOVE_SPEED: float = 48.0
const ENEMY_HEALTH: int = 3
const TOWER_RANGE: float = 110.0
const TOWER_FIRE_INTERVAL: float = 0.8
const TOWER_DAMAGE: int = 1

var _enemy_route: Array[Vector2] = []
var _tower_positions: Array[Vector2] = []
var _tower_cooldowns: Array[float] = []
var _enemies: Array = []
var _wave_number: int = 0
var _wave_size: int = 0
var _spawned_count: int = 0
var _defeated_count: int = 0
var _escaped_count: int = 0
var _spawn_timer: float = 0.0
var _wave_active: bool = false


func configure(overworld: Variant) -> void:
	_enemy_route = overworld.get_enemy_route()
	_tower_positions = overworld.get_defense_tower_positions()
	_tower_cooldowns.clear()
	for tower_index: int in range(_tower_positions.size()):
		_tower_cooldowns.append(0.12 * float(tower_index))
	wave_status_changed.emit("DEFENSE READY", "START WAVE", true)


func start_wave() -> void:
	if _wave_active or _enemy_route.size() < 2:
		return
	_wave_number += 1
	_wave_size = BASE_WAVE_SIZE + (_wave_number - 1) * 2
	_spawned_count = 0
	_defeated_count = 0
	_escaped_count = 0
	_spawn_timer = ENEMY_SPAWN_INTERVAL
	_wave_active = true
	wave_activity_changed.emit(true)
	_spawn_enemy()


func _process(delta: float) -> void:
	if not _wave_active:
		return

	if _spawned_count < _wave_size:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_enemy()
			_spawn_timer = ENEMY_SPAWN_INTERVAL

	_remove_expired_enemies()
	_update_towers(delta)
	if _spawned_count >= _wave_size and _enemies.is_empty():
		_wave_active = false
		wave_activity_changed.emit(false)
		wave_status_changed.emit(
			"WAVE %d CLEARED  ·  +%d GOLD" % [_wave_number, _defeated_count * GOLD_PER_KILL],
			"START WAVE %d" % (_wave_number + 1),
			true
		)


func _spawn_enemy() -> void:
	var enemy: Variant = ENEMY_SCRIPT.new()
	var enemy_health: int = ENEMY_HEALTH + int((_wave_number - 1) / 2)
	var enemy_speed: float = ENEMY_MOVE_SPEED + float(_wave_number - 1) * 2.0
	enemy.configure(_enemy_route, enemy_health, enemy_speed, GOLD_PER_KILL)
	enemy.killed.connect(_on_enemy_killed)
	enemy.escaped.connect(_on_enemy_escaped)
	add_child(enemy)
	_enemies.append(enemy)
	_spawned_count += 1
	_emit_wave_status()


func _update_towers(delta: float) -> void:
	for tower_index: int in range(_tower_positions.size()):
		_tower_cooldowns[tower_index] = maxf(0.0, _tower_cooldowns[tower_index] - delta)
		if _tower_cooldowns[tower_index] > 0.0:
			continue
		var target: Variant = _select_target(_tower_positions[tower_index])
		if target == null:
			continue
		var projectile: Variant = PROJECTILE_SCRIPT.new()
		projectile.z_index = 1
		add_child(projectile)
		projectile.launch(_tower_positions[tower_index], target, TOWER_DAMAGE)
		_tower_cooldowns[tower_index] = TOWER_FIRE_INTERVAL


func _select_target(tower_position: Vector2) -> Variant:
	var best_target: Variant = null
	var best_progress: float = -1.0
	for enemy: Variant in _enemies:
		if not is_instance_valid(enemy) or not enemy.is_alive:
			continue
		if tower_position.distance_squared_to(enemy.position) > TOWER_RANGE * TOWER_RANGE:
			continue
		var progress: float = enemy.get_route_progress()
		if progress > best_progress:
			best_progress = progress
			best_target = enemy
	return best_target


func _remove_expired_enemies() -> void:
	for enemy_index: int in range(_enemies.size() - 1, -1, -1):
		var enemy: Variant = _enemies[enemy_index]
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			_enemies.remove_at(enemy_index)


func _on_enemy_killed(reward: int) -> void:
	_defeated_count += 1
	gold_earned.emit(reward)
	_emit_wave_status()


func _on_enemy_escaped() -> void:
	_escaped_count += 1
	_emit_wave_status()


func _emit_wave_status() -> void:
	var status: String = "WAVE %d  ·  %d / %d DOWN" % [
		_wave_number,
		_defeated_count,
		_wave_size,
	]
	if _escaped_count > 0:
		status += "  ·  %d ESCAPED" % _escaped_count
	wave_status_changed.emit(status, "WAVE %d ACTIVE" % _wave_number, false)
