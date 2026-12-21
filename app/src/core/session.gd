extends Node

## Process-wide session service (autoloaded as `Session`).
##
## Owns the save slots, remembers which kingdom is being played, and is the
## only place that swaps between the main menu and the game scene. The menu
## never touches `main.tscn` directly and `main.gd` never touches files.

const MAIN_SCENE_PATH: String = "res://main.tscn"
const MENU_SCENE_PATH: String = "res://src/ui/main_menu.tscn"
const SAVE_SLOTS_SCRIPT: GDScript = preload("res://src/core/save_slots.gd")
const SESSION_STATE_SCRIPT: GDScript = preload("res://src/ui/session_state.gd")
const KINGDOM_TRANSITION_WAVES: int = 15

var save_slots: RefCounted
var run_state: RefCounted
## Save document the game scene should restore on its next `_ready`, or {}.
var pending_document: Dictionary = {}
## Slot the active run writes to ("slot_1".."slot_3", or the auto slot).
var active_slot_id: String = ""
var _run_clock: float = 0.0
var _scene_change_in_flight: bool = false
var _pending_scene_path: String = ""


func _ready() -> void:
	save_slots = SAVE_SLOTS_SCRIPT.new()
	run_state = SESSION_STATE_SCRIPT.new()


func _process(delta: float) -> void:
	var current: Node = get_tree().current_scene
	# A queued scene change is done once the new scene is actually current.
	if _scene_change_in_flight and _pending_scene_path != "":
		if current != null and current.scene_file_path == _pending_scene_path:
			_scene_change_in_flight = false
			_pending_scene_path = ""
	# The run clock only advances while the game scene is the current scene.
	if current != null and current.scene_file_path == MAIN_SCENE_PATH:
		_run_clock += delta
		run_state.play_seconds = _run_clock


# --------------------------------------------------------------------------
# Menu commands
# --------------------------------------------------------------------------

func start_new_game() -> void:
	pending_document = {}
	active_slot_id = str(save_slots.call("get_next_free_manual_slot"))
	if active_slot_id.is_empty():
		active_slot_id = "slot_1"
	_run_clock = 0.0
	run_state.apply_document({})
	run_state.slot_id = active_slot_id
	run_state.kingdom = 1
	run_state.wave = 0
	run_state.wave_total = KINGDOM_TRANSITION_WAVES
	run_state.hearts = 3
	run_state.resources = {}
	run_state.state = "in_progress"
	_enter_game()


func continue_game() -> bool:
	var most_recent: Dictionary = save_slots.call("get_most_recent_slot") as Dictionary
	if most_recent.is_empty():
		return false
	return load_game(str(most_recent.get("slot", "")))


func load_game(slot_id: String) -> bool:
	var document: Dictionary = save_slots.call("read_slot", slot_id) as Dictionary
	if document.is_empty():
		return false
	pending_document = document.duplicate(true)
	active_slot_id = slot_id
	run_state.apply_document(document)
	_run_clock = float(document.get("play_seconds", 0.0))
	_enter_game()
	return true


func open_main_menu() -> void:
	_change_scene(MENU_SCENE_PATH)


func quit_game() -> void:
	get_tree().quit()


# --------------------------------------------------------------------------
# Gameplay integration
# --------------------------------------------------------------------------

## Called by the game scene whenever the world changes in a save-worthy way.
func record_run(snapshot: Dictionary) -> void:
	run_state.apply_document(snapshot)
	run_state.play_seconds = _run_clock


func autosave(snapshot: Dictionary) -> void:
	var document: Dictionary = save_slots.call("build_snapshot",
		int(snapshot.get("kingdom", 1)),
		int(snapshot.get("wave", 0)),
		int(snapshot.get("wave_total", KINGDOM_TRANSITION_WAVES)),
		int(snapshot.get("hearts", 3)),
		snapshot.get("resources", {}) as Dictionary,
		_run_clock,
		str(snapshot.get("state", "in_progress"))
	) as Dictionary
	save_slots.call("write_autosave", document)
	run_state.apply_document(document)
	run_state.slot_id = str(save_slots.get("AUTOSAVE_SLOT_ID"))


## Writes the run into its assigned manual slot (creating one if the run has
## been going since before the menu existed).
func save_to_slot(snapshot: Dictionary) -> String:
	var slot_id: String = active_slot_id
	if slot_id.is_empty() or slot_id == str(save_slots.get("AUTOSAVE_SLOT_ID")):
		slot_id = str(save_slots.call("get_next_free_manual_slot"))
	if slot_id.is_empty():
		slot_id = "slot_1"
	var document: Dictionary = save_slots.call("build_snapshot",
		int(snapshot.get("kingdom", 1)),
		int(snapshot.get("wave", 0)),
		int(snapshot.get("wave_total", KINGDOM_TRANSITION_WAVES)),
		int(snapshot.get("hearts", 3)),
		snapshot.get("resources", {}) as Dictionary,
		_run_clock,
		str(snapshot.get("state", "in_progress"))
	) as Dictionary
	if not bool(save_slots.call("write_slot", slot_id, document)):
		return ""
	active_slot_id = slot_id
	run_state.apply_document(document)
	run_state.slot_id = slot_id
	return slot_id


## Stores progress and drops back to the menu.
func leave_to_menu(snapshot: Dictionary) -> void:
	record_run(snapshot)
	if not snapshot.is_empty():
		autosave(snapshot)
		save_to_slot(snapshot)
	open_main_menu()


func take_pending_document() -> Dictionary:
	var document: Dictionary = pending_document.duplicate(true)
	pending_document = {}
	return document


func _enter_game() -> void:
	_change_scene(MAIN_SCENE_PATH)


func _change_scene(scene_path: String) -> void:
	if _scene_change_in_flight:
		return
	var current: Node = get_tree().current_scene
	if current != null and current.scene_file_path == scene_path:
		# Already there; nothing to swap.
		return
	_scene_change_in_flight = true
	_pending_scene_path = scene_path
	get_tree().change_scene_to_file.call_deferred(scene_path)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# Best-effort save when the window is closed mid-run.
		var current: Node = get_tree().current_scene
		if current != null and current.has_method("build_save_snapshot"):
			autosave(current.call("build_save_snapshot") as Dictionary)
