## What must not reach a record, through the whole path: the answers file, a real party host, the phones' messages, the
## record, the outbox and a made-up store.
extends "res://tests/stats_wired_case.gd"

const Codec := preload("res://scripts/join/codec.gd")
const AppFile := preload("res://scripts/stats/app_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const TextFile := preload("res://scripts/text_file.gd")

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


## A tally as any program on the line could write it: through the codec, and to the host only if it passes.
func _send_raw(player: int, part: String, mode: String, data: Dictionary) -> void:
	var text := JSON.stringify({"v": Codec.VERSION, "t": "tally", "n": _next_n, "part": part, "mode": mode, "data": data})
	_next_n += 1
	var decoded := Codec.decode(text.to_utf8_buffer())
	if decoded.message != null:
		_page.server.stats.take(player, decoded.message)


## Every part once with something that is not on the list, and once with something that is.
func _send_unlisted(player: int) -> void:
	for part: String in ["pr", "nm", "so", "rp", "hs", "hm"]:
		_send_raw(player, part, "rally", {"left": 2, "alice": 3})
		_send_raw(player, part, "rally", {"empty": 1, "anna_meier": 1})
		_send_raw(player, part, "rally", {"right": 1.0e12})
		_send_raw(player, part, "rally", {"right": "bobby"})
	_send_raw(player, "play", "rally", {"t": 3, "carol": 1})
	_send_raw(player, "play", "rally", {"t": 1.0e12})
	_send_raw(player, "device", "", {"kind": "phone", "name": "carol"})
	_send_raw(player, "device", "", {"camera": 1.0e9})
	_send_raw(player, "device", "", {"tilt": "carol"})
	_send_raw(player, "join", "", {"tries": 1.0e12})
	_send_raw(player, "join", "", {"tookS": "carol"})
	_send_raw(player, "join", "", {"tries": 2})
	_send_raw(player, "fail", "", {"carol": 1})
	_send_raw(player, "more", "", {"errors": 1.0e12})
	_send_raw(player, "more", "", {"fun": 9})
	_send_raw(player, "more", "", {"fun": "carol"})
	_send_raw(player, "more", "", {"mood": 1})


func test_only_listed_names_and_plain_numbers_reach_a_record() -> void:
	_fresh_files()
	_answer("yes")
	_open_app(1)
	_page.server.stats.take(1, Wire.Message.share(true))
	_send_unlisted(1)
	_whole_party()
	var text := _kept_text()
	for word: String in ["alice", "anna_meier", "bobby", "carol", "mood", "000000000"]:
		check(not text.contains(word), "'%s' is in the record" % word)
	var entry := _entry(_kept_record(), 1)
	var rally := _in(_in(entry, "touch"), "rally")
	# The record's names for them (docs/play-stats.md).
	for part: String in ["presses", "near", "slide", "rapid", "pressMs", "pressMaxMs"]:
		var buttons := _in(rally, part).keys()
		buttons.sort()
		eq(buttons, ["empty", "left"], "buttons of '%s'" % part)
	eq(_in(entry, "join"), {"tries": 2.0}, "join")
	check(not entry.has("errors") and not entry.has("fun"), "no errors nor fun out of range")
	_close()


func test_a_phone_that_says_no_or_nothing_is_nowhere() -> void:
	_fresh_files()
	_answer("yes")
	_open_app(3)
	# 1 wins every game: they agreed, handed things in, and then said no. 3 never answers.
	_say_all(1)
	_page.server.stats.take(1, Wire.Message.share(false))
	_page.server.stats.take(2, Wire.Message.share(true))
	for silent: int in [1, 3]:
		_send_raw(silent, "device", "", {"model": "Made-up"})
		_send_raw(silent, "more", "", {"errors": 7, "fun": 3})
	_whole_party()
	await _until(func() -> bool: return _requests.size() >= 1)
	var record := _kept_record()
	eq(_numbers_of(record.get("players", [])), [2], "players in the record")
	var rounds: Array = record.get("rounds", [])
	eq(rounds.size(), 3, "rounds")
	for held: Dictionary in rounds:
		eq(_numbers_of(held.get("each", [])), [2], "entries of a round")
		for key: String in ["winner", "winners", "leads", "gapS"]:
			check(not held.has(key), "a round holds '%s'" % key)
	eq(_requests.size(), 1, "requests")
	for text: String in [_kept_text()] + _requests:
		check(not text.contains("Made-up"), "what they handed in is there")
	_close()


func test_no_players_name_and_no_devices_own_name_goes_out() -> void:
	var app := AppFile.default_path
	_fresh_files()
	_answer("yes")
	AppFile.default_path = FOLDER.path_join("from_app.json")
	TextFile.new(AppFile.default_path).put(JSON.stringify({"version": AppFile.VERSION,
		"device": {"kind": "phone", "model": "Made-up", "name": "Quillon's phone", "owner": "Quillon"}}))
	NameFile.new().keep("Quillon")
	_open_app(3)
	for player in _party_now().players:
		player.name = "Zebedee%d" % player.number
		_page.server.stats.take(player.number, Wire.Message.share(true))
	_whole_party()
	await _until(func() -> bool: return _requests.size() >= 1)
	check(_kept_text().contains("Made-up"), "the device's facts are read")
	eq(_requests.size(), 1, "requests")
	for text: String in [_kept_text()] + _requests:
		for word: String in ["Zebedee", "Quillon"]:
			check(not text.contains(word), "'%s' goes out" % word)
	_close()
	AppFile.default_path = app
