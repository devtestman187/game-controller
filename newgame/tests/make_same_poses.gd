## Records the fixture of test_race_party_poses_same.gd from the poses and effects as they are now.
## godot --headless --path newgame --script res://tests/make_same_poses.gd
extends SceneTree

const Same := preload("res://tests/test_race_party_poses_same.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var same := Same.new()
	same.tree = self
	var file := FileAccess.open(Same.FIXTURE, FileAccess.WRITE)
	file.store_string(JSON.stringify(await same.stretch()) + "\n")
	file.close()
	quit(0)
