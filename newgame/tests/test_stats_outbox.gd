## The outbox of finished party records: what is kept, how many, and when it is emptied. Nothing is sent here.
extends "res://tests/case.gd"

const Outbox := preload("res://scripts/stats/outbox.gd")

var _answer := true


## Asked of the runner when first used, never empty: an empty folder name would mean the whole project.
var FOLDER: String:
	get:
		return RunFolder.path.path_join("stats_outbox_test")


func _fresh_files() -> void:
	# Nothing is removed outside this run's own folder.
	if not RunFolder.may_remove(FOLDER):
		check(false, "not a run folder: '%s'" % FOLDER)
		return
	if DirAccess.dir_exists_absolute(FOLDER):
		for file in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))
		DirAccess.remove_absolute(FOLDER)


func _said_yes() -> bool:
	return _answer


func _new_box() -> Outbox:
	_answer = true
	var box := Outbox.new()
	box.folder = FOLDER
	box.allowed = _said_yes
	return box


## A finished record as the recorder hands it over: two players, only the first sharing.
func _record(id: String) -> Dictionary:
	return {
		"id": id,
		"game": "rally",
		"timeS": 30,
		"players": [
			{"player": 1, "share": true, "points": 4},
			{"player": 2, "share": false, "points": 9},
		],
		"rounds": [],
	}


func _names(box: Outbox) -> PackedStringArray:
	var names := PackedStringArray()
	for path in box.pending():
		names.append(path.get_file())
	return names


func test_no_answer_yet_keeps_nothing_and_makes_no_folder() -> void:
	_fresh_files()
	var box := _new_box()
	box.allowed = Callable()
	box.add(_record("a1"), true)
	eq(box.pending().size(), 0, "no answer yet: nothing kept")
	check(not DirAccess.dir_exists_absolute(FOLDER), "no answer yet: the folder does not come to exist")


func test_a_no_keeps_nothing_and_makes_no_folder() -> void:
	_fresh_files()
	var box := _new_box()
	_answer = false
	box.add(_record("a1"), true)
	eq(box.pending().size(), 0, "a no: nothing kept")
	check(not DirAccess.dir_exists_absolute(FOLDER), "a no: the folder does not come to exist")


func test_a_party_that_began_without_a_yes_is_not_kept() -> void:
	_fresh_files()
	var box := _new_box()
	box.add(_record("a1"), false)
	box.add(_record("a2"), 1)
	eq(box.pending().size(), 0, "only exactly true at the start counts")


func test_a_yes_keeps_the_shared_part_as_one_json_file_named_by_the_id() -> void:
	_fresh_files()
	var box := _new_box()
	box.add(_record("a1"), true)
	eq(_names(box), PackedStringArray(["a1.json"]), "one file named by the id")
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER.path_join("a1.json")))
	var players: Array = kept["players"]
	eq(players.size(), 1, "only the player who shares is kept")
	# JSON reads every number back as a float.
	eq(players[0]["player"], 1.0, "player 1 is the one kept")
	eq(players[0]["points"], 4.0, "the kept player's own numbers")
	eq(kept["timeS"], 30.0, "a round keeps its totals")


func test_a_record_over_60000_bytes_after_the_trim_is_not_kept() -> void:
	_fresh_files()
	var box := _new_box()
	var roomy := _record("a1")
	roomy["pad"] = "".lpad(55000, "x")
	box.add(roomy, true)
	var too_big := _record("a2")
	too_big["pad"] = "".lpad(65000, "x")
	box.add(too_big, true)
	eq(_names(box), PackedStringArray(["a1.json"]), "the 55000-byte record is kept, the 65000-byte one is not")


func test_an_id_is_kept_only_when_it_is_1_to_40_plain_characters() -> void:
	var cases := {
		"": false,
		"a b": false,
		"a.b": false,
		"../x": false,
		"caf\u00e9": false,
		"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNO": false,
		"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMN": true,
		"Ab_9-z": true,
	}
	for id: String in cases:
		_fresh_files()
		var box := _new_box()
		box.add(_record(id), true)
		eq(box.pending().size(), 1 if cases[id] else 0, "id '%s' kept" % id)


func test_only_the_newest_fifty_are_kept_and_the_oldest_go() -> void:
	_fresh_files()
	var box := _new_box()
	for i in range(1, 52):
		box.add(_record("r%d" % i), true)
	eq(box.pending().size(), 50, "50 kept")
	eq(_names(box)[0], "r2.json", "r1 was the oldest and is gone")
	eq(_names(box)[49], "r51.json", "the newest is last")
	check(not FileAccess.file_exists(FOLDER.path_join("r1.json")), "r1's file is removed")


func test_a_no_in_the_middle_empties_the_box_and_a_later_yes_starts_again() -> void:
	_fresh_files()
	var box := _new_box()
	box.add(_record("m1"), true)
	box.add(_record("m2"), true)
	eq(box.pending().size(), 2, "two kept before the no")
	_answer = false
	box.add(_record("m3"), true)
	eq(box.pending().size(), 0, "a no empties the box")
	check(not FileAccess.file_exists(FOLDER.path_join("m1.json")), "m1 is gone after the no")
	_answer = true
	box.add(_record("m4"), true)
	eq(_names(box), PackedStringArray(["m4.json"]), "after a yes only the new record")


func test_remove_takes_one_record_of_this_folder_and_nothing_else() -> void:
	_fresh_files()
	var box := _new_box()
	box.add(_record("k1"), true)
	box.add(_record("k2"), true)
	var outside := RunFolder.path.path_join("outside_outbox.txt")
	var note := FileAccess.open(outside, FileAccess.WRITE)
	note.store_string("keep")
	note.close()
	box.remove(outside)
	check(FileAccess.file_exists(outside), "a file outside the folder stays")
	box.remove(FOLDER.path_join("k1.json"))
	eq(_names(box), PackedStringArray(["k2.json"]), "only the removed record is gone")


func test_only_a_folder_of_ours_may_be_used() -> void:
	eq(Outbox.may_use(""), false, "an empty name is refused")
	eq(Outbox.may_use("res://"), false, "the project root is refused")
	eq(Outbox.may_use("res://scripts"), false, "a folder of the project is refused")
	eq(Outbox.may_use("user://"), false, "the user root is refused")
	eq(Outbox.may_use("user://stats/out"), true, "the game's folder is allowed")
	eq(Outbox.may_use(FOLDER), true, "a test run's folder is allowed")
