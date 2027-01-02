## What may be sent of a party's record: only what a player said yes to. The cases are those of
## packages/metrics/test/uploadable*.dart in the new record's form, and leads, gapS, fun and odd answers.
extends "res://tests/case.gd"

const SharedPart := preload("res://scripts/stats/shared_part.gd")


func _player(number: int, share: Variant) -> Dictionary:
	var player := {"player": number, "install": "install%d" % number, "fun": 3}
	if share != null:
		player["share"] = share
	return player


func _round(numbers: Array, extra := {}) -> Dictionary:
	var each: Array = []
	for number: int in numbers:
		each.append({"player": number, "place": number})
	var held := {"game": "rally", "timeS": 10.5, "players": numbers.size(), "each": each}
	held.merge(extra)
	return held


func _record(players: Array, rounds: Array) -> Dictionary:
	return {"schema": 2, "id": "x", "durationS": 20, "host": {"type": "tv"}, "players": players, "rounds": rounds}


func _installs(copy: Dictionary) -> Array:
	var found: Array = []
	for player: Dictionary in copy.get("players", []):
		found.append(player.get("install"))
	return found


func _only_round(copy: Dictionary) -> Dictionary:
	var rounds: Array = copy.get("rounds", [])
	eq(rounds.size(), 1, "one round")
	return rounds[0] if not rounds.is_empty() else {}


func test_a_yes_stays_and_a_silent_player_goes_with_the_win() -> void:
	var record := _record([_player(1, true), _player(2, null)], [_round([1, 2], {"winner": 2})])
	var copy := SharedPart.of(record)
	eq(_installs(copy), ["install1"], "players")
	eq(_only_round(copy), {"game": "rally", "timeS": 10.5, "players": 2, "each": [{"player": 1, "place": 1}]}, "round")
	eq(copy.get("id"), "x", "id stays")
	eq(copy.get("durationS"), 20, "duration stays")
	eq(copy.get("host"), {"type": "tv"}, "host stays")


func test_the_record_handed_in_is_not_changed() -> void:
	var record := _record([_player(1, true), _player(2, false)], [_round([1, 2], {"winner": 2, "leads": 1})])
	var before := record.duplicate(true)
	var copy := SharedPart.of(record)
	eq(record, before, "input")
	var players: Array = copy.get("players", [])
	if not players.is_empty():
		players[0]["install"] = "changed"
	eq(record, before, "the copy is not shared with the input")


func test_a_winning_side_with_one_yes_keeps_no_winners() -> void:
	var record := _record([_player(1, true), _player(2, false), _player(3, true)],
		[_round([1, 2, 3], {"winner": 1, "winners": [1, 2]})])
	var round_copy := _only_round(SharedPart.of(record))
	eq(round_copy.get("winner"), 1, "the sharing winner stays")
	eq(round_copy.has("winners"), false, "winners")
	eq(round_copy.get("players"), 3, "three took part")


func test_winners_stay_while_two_of_them_share() -> void:
	var record := _record([_player(1, true), _player(2, true), _player(3, false)],
		[_round([1, 2, 3], {"winners": [1, 2, 3]})])
	eq(_only_round(SharedPart.of(record)).get("winners"), [1, 2], "the two sharing members")


func test_a_host_device_player_marked_by_the_recorder_stays() -> void:
	var player := _player(1, true)
	player["local"] = true
	eq(_installs(SharedPart.of(_record([player], []))), ["install1"], "players")


func test_a_local_player_without_an_answer_is_not_counted_as_yes() -> void:
	var player := _player(1, null)
	player["local"] = true
	eq(_installs(SharedPart.of(_record([player], []))), [], "players")


func test_a_record_with_no_answers_sends_no_player_and_no_winner() -> void:
	var record := _record([_player(1, null), _player(2, null)],
		[_round([1, 2], {"winner": 1, "winners": [1, 2]})])
	var copy := SharedPart.of(record)
	eq(copy.get("players"), [], "players")
	eq(_only_round(copy), {"game": "rally", "timeS": 10.5, "players": 2}, "only totals")


func test_only_exactly_true_is_a_yes() -> void:
	for answer: Variant in [false, "true", "yes", 1, 1.0, {}, [true]]:
		var copy := SharedPart.of(_record([_player(1, answer)], [_round([1], {"winner": 1})]))
		eq(copy.get("players"), [], "players for %s" % str(answer))
		eq(_only_round(copy).has("winner"), false, "winner for %s" % str(answer))


func test_everybody_sharing_keeps_the_whole_round() -> void:
	var extra := {"winner": 1, "leads": 2, "gapS": 1.25, "frames": {"drawn": 300, "late": 3, "worstMs": 41},
		"skipped": false}
	var record := _record([_player(1, true), _player(2, true)], [_round([1, 2], extra)])
	var round_copy := _only_round(SharedPart.of(record))
	eq(round_copy, _round([1, 2], extra), "round")


func test_leads_and_gap_go_when_one_player_refuses() -> void:
	var record := _record([_player(1, true), _player(2, true), _player(3, false)],
		[_round([1, 2, 3], {"leads": 2, "gapS": 1.25, "winner": 1})])
	var round_copy := _only_round(SharedPart.of(record))
	eq(round_copy.has("leads"), false, "leads")
	eq(round_copy.has("gapS"), false, "gapS")
	eq(round_copy.get("winner"), 1, "the sharing winner stays")
	eq(round_copy.get("each"), [{"player": 1, "place": 1}, {"player": 2, "place": 2}], "each")


## More played than have an entry: somebody unknown took part, so nothing about all of them goes.
func test_a_round_that_does_not_name_every_player_keeps_only_totals() -> void:
	var held := _round([1], {"leads": 2, "gapS": 1.0})
	held["players"] = 2
	var round_copy := _only_round(SharedPart.of(_record([_player(1, true), _player(2, true)], [held])))
	eq(round_copy.has("leads"), false, "leads")
	eq(round_copy.has("gapS"), false, "gapS")


func test_two_answers_for_one_number_count_as_no() -> void:
	var record := _record([_player(1, true), _player(1, false)], [_round([1], {"winner": 1})])
	var copy := SharedPart.of(record)
	eq(_only_round(copy).has("winner"), false, "winner")
	eq(_only_round(copy).has("each"), false, "each")


## A record read back from a file holds every number as a float.
func test_numbers_read_from_a_file_still_match() -> void:
	var record := _record([_player(1, true), _player(2, true)], [_round([1, 2], {"winner": 2, "leads": 1})])
	var read: Dictionary = JSON.parse_string(JSON.stringify(record))
	var round_copy := _only_round(SharedPart.of(read))
	eq(round_copy.get("winner"), 2.0, "winner")
	eq(round_copy.get("leads"), 1.0, "leads")
	var each: Array = round_copy.get("each", [])
	eq(each.size(), 2, "each")


func test_a_sharing_player_keeps_the_fun_answer() -> void:
	var copy := SharedPart.of(_record([_player(1, true)], []))
	eq(copy.get("players"), [{"player": 1, "install": "install1", "share": true, "fun": 3}], "players")


func test_a_sharing_player_keeps_join_and_errors_and_a_refusing_one_has_none() -> void:
	var yes := _player(1, true)
	yes["join"] = {"tries": 2, "tookS": 4.5, "failed": {"late": 1}}
	yes["errors"] = 1
	var no := _player(2, false)
	no["join"] = {"tries": 1, "tookS": 2, "failed": {"late": 1}}
	no["errors"] = 3
	var copy := SharedPart.of(_record([yes, no], []))
	eq(copy.get("players"), [{"player": 1, "install": "install1", "share": true, "fun": 3,
		"join": {"tries": 2, "tookS": 4.5, "failed": {"late": 1}}, "errors": 1}], "only the sharing player is left")


func test_the_host_pages_scenes_start_and_errors_stay() -> void:
	var record := _record([_player(1, true), _player(2, false)], [])
	record["pages"] = {"lobby": 12}
	record["scenes"] = {"podium": {"shown": 1, "skipped": 0}}
	record["start"] = {"loadS": 3, "firstGameS": 40}
	record["errors"] = 2
	var copy := SharedPart.of(record)
	eq(copy.get("pages"), {"lobby": 12}, "pages")
	eq(copy.get("scenes"), {"podium": {"shown": 1, "skipped": 0}}, "scenes")
	eq(copy.get("start"), {"loadS": 3, "firstGameS": 40}, "start")
	eq(copy.get("errors"), 2, "the host's errors")


func test_damaged_lists_give_nothing() -> void:
	var copy := SharedPart.of({"id": "x", "players": "all", "rounds": [3, "r", null]})
	eq(copy.get("players"), [], "players")
	eq(copy.get("rounds"), [], "rounds")
