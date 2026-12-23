## Records the minute that test_rally_same_race.gd compares with. Run it only on rules known to be right:
##   godot --headless --path newgame --script res://tests/make_same_race.gd
extends SceneTree

const SameRace := preload("res://tests/rally/same_race.gd")


func _initialize() -> void:
	var made := SameRace.record()
	var file := FileAccess.open(SameRace.FIXTURE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(made, "\t") + "\n")
	file.close()
	var hashes: Array = made["hashes"]
	print("SAME_RACE recorded %d seconds, events %s, right of x 16 %d steps" % [
			hashes.size(), made["events"], made["right_of_16"]])
	quit()
