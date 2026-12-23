## The rules give the same race as before they were made faster: the recorded minute on loop_b, bit for bit.
extends "res://tests/rally/rally_case.gd"

const SameRace := preload("res://tests/rally/same_race.gd")


func test_a_recorded_minute_with_bumps_and_ramps_is_raced_the_same() -> void:
	var file := FileAccess.get_file_as_string(SameRace.FIXTURE_PATH)
	var want: Dictionary = JSON.parse_string(file)
	var got := SameRace.record()
	var hashes: Array = got["hashes"]
	var wanted: Array = want["hashes"]
	eq(wanted.size(), 60, "seconds recorded")
	eq(hashes.size(), wanted.size(), "seconds raced")
	var first := -1
	for second in mini(hashes.size(), wanted.size()):
		if hashes[second] != wanted[second]:
			first = second
			break
	eq(first, -1, "first second that differs")
	var events: Dictionary = got["events"]
	var recorded: Dictionary = want["events"]
	eq(events.size(), recorded.size(), "kinds of event")
	for kind: String in recorded:
		eq(int(events.get(kind, 0)), int(recorded[kind]), kind)
	# Without these the minute would prove little about the code it guards.
	for kind: String in ["BUMP", "TAKEOFF", "LANDING", "WALL_BUMP"]:
		check(int(events.get(kind, 0)) > 0, "the minute has no %s" % kind)
	var right: int = got["right_of_16"]
	check(right > 0, "no car was ever right of x 16")
