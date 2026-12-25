## Writes the recording test_rally_ten_races.gd compares with. Run it on the rules whose races are to be kept:
## godot --headless --path newgame --script res://tests/make_ten_races.gd
extends SceneTree

const TenRaces := preload("res://tests/rally/ten_races.gd")


func _initialize() -> void:
	var races: Array[Dictionary] = []
	var names := TenRaces.names()
	for index in names.size():
		var race := TenRaces.record(index)
		print("MADE %s: %d steps, over %s, %s" % [names[index], race["steps"], race["over"], race["seen"]])
		if index == names.size() - 1:
			print("TIE level %s order %s finishes %s distances %s" % [race["level"], race["order"],
					race["finishes"], race["distances"]])
		races.append({"name": names[index], "hashes": race["hashes"]})
	var file := FileAccess.open(TenRaces.FIXTURE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"races": races}, "\t") + "\n")
	file.close()
	quit()
