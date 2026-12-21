extends RefCounted

## Disk-backed save slots for the main menu.
##
## Three rotating manual slots plus one automatic "continue" slot, all written
## as small JSON documents under `user://saves/`. Pure file I/O with no nodes so
## the menu, the game loop, and the headless tests all share one implementation.

const DEFAULT_SAVE_DIRECTORY: String = "user://saves"
const SAVE_EXTENSION: String = ".json"
const MANUAL_SLOT_COUNT: int = 3
const AUTOSAVE_SLOT_ID: String = "autosave"
const SCHEMA_VERSION: int = 1

## World states a save can be in. The menu labels them, the loader only needs
## to know whether it may restore the slot.
const STATE_IN_PROGRESS: String = "in_progress"
const STATE_DEFEATED: String = "defeated"
const STATE_ABANDONED: String = "abandoned"

const RESOURCE_KEYS: Array[String] = ["wood", "stone", "food", "iron", "gold", "water"]

## Where slots live; overridable so tests (and future profiles) can redirect.
var save_directory: String = DEFAULT_SAVE_DIRECTORY


func get_slot_ids() -> Array[String]:
	var ids: Array[String] = [AUTOSAVE_SLOT_ID]
	for slot_index: int in range(1, MANUAL_SLOT_COUNT + 1):
		ids.append("slot_%d" % slot_index)
	return ids


func get_manual_slot_ids() -> Array[String]:
	var ids: Array[String] = []
	for slot_index: int in range(1, MANUAL_SLOT_COUNT + 1):
		ids.append("slot_%d" % slot_index)
	return ids


func get_slot_path(slot_id: String) -> String:
	return "%s/%s%s" % [save_directory, slot_id, SAVE_EXTENSION]


func _ensure_directory() -> void:
	if not DirAccess.dir_exists_absolute(save_directory):
		DirAccess.make_dir_recursive_absolute(save_directory)


## Snapshot of the world that a save file stores.
func build_snapshot(
	kingdom_number: int,
	wave_number: int,
	wave_total: int,
	hearts: int,
	resources: Dictionary,
	play_seconds: float,
	state: String = STATE_IN_PROGRESS
) -> Dictionary:
	var stamped_resources: Dictionary = {}
	for resource_key: String in RESOURCE_KEYS:
		stamped_resources[resource_key] = maxi(0, int(resources.get(resource_key, 0)))
	return {
		"schema": SCHEMA_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"kingdom": maxi(1, kingdom_number),
		"wave": maxi(0, wave_number),
		"wave_total": maxi(1, wave_total),
		"hearts": clampi(hearts, 0, 3),
		"play_seconds": maxf(0.0, play_seconds),
		"state": state if not state.is_empty() else STATE_IN_PROGRESS,
		"resources": stamped_resources,
	}


func write_slot(slot_id: String, snapshot: Dictionary) -> bool:
	if slot_id.is_empty():
		return false
	_ensure_directory()
	var document: Dictionary = snapshot.duplicate(true)
	document["slot"] = slot_id
	document["schema"] = SCHEMA_VERSION
	var file: FileAccess = FileAccess.open(get_slot_path(slot_id), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(document, "\t"))
	file.close()
	return true


## Writes the newest run into the auto slot used by "Continue".
func write_autosave(snapshot: Dictionary) -> bool:
	return write_slot(AUTOSAVE_SLOT_ID, snapshot)


func read_slot(slot_id: String) -> Dictionary:
	var path: String = get_slot_path(slot_id)
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var raw: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return {}
	var document: Dictionary = parsed as Dictionary
	if not document.has("kingdom"):
		return {}
	document["slot"] = slot_id
	return document


func has_slot(slot_id: String) -> bool:
	return not read_slot(slot_id).is_empty()


func delete_slot(slot_id: String) -> bool:
	var path: String = get_slot_path(slot_id)
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(path) == OK


## The freshest valid save on disk, used to decide whether "Continue" is live.
func get_most_recent_slot() -> Dictionary:
	var newest: Dictionary = {}
	for slot_id: String in get_slot_ids():
		var document: Dictionary = read_slot(slot_id)
		if document.is_empty():
			continue
		if newest.is_empty():
			newest = document
			continue
		if int(document.get("saved_at_unix", 0)) > int(newest.get("saved_at_unix", 0)):
			newest = document
	return newest


## First free manual slot, or an empty string when all three are taken.
func get_next_free_manual_slot() -> String:
	for slot_id: String in get_manual_slot_ids():
		if not has_slot(slot_id):
			return slot_id
	return ""


func get_slot_summaries() -> Array[Dictionary]:
	var summaries: Array[Dictionary] = []
	for slot_id: String in get_slot_ids():
		var document: Dictionary = read_slot(slot_id)
		summaries.append(_summarise(slot_id, document))
	return summaries


func _summarise(slot_id: String, document: Dictionary) -> Dictionary:
	var is_auto: bool = slot_id == AUTOSAVE_SLOT_ID
	var number: int = 0
	if not is_auto:
		number = int(slot_id.trim_prefix("slot_"))
		number = maxi(1, number)
	return {
		"slot_id": slot_id,
		"slot_number": number,
		"is_autosave": is_auto,
		"empty": document.is_empty(),
		"kingdom": int(document.get("kingdom", 0)),
		"wave": int(document.get("wave", 0)),
		"wave_total": int(document.get("wave_total", 15)),
		"hearts": int(document.get("hearts", 0)),
		"state": str(document.get("state", STATE_IN_PROGRESS)),
		"saved_at_unix": int(document.get("saved_at_unix", 0)),
		"play_seconds": float(document.get("play_seconds", 0.0)),
		"resources": document.get("resources", {}) as Dictionary,
	}


## "2 min ago" style stamp for the slot cards.
func format_relative_time(saved_at_unix: int) -> String:
	if saved_at_unix <= 0:
		return "never"
	var now: int = int(Time.get_unix_time_from_system())
	var age: int = maxi(0, now - saved_at_unix)
	if age < 60:
		return "just now"
	if age < 3600:
		var minutes: int = int(age / 60)
		return "%d min ago" % minutes
	if age < 86400:
		var hours: int = int(age / 3600)
		return "%d h ago" % hours
	var days: int = int(age / 86400)
	if days == 1:
		return "yesterday"
	return "%d days ago" % days


## Absolute stamp for the detailed load list.
func format_timestamp(saved_at_unix: int) -> String:
	if saved_at_unix <= 0:
		return "—"
	var bias_minutes: int = int(Time.get_time_zone_from_system().get("bias", 0))
	var shifted: int = saved_at_unix + bias_minutes * 60
	var date_time: Dictionary = Time.get_datetime_dict_from_unix_time(shifted)
	return "%04d-%02d-%02d %02d:%02d" % [
		int(date_time.get("year", 1970)),
		int(date_time.get("month", 1)),
		int(date_time.get("day", 1)),
		int(date_time.get("hour", 0)),
		int(date_time.get("minute", 0)),
	]


func format_play_time(play_seconds: float) -> String:
	var total_minutes: int = int(maxf(0.0, play_seconds) / 60.0)
	var hours: int = int(total_minutes / 60)
	var minutes: int = total_minutes - hours * 60
	if hours <= 0:
		return "%d min" % minutes
	return "%d h %02d min" % [hours, minutes]


func describe_state(state: String) -> String:
	match state:
		STATE_DEFEATED:
			return "Castle fallen · retry pending"
		STATE_ABANDONED:
			return "Kingdom abandoned"
		_:
			return "Kingdom in progress"
