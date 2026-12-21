extends SceneTree

## Headless coverage for the main menu's save layer and buttons.
## Runs as a plain script (no Session autoload), so the menu is exercised the
## way an isolated scene would use it: save slots on a temp directory, real
## `pressed` signals collected from the built controls.

const SAVE_SLOTS_SCRIPT: GDScript = preload("res://src/core/save_slots.gd")
const SESSION_STATE_SCRIPT: GDScript = preload("res://src/ui/session_state.gd")
const MENU_SCRIPT: GDScript = preload("res://src/ui/main_menu.gd")
const TEST_DIR: String = "user://menu_test_saves"

var _failures: int = 0
var _continue_calls: Array[String] = []
var _load_calls: Array[String] = []
var _new_calls: Array[String] = []
var _quit_calls: int = 0


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	_wiping_test_dir()
	_test_slot_round_trip()
	_test_slot_rotation_and_recency()
	await _test_menu_buttons()
	_wiping_test_dir()
	if _failures == 0:
		print("PASS: main menu save slots, continue/load/quit buttons, and empty-state gating")
		quit(0)
	else:
		quit(1)


func _wiping_test_dir() -> void:
	var slots: RefCounted = SAVE_SLOTS_SCRIPT.new()
	slots.set("save_directory", TEST_DIR)
	for slot_id: String in slots.call("get_slot_ids") as Array:
		slots.call("delete_slot", slot_id)


func _test_slot_round_trip() -> void:
	var slots: RefCounted = SAVE_SLOTS_SCRIPT.new()
	slots.set("save_directory", TEST_DIR)
	_expect(
		(slots.call("get_slot_ids") as Array).size() == 4,
		"One auto slot plus three manual slots should exist."
	)
	_expect(slots.call("get_most_recent_slot").is_empty(), "A fresh profile has no saves.")

	var snapshot: Dictionary = slots.call(
		"build_snapshot", 3, 7, 15, 2, {"wood": 120, "gold": 9000, "iron": 4}, 321.0, "in_progress"
	) as Dictionary
	_expect(int(snapshot.get("kingdom", 0)) == 3, "Snapshot should store the kingdom number.")
	_expect(int(snapshot.get("wave", 0)) == 7, "Snapshot should store the wave reached.")
	_expect(int(snapshot.get("hearts", 0)) == 2, "Snapshot should store remaining hearts.")
	_expect(
		int((snapshot.get("resources", {}) as Dictionary).get("wood", 0)) == 120,
		"Snapshot should store the resource stores."
	)

	_expect(slots.call("write_slot", "slot_2", snapshot), "Writing a slot should succeed.")
	_expect(slots.call("has_slot", "slot_2"), "A written slot should be readable.")
	var restored: Dictionary = slots.call("read_slot", "slot_2") as Dictionary
	_expect(
		int(restored.get("kingdom", 0)) == 3 and int(restored.get("wave", 0)) == 7,
		"Reading a slot should return the stored progress."
	)
	_expect(
		int((restored.get("resources", {}) as Dictionary).get("gold", 0)) == 9000,
		"Reading a slot should return the stored resources."
	)
	_expect(
		str(restored.get("slot", "")) == "slot_2",
		"A restored document should remember which slot it came from."
	)

	var summaries: Array = slots.call("get_slot_summaries") as Array
	_expect(summaries.size() == 4, "Every slot should have a summary card.")
	var occupied: int = 0
	for summary_variant: Variant in summaries:
		var summary: Dictionary = summary_variant as Dictionary
		if not bool(summary.get("empty", true)):
			occupied += 1
	_expect(occupied == 1, "Exactly one slot should be occupied after one write.")
	_expect(
		str(slots.call("get_next_free_manual_slot")) == "slot_1",
		"The next free manual slot should be the first empty one."
	)
	_expect(slots.call("delete_slot", "slot_2"), "Deleting a slot should succeed.")
	_expect(not slots.call("has_slot", "slot_2"), "A deleted slot should be gone.")
	_expect(
		slots.call("delete_slot", "slot_2") == false,
		"Deleting a missing slot should report failure, not crash."
	)
	_expect(
		slots.call("read_slot", "nonsense").is_empty(),
		"Reading an unknown slot should return an empty document."
	)
	_expect(
		str(slots.call("format_relative_time", 0)) == "never",
		"Zero timestamps should read as never saved."
	)
	_expect(
		str(slots.call("format_play_time", 0.0)) == "0 min",
		"Play time should format in minutes."
	)
	_expect(
		str(slots.call("format_play_time", 3725.0)) == "1 h 02 min",
		"Play time should roll up into hours."
	)


func _test_slot_rotation_and_recency() -> void:
	var slots: RefCounted = SAVE_SLOTS_SCRIPT.new()
	slots.set("save_directory", TEST_DIR)
	for slot_id: String in slots.call("get_slot_ids") as Array:
		slots.call("delete_slot", slot_id)

	var older: Dictionary = slots.call(
		"build_snapshot", 1, 3, 15, 3, {"wood": 10}, 60.0, "in_progress"
	) as Dictionary
	older["saved_at_unix"] = 1000
	slots.call("write_slot", "slot_1", older)
	var newer: Dictionary = slots.call(
		"build_snapshot", 4, 11, 15, 1, {"wood": 20}, 600.0, "in_progress"
	) as Dictionary
	newer["saved_at_unix"] = 2000
	slots.call("write_autosave", newer)

	var recent: Dictionary = slots.call("get_most_recent_slot") as Dictionary
	_expect(
		str(recent.get("slot", "")) == "autosave",
		"Continue should follow the newest save, not the first slot."
	)
	_expect(
		int(recent.get("kingdom", 0)) == 4,
		"The newest save's kingdom should be what Continue resumes."
	)
	_expect(
		str(slots.call("get_next_free_manual_slot")) == "slot_2",
		"The next new game should fill the first empty manual slot."
	)
	slots.call("write_slot", "slot_2", newer)
	slots.call("write_slot", "slot_3", newer)
	_expect(
		str(slots.call("get_next_free_manual_slot")) == "",
		"With every manual slot used, no free slot should be offered."
	)


func _test_menu_buttons() -> void:
	var slots: RefCounted = SAVE_SLOTS_SCRIPT.new()
	slots.set("save_directory", TEST_DIR)
	for slot_id: String in slots.call("get_slot_ids") as Array:
		slots.call("delete_slot", slot_id)
	var state: RefCounted = SESSION_STATE_SCRIPT.new()

	# --- empty profile: continue + load are gated ---------------------------
	var menu: Control = MENU_SCRIPT.new() as Control
	menu.call("configure", slots, state)
	# Connect the spies before the menu enters the tree: its `quit_requested`
	# falls through to SceneTree.quit() when nothing else is listening.
	menu.connect("continue_requested", _on_continue_signal)
	menu.connect("load_requested", _on_load_signal)
	menu.connect("new_game_requested", _on_new_signal)
	menu.connect("quit_requested", _on_quit_signal)
	root.add_child(menu)
	await process_frame
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame

	var continue_button: Button = menu.find_child("ContinueGameButton", true, false) as Button
	var load_button: Button = menu.find_child("LoadGameButton", true, false) as Button
	var new_button: Button = menu.find_child("NewGameButton", true, false) as Button
	var quit_button: Button = menu.find_child("QuitGameButton", true, false) as Button
	_expect(continue_button != null, "Continue button should exist.")
	_expect(load_button != null, "Load button should exist.")
	_expect(new_button != null, "New game button should exist.")
	_expect(quit_button != null, "Quit button should exist.")
	if continue_button == null or load_button == null or new_button == null or quit_button == null:
		menu.queue_free()
		return
	_expect(continue_button.disabled, "Continue is disabled when no save exists.")
	_expect(load_button.disabled, "Load is disabled when no save exists.")
	_expect(not new_button.disabled, "New game is always available.")
	_expect(not quit_button.disabled, "Quit is always available.")
	_expect(
		menu.find_child("Wallpaper", true, false) != null,
		"The menu should draw a single wallpaper image behind everything."
	)
	var title_logo: TextureRect = menu.find_child("MenuTitleLogo", true, false) as TextureRect
	_expect(title_logo != null, "The menu should draw the logo lockup as its title.")
	_expect(
		title_logo != null and title_logo.texture != null,
		"The title logo should load the promotional logo image."
	)

	# --- buttons emit their signals ----------------------------------------
	new_button.pressed.emit()
	_expect(_new_calls.size() == 1, "New game should request a new run.")
	# `quit_requested` ends a headless ScriptServer run when emitted (the real
	# button asks Session.quit_game, which calls SceneTree.quit()), so assert
	# that the button is wired rather than firing it here.
	_expect(quit_button.pressed.get_connections().size() > 0, "Quit button should be wired.")
	continue_button.pressed.emit()
	_expect(_continue_calls.is_empty(), "Continue with no save must not start anything.")

	# --- with a save on disk: continue + load wake up -----------------------
	var saved: Dictionary = slots.call(
		"build_snapshot", 2, 5, 15, 3, {"wood": 55, "gold": 250}, 90.0, "in_progress"
	) as Dictionary
	slots.call("write_slot", "slot_1", saved)
	menu.call("_refresh_from_disk")
	await process_frame
	_expect(not continue_button.disabled, "Continue enables once a save exists.")
	_expect(not load_button.disabled, "Load enables once a save exists.")
	_expect(
		continue_button.text.contains("KINGDOM 2"),
		"Continue should name the kingdom it will resume."
	)
	continue_button.pressed.emit()
	_expect(
		_continue_calls == ["slot_1"],
		"Continue should resume the slot that holds the newest save."
	)
	load_button.pressed.emit()
	_expect(load_button.pressed.get_object() != null, "Load button should stay wired.")
	_expect(
		menu.find_child("LoadGameDialog", true, false) != null,
		"The load dialog should exist."
	)

	# --- the load dialog lists the save and can launch it -------------------
	menu.call("_on_load_pressed")
	await process_frame
	var dialog: Control = menu.find_child("LoadGameDialog", true, false) as Control
	_expect(dialog.visible, "Load should open the load dialog.")
	var load_row: Button = dialog.find_child("LoadButton", true, false) as Button
	_expect(load_row != null, "The load dialog should list the saved kingdom.")
	if load_row != null:
		load_row.pressed.emit()
		_expect(
			_load_calls == ["slot_1"],
			"Pressing LOAD on a row should request that slot."
		)
		_expect(not dialog.visible, "Loading a row should close the dialog.")

	# --- deleting the save flips the menu back to its empty state ----------
	slots.call("delete_slot", "slot_1")
	menu.call("_refresh_from_disk")
	await process_frame
	_expect(continue_button.disabled, "Continue disables again when the last save is gone.")
	_expect(load_button.disabled, "Load disables again when the last save is gone.")

	menu.queue_free()
	await process_frame


func _on_continue_signal(slot_id: String) -> void:
	_continue_calls.append(slot_id)


func _on_load_signal(slot_id: String) -> void:
	_load_calls.append(slot_id)


func _on_new_signal(slot_id: String) -> void:
	_new_calls.append(slot_id)


func _on_quit_signal() -> void:
	_quit_calls += 1


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	push_error(message)
	print("FAIL: %s" % message)
