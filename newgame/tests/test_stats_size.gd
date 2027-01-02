## The size of a record: the largest party there can be, measured, and what is cut over 60,000 bytes.
extends "res://tests/case.gd"

const SizeTrim := preload("res://scripts/stats/size_trim.gd")
const StatList := preload("res://scripts/stats/stat_list.gd")
const PartyResult := preload("res://scripts/party/party_result.gd")

## The store refuses a longer record (firebase/firestore.rules).
const MAX_BYTES := 60000
const GAMES := 7
const PLAYERS := 8
## The most laps a race can be set to.
const LAPS := 10
## A count and a time no game reaches: six and seven characters.
const COUNT := 999999
const SECONDS := 3599.99
## The buttons a player screen could have, each with a name as long as the longest.
const BUTTONS: Array[String] = ["steerLeft", "steerRight", "drift", "item", "grab", "turnLeft", "turnRight", "stick"]
## The reasons a join can fail, the most there are, each with a name as long as a real one.
const REASONS := 6


## Every listed key of a list, each with its largest value.
func _filled(game: int, part: int) -> Dictionary:
	var held := {}
	for key in StatList.keys(game, part):
		held[key] = _largest(key)
	return held


func _largest(key: String) -> Variant:
	match key:
		"player":
			return PLAYERS
		"lapS":
			var laps: Array = []
			for i in LAPS:
				laps.append(SECONDS)
			return laps
		"presses", "pressMs", "pressMaxMs", "near", "slide", "rapid":
			var buttons := {}
			for button in BUTTONS:
				buttons[button] = COUNT
			return buttons
		"empty":
			# The old app's grid: 6 columns by 3 rows.
			var cells := {}
			for column in 6:
				for row in 3:
					cells["%d,%d" % [column, row]] = COUNT
			return cells
		"sticks":
			return {"touchMs": COUNT, "fullMs": COUNT}
		"frames":
			return {"drawn": COUNT, "late": COUNT, "worstMs": COUNT}
		"winners", "placedBySide":
			return [1, 2, 3, 4, 5, 6, 7, 8]
		"game":
			return "shape"
		"puzzle":
			return "p".repeat(24)
		"skipped", "draw", "done":
			return false
	return SECONDS if key.ends_with("S") else COUNT


func _players() -> Array:
	var players: Array = []
	for number in range(1, PLAYERS + 1):
		var touch := {}
		for game: int in PartyResult.Game.values():
			touch[StatList.GAME_NAMES.get(game, "?")] = _filled(game, StatList.Part.TOUCH)
		players.append({"player": number, "share": false, "local": false, "install": "f".repeat(32),
			"device": {"kind": "tablet", "model": "m".repeat(40), "screen": "9999x9999"},
			"look": {"animal": "a".repeat(12), "face": "b".repeat(12), "hat": "c".repeat(12)},
			"settings": {"camera": "d".repeat(8), "tilt": false, "stick": SECONDS, "floating": false},
			"connectedS": COUNT, "drops": COUNT, "leftS": COUNT, "ping": {"median": COUNT, "p95": COUNT},
			"touch": touch, "fun": 3, "errors": COUNT, "join": _join()})
	return players


## Seven games of which one is a Shape Race, so that both games' touch numbers belong to it; `rally` of them Rallies.
func _largest_party(rally: int) -> Dictionary:
	var rounds: Array = []
	for i in GAMES:
		var game: int = PartyResult.Game.RALLY if i < rally else PartyResult.Game.SHAPE_RACE
		var each: Array = []
		for number in range(1, PLAYERS + 1):
			var entry := _filled(game, StatList.Part.PLAYER)
			entry["player"] = number
			each.append(entry)
		var held := _filled(game, StatList.Part.ROUND)
		held["game"] = StatList.GAME_NAMES.get(game, "?")
		held["players"] = PLAYERS
		held["each"] = each
		rounds.append(held)
	var host_numbers := _host_numbers()
	return {"schema": 2, "id": "i".repeat(40), "date": "2027-01-01", "durationS": COUNT,
		"pages": host_numbers["pages"], "scenes": host_numbers["scenes"], "start": host_numbers["start"],
		"errors": host_numbers["errors"],
		"host": {"type": "tablet", "app": "new 99.99.99", "build": "9".repeat(12), "os": "o".repeat(40),
			"device": {"kind": "tablet", "model": "m".repeat(40), "screen": "9999x9999"}, "battery": 100},
		"party": {"length": GAMES, "played": GAMES, "ended": "closed", "endedIn": "results", "resumed": false,
			"afterS": 600, "way": "screen", "players": PLAYERS,
			"settings": {"laps": LAPS, "speed": SECONDS, "bump": false, "drift": 1, "puzzles": "q".repeat(12), "puzzleTimeS": 999,
				"games": "g".repeat(12), "oneTeam": false, "music": false, "sounds": false, "voices": false}},
		"players": _players(), "rounds": rounds}


## A player's join numbers at their largest: every key of the list, and every reason a join can fail.
func _join() -> Dictionary:
	var failed := {}
	for reason in REASONS:
		failed["reason%d" % reason] = COUNT
	return {"tries": COUNT, "tookS": SECONDS, "failed": failed}


## The host's pages, scenes, start and errors at their largest: every key of each list.
func _host_numbers() -> Dictionary:
	var scenes := {}
	for key: String in StatList.other_keys(StatList.Other.SCENES):
		scenes[key] = {"shown": COUNT, "skipped": COUNT}
	var start := {}
	for key: String in StatList.other_keys(StatList.Other.START):
		start[key] = SECONDS
	return {"pages": _filled_with(StatList.Other.PAGES, COUNT), "scenes": scenes, "start": start, "errors": COUNT}


func _filled_with(which: int, value: Variant) -> Dictionary:
	var held := {}
	for key: String in StatList.other_keys(which):
		held[key] = value
	return held


func _bytes(record: Dictionary) -> int:
	return JSON.stringify(record).to_utf8_buffer().size()


func test_the_largest_party_fits_after_the_trim() -> void:
	var largest := 0
	var record := {}
	for rally in range(0, GAMES + 1):
		var party := _largest_party(rally)
		if _bytes(party) > largest:
			largest = _bytes(party)
			record = party
	var trimmed := SizeTrim.trim(record)
	print("SIZE largest party: %d bytes before, %d after, cut %s" % [largest, _bytes(trimmed), trimmed.get("cut", [])])
	check(largest > 10000, "a full party was built: %d bytes" % largest)
	check(_bytes(trimmed) <= MAX_BYTES, "after the trim: %d bytes" % _bytes(trimmed))


## A record padded to an exact size with one long text.
func _padded(bytes: int) -> Dictionary:
	var record := {"rounds": [{"each": [{"player": 1, "lapS": [1.5]}]}],
		"players": [{"player": 1, "touch": {"rally": {"touches": 2, "pressMs": {"a": 5}, "pressMaxMs": {"a": 5}}}}],
		"pad": ""}
	record["pad"] = "x".repeat(bytes - _bytes(record))
	return record


func test_exactly_the_limit_is_not_cut() -> void:
	var record := _padded(MAX_BYTES)
	eq(_bytes(record), MAX_BYTES, "built to the limit")
	eq(SizeTrim.trim(record), record, "unchanged")


## Taking ,"lapS":[1.5] (13 bytes) out and putting ,"cut":["laps"] (15) in leaves 60001 - 13 + 15 = 60003, so the
## holds go as well.
func test_a_cut_that_is_not_enough_goes_on_to_the_holds() -> void:
	var record := _padded(MAX_BYTES + 1)
	var before := record.duplicate(true)
	var trimmed := SizeTrim.trim(record)
	eq(trimmed.get("cut"), ["laps", "holds"], "cut")
	eq(record, before, "input unchanged")


func test_lap_lists_alone_are_cut_when_that_is_enough() -> void:
	var record := _padded(MAX_BYTES + 1)
	var laps: Array = []
	for i in 10:
		laps.append(1.5)
	# Ten laps are 36 bytes more than one: pad is shortened by the same, so the size stays 60001.
	record["rounds"][0]["each"][0]["lapS"] = laps
	var pad: String = record["pad"]
	record["pad"] = pad.substr(36)
	eq(_bytes(record), MAX_BYTES + 1, "built one over")
	var trimmed := SizeTrim.trim(record)
	eq(trimmed.get("cut"), ["laps"], "cut")
	eq(_first(trimmed, "rounds").get("each"), [{"player": 1}], "lap list gone")
	eq(_first(trimmed, "players").get("touch"), {"rally": {"touches": 2, "pressMs": {"a": 5}, "pressMaxMs": {"a": 5}}},
		"holds stay")


func test_the_holds_per_button_go_second_and_the_rest_stays() -> void:
	var record := _padded(MAX_BYTES + 100)
	var trimmed := SizeTrim.trim(record)
	eq(trimmed.get("cut"), ["laps", "holds"], "cut")
	eq(_first(trimmed, "players").get("touch"), {"rally": {"touches": 2}}, "touch")


func _first(record: Dictionary, list: String) -> Dictionary:
	var held: Array = record.get(list, [])
	return held[0] if not held.is_empty() else {}
