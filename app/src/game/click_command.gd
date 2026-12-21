extends RefCounted

## Holds the Keeper's direct "hand of the king" click tools.
##
## Two verbs live here and nowhere else:
##   * STRIKE — a click on an enemy deals `strike_damage` to it.
##   * GATHER — a click on a terrain resource deposits `strike_damage` units of
##     that resource straight into the royal stores.
##
## The module is pure logic (no nodes, no rendering) so the numbers can be
## asserted from headless tests exactly like the Pantry and the logistics sim.
## The HUD's "Click Power" upgrade feeds `set_power(level)`; every other system
## reads `get_damage()` so one upgrade strengthens both verbs.

enum Verb {
	STRIKE,
	GATHER,
}

const BASE_DAMAGE: int = 1
const MAX_DAMAGE: int = 8
const MAXIMUM_GATHER_BATCH: int = 24

const GATHERABLE_RESOURCES: Array[String] = ["wood", "stone", "food", "iron", "gold", "water"]

var _power_level: int = 0
var _strike_hits: int = 0
var _gathered: Dictionary = {}
var _gathered_total: int = 0


func _init() -> void:
	_reset_gathered()


func _reset_gathered() -> void:
	_gathered.clear()
	for resource_type: String in GATHERABLE_RESOURCES:
		_gathered[resource_type] = 0
	_gathered_total = 0


## Click Power level (0 = the base "Click Power I" tooltip).
func set_power(level: int) -> void:
	_power_level = clampi(level, 0, MAX_DAMAGE - BASE_DAMAGE)


func get_power() -> int:
	return _power_level


## Damage one click deals to an enemy, and units one click gathers from terrain.
func get_damage() -> int:
	return clampi(BASE_DAMAGE + _power_level, BASE_DAMAGE, MAX_DAMAGE)


## How much an enemy hit is worth for the given enemy. Bosses take the same
## per-click damage but are a long fight on purpose.
func get_strike_damage(_is_boss: bool = false) -> int:
	return get_damage()


## Units a terrain resource node yields per click.
func get_gather_yield(_resource_type: String) -> int:
	return get_damage()


func can_gather(resource_type: String) -> bool:
	return GATHERABLE_RESOURCES.has(resource_type)


## Applies a click strike. Returns the damage actually handed to the enemy.
func apply_strike() -> int:
	_strike_hits += 1
	return get_damage()


## Registers a terrain gather click. Returns the amount banked, or 0 if the
## resource is unknown to the stores.
func gather(resource_type: String) -> int:
	if not can_gather(resource_type):
		return 0
	var amount: int = clampi(get_gather_yield(resource_type), 0, MAXIMUM_GATHER_BATCH)
	if amount <= 0:
		return 0
	_gathered[resource_type] = int(_gathered.get(resource_type, 0)) + amount
	_gathered_total += amount
	return amount


func get_strike_hits() -> int:
	return _strike_hits


func get_gathered_total() -> int:
	return _gathered_total


func get_gathered(resource_type: String) -> int:
	return int(_gathered.get(resource_type, 0))


func get_gathered_snapshot() -> Dictionary:
	return _gathered.duplicate()


## Short HUD status line for a terrain click.
func describe_gather(resource_type: String, amount: int) -> String:
	return "+%d %s gathered  ·  Click Power %d" % [amount, resource_type, get_damage()]


## Short HUD status line for an enemy click.
func describe_strike(damage: int, enemy_health: int, enemy_max_health: int) -> String:
	return "Strike! -%d HP  ·  enemy %d / %d" % [
		damage, maxi(0, enemy_health), maxi(1, enemy_max_health),
	]
