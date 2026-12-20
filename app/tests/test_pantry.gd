extends SceneTree


const PANTRY_SCRIPT: GDScript = preload("res://src/domain/pantry.gd")


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var pantry: Pantry = PANTRY_SCRIPT.new() as Pantry
	if pantry == null:
		push_error("Pantry script failed to instantiate as Pantry.")
		quit(1)
		return

	pantry.intake(&"wood", 1)
	print("PASS: pantry intake placeholder is callable")
	quit(0)
