## Records the messages that test_join_race_places.gd compares with. Run it only on a host known to send them right:
##   godot --headless --path newgame --script res://tests/make_place_messages.gd
extends SceneTree

const PlaceMessages := preload("res://tests/traces/place_messages.gd")


func _initialize() -> void:
	var lines := PlaceMessages.record()
	var file := FileAccess.open(PlaceMessages.PATH, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("PLACE_MESSAGES recorded %d lines" % lines.size())
	quit()
