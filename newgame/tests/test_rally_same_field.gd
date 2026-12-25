## Whole races of 4 and of 8 cars are raced the same as the recording, every number of every car and every event.
extends "res://tests/rally/rally_case.gd"

const FieldRace := preload("res://tests/rally/field_race.gd")


func test_whole_races_of_4_cars_are_raced_the_same() -> void:
	_compare(4)


func test_whole_races_of_8_cars_are_raced_the_same() -> void:
	_compare(8)


func _compare(cars: int) -> void:
	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FieldRace.FIXTURE_PATH))
	var races: Array = want["races"]
	eq(races.size(), FieldRace.RACES.size(), "races recorded")
	var seen: Dictionary = {}
	for index in FieldRace.RACES.size():
		if FieldRace.RACES[index][1] != cars:
			continue
		var name := str(FieldRace.RACES[index])
		var got := FieldRace.record(index)
		var hashes: Array = got["hashes"]
		var wanted: Array = races[index]["hashes"]
		eq(hashes.size(), wanted.size(), "%s: seconds raced" % name)
		var first := -1
		for second in mini(hashes.size(), wanted.size()):
			if hashes[second] != wanted[second]:
				first = second
				break
		eq(first, -1, "%s: first second that differs" % name)
		eq(int(got["laps"]), int(races[index]["laps"]), "%s: laps" % name)
		for kind: String in got["events"]:
			seen[kind] = true
	# Without these the races would prove little about the code they guard.
	for kind: String in ["BUMP", "TAKEOFF", "LANDING", "WALL_BUMP", "PAD_BOOST"]:
		check(seen.has(kind), "the races have no %s" % kind)
