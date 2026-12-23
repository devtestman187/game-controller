## Records the fixture of test_race_cars_jumps.gd from the cars as they are now.
## godot --headless --path newgame --script res://tests/make_cars_jumps.gd
extends SceneTree

const Jumps := preload("res://tests/test_race_cars_jumps.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var jumps := Jumps.new()
	jumps.tree = self
	var out: Dictionary = await jumps.stretch()
	var file := FileAccess.open(Jumps.FIXTURE, FileAccess.WRITE)
	file.store_string(JSON.stringify(out) + "\n")
	file.close()
	var numbers: Array = out["numbers"]
	print("airborne car pictures %d, numbers %d" % [out["airborne"], numbers.size()])
	quit(0)
