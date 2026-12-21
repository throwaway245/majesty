extends Node2D

signal gold_earned(amount: int)
signal wave_status_changed(status: String, button_text: String, can_start: bool)
signal wave_activity_changed(active: bool)
signal castle_hearts_changed(hearts: int)
signal boss_defeated(hearts_lost: int)
signal wave_started(wave_number: int)
signal wave_ended(wave_number: int, cleared: bool)

const ENEMY_SCRIPT: GDScript = preload("res://src/game/enemy_unit.gd")
const PROJECTILE_SCRIPT: GDScript = preload("res://src/game/tower_projectile.gd")
const TOTAL_WAVES: int = 15
const GOLD_PER_KILL: int = 25
const BASE_WAVE_SIZE: int = 6
const ENEMY_SPAWN_INTERVAL: float = 0.95
const ENEMY_MOVE_SPEED: float = 48.0
const ENEMY_HEALTH: int = 3
const TOWER_RANGE: float = 110.0
const TOWER_FIRE_INTERVAL: float = 0.8
const TOWER_DAMAGE: int = 1
const BOSS_HEALTH: int = 48
const BOSS_SPEED: float = 30.0
const BOSS_REWARD: int = 250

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
var _retry_wave: bool = false
var _hearts: int = 3
var _boss_victory: bool = false


func configure(overworld: Variant) -> void:
	_enemy_route = overworld.get_enemy_route()
	_tower_positions = overworld.get_defense_tower_positions()
	_tower_cooldowns.clear()
	for tower_index: int in range(_tower_positions.size()):
		_tower_cooldowns.append(0.12 * float(tower_index))
	castle_hearts_changed.emit(_hearts)
	wave_status_changed.emit(
		"DEFENSE READY  ·  %d WAVES" % TOTAL_WAVES,
		"TRADE · START WAVE 1 / %d" % TOTAL_WAVES,
		true
	)


## Adds one player-placed Watchtower to the firing line. Towers are never
## pre-placed — the overworld calls this (via its defense_tower_placed
## signal) only when the player actually builds one.
func add_defense_tower(world_position: Vector2) -> void:
	_tower_positions.append(world_position)
	_tower_cooldowns.append(0.0)


## Takes a demolished Watchtower off the firing line (position and its
## cooldown are removed together so the arrays stay in sync).
func remove_defense_tower(world_position: Vector2) -> void:
	for tower_index: int in range(_tower_positions.size()):
		if _tower_positions[tower_index].distance_squared_to(world_position) < 0.01:
			_tower_positions.remove_at(tower_index)
			_tower_cooldowns.remove_at(tower_index)
			return


func begin_next_kingdom(kingdom_number: int) -> void:
	_wave_number = 0
	_wave_size = 0
	_spawned_count = 0
	_defeated_count = 0
	_escaped_count = 0
	_wave_active = false
	_retry_wave = false
	_boss_victory = false
	_hearts = 3
	for enemy: Variant in _enemies:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			enemy.queue_free()
	_enemies.clear()
	castle_hearts_changed.emit(_hearts)
	wave_activity_changed.emit(false)
	wave_status_changed.emit(
		"KINGDOM %d  ·  DEFENSE READY  ·  %d WAVES" % [kingdom_number, TOTAL_WAVES],
		"TRADE · START WAVE 1 / %d" % TOTAL_WAVES,
		true
	)


func start_wave() -> void:
	if _wave_active or _boss_victory or _hearts <= 0 or _enemy_route.size() < 2:
		return
	if not _retry_wave:
		_wave_number += 1
	_retry_wave = false
	_wave_size = (
		1
		if _wave_number == TOTAL_WAVES
		else BASE_WAVE_SIZE + int((_wave_number - 1) / 2)
	)
	_spawned_count = 0
	_defeated_count = 0
	_escaped_count = 0
	_spawn_timer = ENEMY_SPAWN_INTERVAL
	_wave_active = true
	wave_activity_changed.emit(true)
	wave_started.emit(_wave_number)
	_spawn_enemy()


func get_total_waves() -> int:
	return TOTAL_WAVES


## Current castle hearts (0..3); read by the save system.
func get_hearts() -> int:
	return _hearts


## Resumes a mid-kingdom save: keeps the wave counter where it was and restores
## the remaining hearts.
func restore_progress(kingdom_number: int, wave_number: int, hearts: int) -> void:
	_wave_number = clampi(wave_number, 0, TOTAL_WAVES - 1)
	_wave_size = 0
	_spawned_count = 0
	_defeated_count = 0
	_escaped_count = 0
	_wave_active = false
	_retry_wave = false
	_boss_victory = false
	_hearts = clampi(hearts, 0, 3)
	castle_hearts_changed.emit(_hearts)
	wave_activity_changed.emit(false)
	wave_status_changed.emit(
		"KINGDOM %d  ·  RESUMED  ·  WAVE %d / %d" % [kingdom_number, _wave_number, TOTAL_WAVES],
		"TRADE · START WAVE %d / %d" % [mini(_wave_number + 1, TOTAL_WAVES), TOTAL_WAVES],
		true
	)


## Living, spawned enemies — the set the Keeper can click to strike.
func get_live_enemies() -> Array:
	var live: Array = []
	for enemy: Variant in _enemies:
		if not is_instance_valid(enemy):
			continue
		if not bool(enemy.get("is_alive")):
			continue
		if (enemy as Node).is_queued_for_deletion():
			continue
		live.append(enemy)
	return live


func get_active_enemy_count() -> int:
	return get_live_enemies().size()


func get_next_wave_number() -> int:
	return _wave_number if _retry_wave else mini(_wave_number + 1, TOTAL_WAVES)


func is_retry_wave() -> bool:
	return _retry_wave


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
		wave_ended.emit(_wave_number, true)
		if _wave_number == TOTAL_WAVES:
			_boss_victory = true
			wave_status_changed.emit("BOSS DEFEATED  ·  PRESTIGE UNLOCKED", "BOSS DEFEATED", false)
			boss_defeated.emit(3 - _hearts)
		else:
			wave_status_changed.emit(
				"WAVE %d / %d CLEARED  ·  +%d GOLD" % [
					_wave_number, TOTAL_WAVES, _defeated_count * GOLD_PER_KILL,
				],
				"TRADE · START WAVE %d / %d" % [_wave_number + 1, TOTAL_WAVES],
				true
			)


func _spawn_enemy() -> void:
	var enemy: Variant = ENEMY_SCRIPT.new()
	var is_boss: bool = _wave_number == TOTAL_WAVES
	var enemy_health: int = (
		BOSS_HEALTH
		if is_boss
		else ENEMY_HEALTH + int((_wave_number - 1) / 5)
	)
	var enemy_speed: float = BOSS_SPEED if is_boss else ENEMY_MOVE_SPEED + float(_wave_number - 1) * 1.0
	var reward: int = BOSS_REWARD if is_boss else GOLD_PER_KILL
	enemy.configure(_enemy_route, enemy_health, enemy_speed, reward, is_boss)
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
	if not _wave_active:
		return
	_defeated_count += 1
	gold_earned.emit(reward)
	_emit_wave_status()


func _on_enemy_escaped() -> void:
	if not _wave_active:
		return
	_escaped_count += 1
	_wave_active = false
	_retry_wave = true
	wave_ended.emit(_wave_number, false)
	_hearts = maxi(0, _hearts - 1)
	castle_hearts_changed.emit(_hearts)
	wave_activity_changed.emit(false)
	for enemy: Variant in _enemies:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			enemy.queue_free()
	_enemies.clear()
	if _hearts <= 0:
		_retry_wave = false
		wave_status_changed.emit("CASTLE FALLEN  ·  NO HEARTS LEFT", "KINGDOM LOST", false)
	else:
		wave_status_changed.emit(
			"ENEMY ESCAPED  ·  HEART LOST  ·  REPEAT WAVE %d / %d" % [_wave_number, TOTAL_WAVES],
			"TRADE · RETRY WAVE %d / %d" % [_wave_number, TOTAL_WAVES],
			true
		)


func _emit_wave_status() -> void:
	var label: String = "BOSS" if _wave_number == TOTAL_WAVES else "WAVE"
	var status: String = "%s %d / %d  ·  %d / %d DOWN" % [
		label, _wave_number, TOTAL_WAVES, _defeated_count, _wave_size,
	]
	wave_status_changed.emit(status, "%s %d ACTIVE" % [label, _wave_number], false)
