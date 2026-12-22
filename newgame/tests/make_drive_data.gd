## Writes the recorded drive the app ships (data/rally/pack8_drive.json) from the trace tests/traces/pack8.json,
## keeping only the settings, seed, draws and inputs.
##   godot --headless --path newgame --script res://tests/make_drive_data.gd
extends SceneTree

const RulesLoad := preload("res://scripts/rules_load.gd")
const TRACE := "res://tests/traces/pack8.json"


func _initialize() -> void:
	var trace: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TRACE))
	var data := {"settings": trace["settings"], "seed": trace["seed"], "draws": trace["rng"], "inputs": trace["inputs"]}
	DirAccess.make_dir_recursive_absolute(RulesLoad.DATA.get_base_dir())
	var file := FileAccess.open(RulesLoad.DATA, FileAccess.WRITE)
	if file == null:
		push_error("cannot write " + RulesLoad.DATA)
		quit(1)
		return
	file.store_string(JSON.stringify(data, "\t", false, true) + "\n")
	quit(0)
