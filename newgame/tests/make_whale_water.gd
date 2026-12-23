## Records the fixture of test_race_whale_same.gd from the whale as it is now.
## godot --headless --path newgame --script res://tests/make_whale_water.gd
extends SceneTree

const Same := preload("res://tests/test_race_whale_same.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var same := Same.new()
	same.tree = self
	var file := FileAccess.open(Same.FIXTURE, FileAccess.WRITE)
	file.store_string(JSON.stringify(await same.moments()) + "\n")
	file.close()
	quit(0)
