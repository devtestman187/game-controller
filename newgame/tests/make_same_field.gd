## Writes the recording test_rally_same_field.gd compares with. Run it on the rules whose races are to be kept:
## godot --headless --path newgame --script res://tests/make_same_field.gd
extends SceneTree

const FieldRace := preload("res://tests/rally/field_race.gd")


func _initialize() -> void:
	var races: Array[Dictionary] = []
	for index in FieldRace.RACES.size():
		var race := FieldRace.record(index)
		print("MADE %s: %d steps, %d laps, %s" % [FieldRace.RACES[index], race["steps"], race["laps"], race["events"]])
		races.append(race)
	var file := FileAccess.open(FieldRace.FIXTURE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"races": races}, "\t") + "\n")
	file.close()
	quit()
