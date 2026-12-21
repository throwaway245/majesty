extends RefCounted

## What the main menu needs to know about the run that was just played.
##
## `main.gd` fills this in whenever the player leaves a kingdom, and the menu
## reads it on the way back so "Continue" and the slot cards describe the world
## exactly as it was left.

var slot_id: String = ""
var kingdom: int = 1
var wave: int = 0
var wave_total: int = 15
var hearts: int = 3
var resources: Dictionary = {}
var play_seconds: float = 0.0
var state: String = "in_progress"


func snapshot() -> Dictionary:
	return {
		"kingdom": kingdom,
		"wave": wave,
		"wave_total": wave_total,
		"hearts": hearts,
		"resources": resources.duplicate(),
		"play_seconds": play_seconds,
		"state": state,
	}


func apply_document(document: Dictionary) -> void:
	if document.is_empty():
		return
	slot_id = str(document.get("slot", slot_id))
	kingdom = maxi(1, int(document.get("kingdom", kingdom)))
	wave = maxi(0, int(document.get("wave", wave)))
	wave_total = maxi(1, int(document.get("wave_total", wave_total)))
	hearts = clampi(int(document.get("hearts", hearts)), 0, 3)
	resources = (document.get("resources", {}) as Dictionary).duplicate()
	play_seconds = float(document.get("play_seconds", play_seconds))
	state = str(document.get("state", state))


func is_fresh() -> bool:
	return slot_id.is_empty()
