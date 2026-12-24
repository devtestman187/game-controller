## Records the messages that test_join_race_sent.gd compares with. Run it only on a host known to send them right:
##   godot --headless --path newgame --script res://tests/make_race_messages.gd
extends SceneTree

const RaceMessages := preload("res://tests/traces/race_messages.gd")


func _initialize() -> void:
	var lines := RaceMessages.record()
	var file := FileAccess.open(RaceMessages.PATH, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("RACE_MESSAGES recorded %d lines" % lines.size())
	quit()
