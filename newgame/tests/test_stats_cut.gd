## What must not reach a record, through the whole path: the answers file, a real party host, the phones' messages, the
## record, the outbox and a made-up store.
extends "res://tests/stats_wired_case.gd"

## Everything a phone hands in, as its keys in a record's player entry.
const HANDED: Array[String] = ["install", "device", "join", "errors", "fun", "ping", "settings"]

var _next_n := 1


## What a phone with a yes says after a game, through the same messages.
func _say_all(player: int) -> void:
	var facts := Wire.Facts.new()
	facts.share = true
	facts.touch["rally"] = {"t": 3, "pr": {"left": 2}, "ps": 40.0}
	facts.device = {"kind": "phone", "model": "Made-up", "install": "a".repeat(32), "camera": 1}
	facts.join = {"tries": 2, "tookS": 1.5}
	facts.errors = 4
	facts.fun = 2
	facts.ping = {"median": 5, "p95": 6}
	var messages := Wire.messages(facts, _next_n)
	_next_n += messages.size() - 1
	for message in messages:
		_page.server.stats.take(player, message)


func _entry(record: Dictionary, number: int) -> Dictionary:
	for player: Dictionary in record.get("players", []):
		if int(str(player["player"])) == number:
			return player
	return {}


## The dictionary under `key`, empty with none.
func _in(held: Dictionary, key: String) -> Dictionary:
	var found: Variant = held.get(key, {})
	return found if found is Dictionary else {}


func _first(rounds: Array) -> Dictionary:
	return {} if rounds.is_empty() else rounds[0]


func _numbers_of(entries: Array) -> Array:
	return entries.map(func(e: Dictionary) -> int: return int(str(e["player"])))


func test_a_yes_taken_back_and_given_again_brings_nothing_back() -> void:
	_fresh_files()
	_answer("yes")
	_open_app(3)
	var stats: Object = _page.server.stats
	_say_all(1)
	stats.call("take", 3, Wire.Message.share(true))
	_begin_party()
	_one_game()
	_step(5000)
	var before: Dictionary = Store.read(FOLDER, Store.OPEN).get("handed", {})
	check(_in(before, "1").has("fun"), "what was handed in is saved")
	stats.call("take", 1, Wire.Message.share(false))
	stats.call("take", 1, Wire.Message.share(true))
	_record.call("save_again")
	_check_nothing_saved_of_one()
	_check_nothing_kept_of_one()
	_close()


func _check_nothing_saved_of_one() -> void:
	var saved := Store.read(FOLDER, Store.OPEN)
	var handed := _in(_in(saved, "handed"), "1")
	for key in HANDED:
		check(not handed.has(key), "open.json still holds '%s'" % key)
	eq(handed.get("touch", {}), {}, "touch in open.json")
	var tallies := _in(_in(saved, "players"), "1")
	eq(int(tallies.get("connected_ms", -1)), 0, "time here in open.json")
	var rounds: Array = _in(saved, "record").get("rounds", [])
	eq(rounds.size(), 1, "rounds saved")
	if rounds.size() == 1:
		eq(_numbers_of(rounds[0]["each"]), [3], "entries of the round before the no")
		check(not _first(rounds).has("winner"), "their win before the no is gone")


## The party to its end.
func _check_nothing_kept_of_one() -> void:
	for i in 2:
		_one_game()
	_to_end()
	_to_lobby()
	var record := _kept_record()
	var entry := _entry(record, 1)
	check(not entry.is_empty(), "they share again")
	for key in HANDED:
		check(not entry.has(key), "the record still holds '%s'" % key)
	eq(entry.get("touch"), {}, "touch in the record")
	var kept: Array = record.get("rounds", [])
	eq(kept.size(), 3, "rounds kept")
	if kept.size() == 3:
		eq(_numbers_of(kept[0]["each"]), [3], "the first round stays without them")
		eq(_numbers_of(kept[1]["each"]), [1, 3], "the next round has them")


## A no in the middle of a game takes that game's numbers of theirs too.
func test_a_no_during_a_game_leaves_them_out_of_that_round() -> void:
	_fresh_files()
	_answer("yes")
	_open_app(2)
	var stats: Object = _page.server.stats
	stats.call("take", 1, Wire.Message.share(true))
	stats.call("take", 2, Wire.Message.share(true))
	_begin_party()
	var party := _party_now()
	party.step(CARD_MS)
	_step(10)
	stats.call("take", 1, Wire.Message.share(false))
	stats.call("take", 1, Wire.Message.share(true))
	_finish(party)
	_step()
	var rounds: Array = _in(Store.read(FOLDER, Store.OPEN), "record").get("rounds", [])
	eq(rounds.size(), 1, "rounds saved")
	if rounds.size() == 1:
		eq(_numbers_of(rounds[0]["each"]), [2], "entries of that round")
		check(not _first(rounds).has("winner"), "nor their win")
	_close()


## The end time of a party played without a yes goes nowhere, not even into a later party that has one.
func test_a_party_without_a_yes_leaves_no_end_time_behind() -> void:
	for first: String in ["", "no"]:
		_fresh_files()
		_answer(first)
		_open_app()
		_whole_party()
		_answer("yes")
		await tree.process_frame
		_whole_party()
		var info: Dictionary = _kept_record().get("party", {})
		check(not info.is_empty(), "the second party is kept")
		check(not info.has("afterS"), "afterS after a party with answer '%s': %s" % [first, info.get("afterS")])
		_close()
