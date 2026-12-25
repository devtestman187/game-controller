## Ten races are raced the same as the recording (rally/ten_races.gd), step by step, so that work that makes the rules,
## the computer drivers, the ranking or the phones' places cheaper is seen to change nothing. Each race is also asked to
## have in it what it is there to guard.
extends "res://tests/rally/rally_case.gd"

const TenRaces := preload("res://tests/rally/ten_races.gd")


func test_five_races_as_the_game_runs_them_are_raced_the_same() -> void:
	var seen: Dictionary = {}
	var tracks: Dictionary = {}
	for index in TenRaces.SESSIONS.size():
		var got := _compare(index)
		var name := TenRaces.names()[index]
		check(got["lines"], "%s: computer drivers keep their lines" % name)
		# One player races three computer cars; two or more race each other alone.
		var players: int = TenRaces.SESSIONS[index][2]
		eq(int(got["cars"]), 4 if players == 1 else players, "%s: cars" % name)
		tracks[got["track"]] = true
		_add(seen, got["seen"])
	eq(tracks.size(), 2, "loop_a and loop_b")
	_has(seen, ["BUMP", "WALL_BUMP", "wall_hits", "grass_steps", "TAKEOFF", "LANDING", "slowed_steps",
			"last_call_steps", "finished", "taken_over", "stand_in_steps", "given_back"])


func test_four_races_of_eight_cars_are_raced_the_same() -> void:
	var seen: Dictionary = {}
	var tracks: Dictionary = {}
	var with_hazards: Dictionary = {}
	for index in range(TenRaces.SESSIONS.size(), TenRaces.SESSIONS.size() + TenRaces.FIELDS.size()):
		var got := _compare(index)
		var name := TenRaces.names()[index]
		check(got["lines"], "%s: computer drivers keep their lines" % name)
		eq(int(got["cars"]), 8, "%s: cars" % name)
		tracks[got["track"]] = true
		_add(seen, got["seen"])
		if got["hazards"]:
			_add(with_hazards, got["seen"])
	eq(tracks.size(), 2, "loop_a and loop_b")
	_has(seen, ["BUMP", "WALL_BUMP", "wall_hits", "grass_steps", "TAKEOFF", "LANDING", "last_call_steps",
			"finished"])
	_has(with_hazards, ["slowed_steps"])


# Level by the rules: unfinished cars at one distance stand by seat; finished on one step with the same bolts, the
# race's tie winner is ahead, and with none the lower seat.
func test_two_level_finishes_are_decided_by_the_tie_winner_and_the_seat() -> void:
	var got := _compare(TenRaces.names().size() - 1)
	var apart: Array = got["distances"]
	eq(apart[0], apart[1], "the front pair stands level")
	eq(apart[2], apart[3], "the back pair stands level")
	eq(got["level"], ["c0", "c1", "c2", "c3"] as Array[String], "level and unfinished: by seat")
	var finishes: Dictionary = got["finishes"]
	eq(finishes["c0"], finishes["c1"], "front pair: finished tick and bolts")
	eq(finishes["c2"], finishes["c3"], "back pair: finished tick and bolts")
	eq(got["order"], ["c1", "c0", "c2", "c3"] as Array[String], "c1 wins its tie, seat 2 before seat 3")
	eq(int(got["seen"]["finished"]), 4, "cars finished")


func _compare(index: int) -> Dictionary:
	var text := FileAccess.get_file_as_string(TenRaces.FIXTURE_PATH)
	var file: Dictionary = JSON.parse_string(text)
	var races: Array = file["races"]
	eq(races.size(), 10, "races recorded")
	var name := TenRaces.names()[index]
	var want: Dictionary = races[index]
	eq(str(want["name"]), name, "race %d" % index)
	var got := TenRaces.record(index)
	check(got["over"], "%s: the race ends" % name)
	var hashes: Array = got["hashes"]
	var wanted: Array = want["hashes"]
	var first := -1
	for second in mini(hashes.size(), wanted.size()):
		if hashes[second] != wanted[second]:
			first = second
			break
	eq(first, -1, "%s: first second that differs" % name)
	eq(hashes.size(), wanted.size(), "%s: seconds raced" % name)
	return got


static func _add(total: Dictionary, one: Dictionary) -> void:
	for what: String in one:
		total[what] = int(total.get(what, 0)) + int(one[what])


func _has(seen: Dictionary, wanted: Array[String]) -> void:
	for what in wanted:
		check(int(seen.get(what, 0)) > 0, "the races have no %s" % what)
