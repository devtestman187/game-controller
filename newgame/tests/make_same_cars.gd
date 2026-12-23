## Records the fixture of test_race_cars_same.gd from the cars as they are now.
## godot --headless --path newgame --script res://tests/make_same_cars.gd
extends SceneTree

const Same := preload("res://tests/test_race_cars_same.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var same := Same.new()
	same.tree = self
	var file := FileAccess.open(Same.FIXTURE, FileAccess.WRITE)
	file.store_string(JSON.stringify(await same.stretches()) + "\n")
	file.close()
	quit(0)
