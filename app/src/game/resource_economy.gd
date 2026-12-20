extends Node

signal resources_changed(resources: Dictionary)

const STARTING_RESOURCES: Dictionary = {
	"wood": 486,
	"stone": 302,
	"food": 1200,
	"iron": 0,
	"gold": 12800,
	"water": 0,
}

var _resources: Dictionary = STARTING_RESOURCES.duplicate()


func get_snapshot() -> Dictionary:
	return _resources.duplicate()


func get_balance(resource_type: String) -> int:
	return int(_resources.get(resource_type, 0))


func get_shortage(costs: Dictionary) -> Dictionary:
	for resource_variant: Variant in costs.keys():
		var resource_type: String = str(resource_variant)
		var required: int = maxi(0, int(costs[resource_variant]))
		var available: int = get_balance(resource_type)
		if available < required:
			return {
				"resource": resource_type,
				"required": required,
				"available": available,
			}
	return {}


func can_afford(costs: Dictionary) -> bool:
	return get_shortage(costs).is_empty()


func spend(costs: Dictionary) -> bool:
	if not can_afford(costs):
		return false
	for resource_variant: Variant in costs.keys():
		var resource_type: String = str(resource_variant)
		_resources[resource_type] = get_balance(resource_type) - maxi(0, int(costs[resource_variant]))
	resources_changed.emit(get_snapshot())
	return true


func add_resource(resource_type: String, amount: int) -> void:
	if not _resources.has(resource_type) or amount <= 0:
		return
	_resources[resource_type] = get_balance(resource_type) + amount
	resources_changed.emit(get_snapshot())
