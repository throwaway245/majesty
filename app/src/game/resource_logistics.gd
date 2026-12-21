extends Node2D

signal resource_delivered(resource_type: String, amount: int)
signal logistics_status_changed(status: String)

const RESOURCE_INTERVAL: float = 2.5
const PIPE_PACKET_SPEED: float = 5.0
const MAX_DISPATCH_PER_FRAME: int = 4

var _overworld: Node
var _wave_active: bool = false
var _producers: Array[Dictionary] = []
var _packets: Array[Dictionary] = []


func configure(overworld: Node) -> void:
	_overworld = overworld
	_refresh_pipe_overlay()


func register_building(building_name: String, cell: Vector2i) -> void:
	if not ["Lumber Camp", "Quarry", "Farm", "Well"].has(building_name):
		return
	var resource_type: String = str(_overworld.call("get_resource_type_for_building", building_name, cell))
	if resource_type.is_empty():
		var needed: String = str(_overworld.call("get_resource_requirement", building_name))
		logistics_status_changed.emit(
			"%s idle · needs %s nearby" % [building_name, needed]
		)
		return
	_producers.append(
		{
			"name": building_name,
			"cell": cell,
			"resource": resource_type,
			"timer": 0.0,
			"stored": 0,
		}
	)
	logistics_status_changed.emit(
		"%s ready · gathers %s in waves; pipe to the castle's red intake"
		% [building_name, _resource_label(resource_type)]
	)


## Drops a demolished gathering building: its producer (and anything it had
## stored unbanked) goes with it. Connected to the overworld's
## building_destroyed signal.
func unregister_building(building_name: String, cell: Vector2i) -> void:
	var removed_count: int = 0
	for producer_index: int in range(_producers.size() - 1, -1, -1):
		if _producers[producer_index]["cell"] == cell:
			_producers.remove_at(producer_index)
			removed_count += 1
	if removed_count > 0:
		logistics_status_changed.emit("%s demolished · site cleared" % building_name)


## A demolished pipe segment cancels every packet still routed through it
## and redraws the overlay without the segment. Connected to the
## overworld's pipe_destroyed signal.
func on_pipe_destroyed(cell: Vector2i) -> void:
	for packet_index: int in range(_packets.size() - 1, -1, -1):
		var route: Array = _packets[packet_index]["route"]
		if route.has(cell):
			_packets.remove_at(packet_index)
	_refresh_pipe_overlay()


func set_wave_active(active: bool) -> void:
	_wave_active = active
	if not active:
		return
	var connected_producers: int = 0
	for producer: Dictionary in _producers:
		var route: Array[Vector2i] = _overworld.call(
			"get_pipe_route_for_building", producer["cell"]
		)
		if not route.is_empty():
			connected_producers += 1
	if connected_producers > 0:
		logistics_status_changed.emit(
			"Wave gathering active · %d site(s) connected to the castle" % connected_producers
		)
	else:
		logistics_status_changed.emit(
			"Wave gathering active · pipe a resource site to the castle's red intake"
		)


func on_pipe_placed(_cell: Vector2i) -> void:
	_dispatch_pending()
	_refresh_pipe_overlay()
	var connected_producers: int = 0
	for producer: Dictionary in _producers:
		var route: Array[Vector2i] = _overworld.call(
			"get_pipe_route_for_building", producer["cell"]
		)
		if not route.is_empty():
			connected_producers += 1
	if connected_producers > 0:
		logistics_status_changed.emit(
			"Pipe reaches the castle intake · %d gathering site(s) connected" % connected_producers
		)
	elif bool(_overworld.call("has_pipe_network_to_castle_bridge")):
		logistics_status_changed.emit(
			"Pipe reaches the castle intake · connect a gathering building to bank resources"
		)
	else:
		logistics_status_changed.emit(
			"Pipe laid · extend the line to the red pipe at the castle bridge"
		)


func _process(delta: float) -> void:
	_tick_producers(delta)
	_dispatch_pending()
	var packets_were_active: bool = not _packets.is_empty()
	_tick_packets(delta)
	if packets_were_active or not _packets.is_empty():
		_refresh_pipe_overlay()


func _tick_producers(delta: float) -> void:
	if not _wave_active:
		return
	for producer_index: int in range(_producers.size()):
		var producer: Dictionary = _producers[producer_index]
		producer["timer"] = float(producer["timer"]) + delta
		while float(producer["timer"]) >= RESOURCE_INTERVAL:
			producer["timer"] = float(producer["timer"]) - RESOURCE_INTERVAL
			producer["stored"] = int(producer["stored"]) + 1
		_producers[producer_index] = producer


func _dispatch_pending() -> void:
	if _overworld == null or _producers.is_empty():
		return
	var dispatches_left: int = MAX_DISPATCH_PER_FRAME
	for producer_index: int in range(_producers.size()):
		if dispatches_left <= 0:
			break
		var producer: Dictionary = _producers[producer_index]
		if int(producer["stored"]) <= 0:
			continue
		var route: Array[Vector2i] = _overworld.call(
			"get_pipe_route_for_building", producer["cell"]
		)
		if route.is_empty():
			continue
		producer["stored"] = int(producer["stored"]) - 1
		_producers[producer_index] = producer
		_packets.append({"resource": str(producer["resource"]), "route": route, "progress": 0.0})
		dispatches_left -= 1
	if not _packets.is_empty():
		_refresh_pipe_overlay()


func _tick_packets(delta: float) -> void:
	for packet_index: int in range(_packets.size() - 1, -1, -1):
		var packet: Dictionary = _packets[packet_index]
		var route: Array = packet["route"]
		packet["progress"] = float(packet["progress"]) + delta * PIPE_PACKET_SPEED
		if float(packet["progress"]) >= float(route.size() - 1):
			resource_delivered.emit(str(packet["resource"]), 1)
			_packets.remove_at(packet_index)
		else:
			_packets[packet_index] = packet


func _refresh_pipe_overlay() -> void:
	if _overworld == null:
		return
	_overworld.call("set_pipe_packets", _packets)


func _resource_label(resource_type: String) -> String:
	match resource_type:
		"wood":
			return "wood"
		"stone":
			return "stone"
		"food":
			return "food"
		"iron":
			return "iron"
		"gold":
			return "gold"
		"water":
			return "water"
	return resource_type
