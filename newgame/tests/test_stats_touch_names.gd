## A record's touch counts carry the names the report reads (docs/play-stats.md, stat_list.gd), times in whole
## milliseconds. The counter and the wire keep their short keys; the record's player entries are converted.
extends "res://tests/case.gd"

const Players := preload("res://scripts/stats/record_players.gd")
const StatList := preload("res://scripts/stats/stat_list.gd")
const PartyResult := preload("res://scripts/party/party_result.gd")

const SHORT: Array[String] = ["t", "pr", "hs", "hm", "em", "nm", "so", "rp", "ss", "se", "ps"]


## One phone player's counts in both games, as the host holds them. Seconds, two decimals.
func _handed() -> Dictionary:
	return {"share": true, "touch": {
		"rally": {"t": 3, "pr": {"left": 2}, "hs": {"left": 1.25}, "hm": {"left": 0.75}, "em": {"3,0": 1},
			"nm": {"right": 1}, "so": {"left": 1}, "rp": {"empty": 1}, "ss": 0.4, "se": 0.1, "ps": 40.0},
		"shape": {"t": 2, "pr": {"grab": 2}, "hs": {"grab": 0.57}, "hm": {"grab": 0.29}, "em": {}, "nm": {},
			"so": {}, "rp": {}, "ss": 2.01, "se": 0.0, "ps": 12.34},
	}}


func _record_touch(handed: Dictionary) -> Dictionary:
	var players := Players.new()
	players.state = {"1": {"connected_ms": 1000, "drops": 0, "here": true, "left_ms": -1, "look": {}}}
	var given: Dictionary[int, Dictionary] = {1: handed}
	var entry: Dictionary = players.entries(given, false, true, {})[0]
	return entry["touch"]


# 1.25 s = 1250 ms, 0.75 s = 750 ms, 0.4 s = 400 ms, 0.1 s = 100 ms, 40 s = 40000 ms.
func test_rally_counts_carry_the_documented_names_in_milliseconds() -> void:
	var touch := _record_touch(_handed())
	eq(touch.get("rally"), {"touches": 3, "activeMs": 40000, "presses": {"left": 2}, "pressMs": {"left": 1250},
		"pressMaxMs": {"left": 750}, "empty": {"3,0": 1}, "near": {"right": 1}, "slide": {"left": 1},
		"rapid": {"empty": 1}, "sticks": {"touchMs": 400, "fullMs": 100}}, "rally")


# 0.57 s = 570 ms, 0.29 s = 290 ms, 2.01 s = 2010 ms, 12.34 s = 12340 ms.
func test_shape_counts_carry_the_documented_names_in_milliseconds() -> void:
	var touch := _record_touch(_handed())
	eq(touch.get("shape"), {"touches": 2, "activeMs": 12340, "presses": {"grab": 2}, "pressMs": {"grab": 570},
		"pressMaxMs": {"grab": 290}, "empty": {}, "near": {}, "slide": {}, "rapid": {},
		"sticks": {"touchMs": 2010, "fullMs": 0}}, "shape")


func test_every_key_is_in_the_stat_list_and_no_short_key_is_left() -> void:
	var touch := _record_touch(_handed())
	for game: int in [PartyResult.Game.RALLY, PartyResult.Game.SHAPE_RACE]:
		var held: Dictionary = touch[StatList.GAME_NAMES[game]]
		var listed := StatList.keys(game, StatList.Part.TOUCH)
		check(not held.is_empty(), "something to check")
		for key: String in held:
			check(listed.has(key), "'%s' is not in the list" % key)
			check(not SHORT.has(key), "short key '%s'" % key)


# open.json keeps what was handed in with the short keys (all numbers read back as floats): converted as the record is
# made, and only there, so the same times come out and what was handed in stays as it was.
func test_counts_read_back_from_a_file_are_converted_once() -> void:
	var read: Dictionary = JSON.parse_string(JSON.stringify(_handed()))
	var before := read.duplicate(true)
	var first := _record_touch(read)
	var second := _record_touch(read)
	eq(read, before, "what was handed in is not changed")
	eq(second, first, "the same a second time")
	var rally: Dictionary = first["rally"]
	eq([rally.get("activeMs"), rally.get("pressMs"), rally.get("sticks")],
		[40000, {"left": 1250}, {"touchMs": 400, "fullMs": 100}], "times")
