extends SceneTree

## End-to-end check of the main menu flow with real mouse clicks:
## new game -> save -> back to menu -> continue / load / quit.

const OUT_DIR: String = "/tmp/shot/"
const WINDOW_SIZE: Vector2i = Vector2i(1600, 900)

var _failures: int = 0


func _initialize() -> void:
	root.size = WINDOW_SIZE
	call_deferred("_run")


func _wait_frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(OUT_DIR + name)
	print("captured ", name)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	print("FAIL: ", message)


## Clicks a control by sending real mouse events at its centre.
func _click_control(control: Control) -> void:
	var center: Vector2 = control.get_global_rect().get_center()
	var window_point: Vector2 = root.get_screen_transform() * center
	Input.warp_mouse(window_point)
	for step: int in 2:
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = window_point
		motion.global_position = window_point
		Input.parse_input_event(motion)
		await process_frame
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = window_point
	press.global_position = window_point
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(press)
	await process_frame
	var release: InputEventMouseButton = InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = window_point
	release.global_position = window_point
	release.button_mask = 0
	Input.parse_input_event(release)
	await process_frame
	await process_frame


func _run() -> void:
	var session: Node = root.get_node_or_null("Session")
	print("session autoload: ", session)
	_expect(session != null, "Session autoload should exist.")

	# Start from a clean slate so the run is deterministic.
	if session != null:
		for slot_id: String in session.get("save_slots").call("get_slot_ids") as Array:
			session.get("save_slots").call("delete_slot", slot_id)

	change_scene_to_file("res://src/ui/main_menu.tscn")
	await _wait_frames(10)
	var menu: Control = current_scene
	_expect(menu != null and menu.name == "MainMenu", "Main menu scene should be current.")
	await _capture("menu_empty.png")

	var continue_button: Button = menu.find_child("ContinueGameButton", true, false) as Button
	var new_button: Button = menu.find_child("NewGameButton", true, false) as Button
	var load_button: Button = menu.find_child("LoadGameButton", true, false) as Button
	var quit_button: Button = menu.find_child("QuitGameButton", true, false) as Button
	_expect(continue_button != null, "Continue button should exist.")
	_expect(load_button != null, "Load button should exist.")
	_expect(quit_button != null, "Quit button should exist.")
	_expect(continue_button.disabled, "Continue should be disabled with no saves.")
	_expect(load_button.disabled, "Load should be disabled with no saves.")

	# --- NEW GAME via real click -------------------------------------------
	await _click_control(new_button)
	await _wait_frames(8)
	print("after New Game scene: ", current_scene, " path=", current_scene.scene_file_path)
	_expect(
		current_scene.scene_file_path == "res://main.tscn",
		"New Game should load the game scene."
	)

	# Play a wave so the autosave has real numbers.
	await _wait_frames(4)
	var main: Node = current_scene
	var director: Node = null
	for child: Node in main.get_node("WorldCanvas").get_children():
		if child.has_signal("wave_started") and child.has_method("get_live_enemies"):
			director = child
	_expect(director != null, "Wave director should exist in the game scene.")
	director.call("start_wave")
	await _wait_frames(6)
	main.call("_autosave")
	session.call("save_to_slot", main.call("build_save_snapshot") as Dictionary)
	await _wait_frames(2)
	print("autosave doc: ", session.get("save_slots").call("read_slot", "autosave"))
	print("slot_1 doc: ", session.get("save_slots").call("read_slot", "slot_1"))

	# --- MAIN MENU button in the HUD ---------------------------------------
	var hud: Control = main.get_node("InterfaceLayer").get_child(0) as Control
	var menu_button: Button = hud.find_child("ReturnToMainMenu", true, false) as Button
	_expect(menu_button != null, "In-game HUD should expose a Main Menu button.")
	await _click_control(menu_button)
	await _wait_frames(10)
	print("back at: ", current_scene.name, " ", current_scene.scene_file_path)
	_expect(current_scene.name == "MainMenu", "Main Menu button should return to the menu.")

	menu = current_scene
	await _wait_frames(6)
	await _capture("menu_saves.png")
	continue_button = menu.find_child("ContinueGameButton", true, false) as Button
	load_button = menu.find_child("LoadGameButton", true, false) as Button
	_expect(not continue_button.disabled, "Continue should be enabled once a save exists.")
	_expect(not load_button.disabled, "Load should be enabled once a save exists.")
	print("continue label: ", continue_button.text)

	# --- CONTINUE via real click -------------------------------------------
	await _click_control(continue_button)
	await _wait_frames(10)
	_expect(
		current_scene.scene_file_path == "res://main.tscn",
		"Continue should load the game scene."
	)
	print("continued into: ", current_scene.scene_file_path)

	# --- back to menu, then LOAD dialog ------------------------------------
	main = current_scene
	hud = main.get_node("InterfaceLayer").get_child(0) as Control
	menu_button = hud.find_child("ReturnToMainMenu", true, false) as Button
	await _click_control(menu_button)
	await _wait_frames(10)
	menu = current_scene
	await _wait_frames(4)
	load_button = menu.find_child("LoadGameButton", true, false) as Button
	await _click_control(load_button)
	await _wait_frames(6)
	var dialog: Control = menu.find_child("LoadGameDialog", true, false) as Control
	_expect(dialog != null and dialog.visible, "Load should open the load dialog.")
	await _capture("menu_load_dialog.png")
	var load_row_button: Button = dialog.find_child("LoadButton", true, false) as Button
	_expect(load_row_button != null, "Load dialog should list at least one save.")
	if load_row_button != null:
		await _click_control(load_row_button)
		await _wait_frames(10)
		_expect(
			current_scene.scene_file_path == "res://main.tscn",
			"Loading a row should enter the game scene."
		)

	# --- quit button --------------------------------------------------------
	main = current_scene
	hud = main.get_node("InterfaceLayer").get_child(0) as Control
	menu_button = hud.find_child("ReturnToMainMenu", true, false) as Button
	await _click_control(menu_button)
	await _wait_frames(10)
	menu = current_scene
	await _wait_frames(4)
	var quit_connected: bool = false
	for connection: Dictionary in menu.get_signal_connection_list("quit_requested"):
		var callable: Callable = connection.get("callable", Callable())
		if callable.get_object() == session and callable.get_method() == "quit_game":
			quit_connected = true
	print("quit hooked to Session.quit_game: ", quit_connected)
	_expect(quit_connected, "Quit button should be wired to Session.quit_game.")

	if _failures == 0:
		print("PASS: main menu new game / continue / load / quit flow")
	else:
		print("FAILURES: ", _failures)
	quit()
