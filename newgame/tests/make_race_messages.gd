## Records the messages that test_join_race_sent.gd compares with. Run it only on a host known to send them right:
##   godot --headless --path newgame --script res://tests/make_race_messages.gd
extends SceneTree

const RaceMessages := preload("res://tests/traces/race_messages.gd")


func _initialize() -> void:
	_write(RaceMessages.PATH, RaceMessages.record())
	_write(RaceMessages.PAUSE_PATH, RaceMessages.record_with_a_pause())
	quit()


func _write(path: String, lines: PackedStringArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("RACE_MESSAGES recorded %d lines in %s" % [lines.size(), path])
