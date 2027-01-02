## The record of a party, built from outside: real Party objects under a host with no link. Every file is the tests' own.
extends "res://tests/party_case.gd"

const PartyHost := preload("res://scripts/party/party_host.gd")
const HostServer := preload("res://scripts/join/host_server.gd")
const PartyRecord := preload("res://scripts/stats/party_record.gd")
const TextFile := preload("res://scripts/text_file.gd")

## Asked of the runner when first used, never empty: an empty folder name means the whole project.
var FOLDER: String:
	get:
		return RunFolder.path.path_join("stats_party_test")

var _host: PartyHost
var _server: HostServer
var _recorder: PartyRecord
var _out: Array[Dictionary] = []
var _allowed: Array[bool] = []
var _now := 1000.0


func _fresh_files() -> void:
	# Nothing is removed outside this run's own folder.
	if not RunFolder.may_remove(FOLDER):
		check(false, "not a run folder: '%s'" % FOLDER)
		return
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))


## A host and its recorder, as at an app start; the files stay.
func _mount() -> void:
	_server = HostServer.new()
	_host = PartyHost.new(_server, RandomNumberGenerator.new())
	_host.save_path = FOLDER.path_join("party.json")
	_host.setup.path = FOLDER.path_join("setup.json")
	_recorder = PartyRecord.attach(_host) as PartyRecord
	_recorder.folder = FOLDER
	_recorder.tuning_path = FOLDER.path_join("tuning.json")
	_recorder.allowed = func() -> bool: return true
	_recorder.clock = func() -> float: return _now
	_recorder.finished.connect(func(record: Dictionary, yes: bool) -> void:
		_out.append(record)
		_allowed.append(yes))


func _drop() -> void:
	_host.free()
	_server.free()


func _start(count: int, length: int) -> void:
	_host.party = _party(count)
	_host.party.set_length(length)
	_recorder.step(0)
	_host.party.start()
	_recorder.step(0)


## Card, then `game_ms` of the game in pictures of 10 ms, then the finish in seat order.
func _game(game_ms: int) -> void:
	var party := _host.party
	party.step(CARD_MS)
	for i in game_ms / 10:
		_recorder.step(10)
	_finish(party)
	_recorder.step(0)


func _on() -> void:
	var party := _host.party
	for i in 3:
		if party.phase != Party.Phase.CARD and party.phase != Party.Phase.END:
			party.next_step()
			_recorder.step(0)


func test_a_party_of_each_length_ends_with_end_and_a_round_for_each_game() -> void:
	for length: int in [3, 5, 7]:
		_fresh_files()
		_out.clear()
		_mount()
		_start(2, length)
		for game in length:
			_game(1000)
			_on()
		_recorder.hand_over()
		eq(_out.size(), 1, "one record")
		var record: Dictionary = _out[0] if _out else {}
		var party: Dictionary = record.get("party", {})
		eq([record.get("schema"), party.get("length"), party.get("played"), party.get("ended")],
			[2, length, length, "end"], "the party")
		var rounds: Array = record.get("rounds", [])
		eq(rounds.size(), length, "rounds")
		if rounds:
			var first: Dictionary = rounds[0]
			var each: Array = first.get("each", [])
			eq([first.get("game"), first.get("timeS"), first.get("players"), first.get("winner"), each.size()],
				["rally", 1.0, 2, 1, 2], "the first round")
		_drop()


func test_ending_early_says_in_which_phase() -> void:
	# By the phases' own names: the card before the game, the game, its results, and the board after them.
	for phase: String in ["card", "game", "results", "board"]:
		_fresh_files()
		_out.clear()
		_mount()
		_start(2, 3)
		if phase != "card":
			_host.party.step(CARD_MS)
			_recorder.step(0)
		if phase == "results" or phase == "board":
			_finish(_host.party)
			_recorder.step(0)
		if phase == "board":
			_host.party.next_step()
			_recorder.step(0)
			_host.party.next_step()
			_recorder.step(0)
		_host.party.end_party()
		_recorder.step(0)
		_recorder.hand_over()
		var party: Dictionary = _out[0]["party"] if _out else {}
		eq([party.get("ended"), party.get("endedIn")], ["left", phase], "ended in " + phase)
		_drop()


func test_a_skipped_game_is_a_round_without_a_winner() -> void:
	_fresh_files()
	_mount()
	_start(2, 3)
	_host.party.step(CARD_MS)
	_recorder.step(500)
	_host.party.skip()
	_recorder.step(0)
	_host.party.end_party()
	_recorder.step(0)
	_recorder.hand_over()
	var rounds: Array = _out[0]["rounds"] if _out else []
	eq(rounds.size(), 1, "rounds")
	if rounds:
		var first: Dictionary = rounds[0]
		eq([first.get("skipped"), first.has("winner")], [true, false], "skipped")
	_drop()


## 21, 20 and 50 ms: 20 is not over 20, so two of three are late. The 400 ms in the pause are not counted.
func test_late_pictures_count_only_while_the_game_runs() -> void:
	_fresh_files()
	_mount()
	_start(2, 3)
	_recorder.step(300)
	_host.party.step(CARD_MS)
	_recorder.step(0)
	for ms: int in [21, 20, 50]:
		_recorder.step(ms)
	_host.party.pause(1)
	_recorder.step(400)
	_host.party.go_on()
	_host.party.end_party()
	_recorder.step(0)
	_recorder.hand_over()
	var rounds: Array = _out[0]["rounds"] if _out else []
	var first: Dictionary = rounds[0] if rounds else {}
	eq(first.get("frames"), {"drawn": 3, "late": 2, "worstMs": 50}, "frames")
	_drop()


func test_who_shares_who_drops_and_what_is_handed_in_late() -> void:
	_fresh_files()
	_mount()
	_recorder.set_player(1, {"local": true})
	_recorder.set_player(2, {"share": "yes"})
	_start(3, 3)
	_recorder.step(2000)
	_host.party.set_here(3, false)
	_recorder.step(1000)
	_host.party.set_here(3, true)
	_recorder.step(1000)
	_host.party.set_here(2, false)
	_recorder.step(1000)
	_host.party.end_party()
	_recorder.step(0)
	# The answer to "Was that fun?" comes after the end page is up.
	_recorder.set_player(1, {"fun": 3, "share": false})
	_recorder.hand_over()
	var players: Array = _out[0]["players"] if _out else [{}, {}, {}]
	var one: Dictionary = players[0]
	var two: Dictionary = players[1]
	var three: Dictionary = players[2]
	eq([one.get("share"), two.get("share"), three.get("share")], [true, false, false], "share")
	eq(one.get("fun"), 3, "fun, late")
	eq([three.get("drops"), three.get("connectedS"), three.has("leftS")], [1, 4.0, false], "back")
	eq([two.get("drops"), two.get("leftS")], [1, 4.0], "gone for good")
	_drop()


func test_nobody_s_name_is_in_the_record() -> void:
	_fresh_files()
	_mount()
	_host.party = _party(2)
	_host.party.player(1).name = "Zebedee"
	_host.party.player(2).name = "Quillon"
	_host.party.start()
	_recorder.step(0)
	_game(100)
	_recorder.set_player(1, {"name": "Zebedee"})
	_host.party.end_party()
	_recorder.step(0)
	_recorder.hand_over()
	var text := JSON.stringify(_out)
	check(text.contains("\"rounds\""), "a record came out")
	check(not text.contains("Zebedee") and not text.contains("Quillon"), "no name")
	_drop()


func test_an_unfinished_record_is_closed_at_the_next_start_without_a_save() -> void:
	_fresh_files()
	_mount()
	_start(2, 3)
	_game(1000)
	check(FileAccess.file_exists(FOLDER.path_join("open.json")), "kept after a game")
	# The app dies: no goodbye.
	_recorder.set_block_signals(true)
	_recorder.folder = FOLDER.path_join("elsewhere")
	_drop()
	_mount()
	_recorder.step(0)
	var party: Dictionary = _out[0]["party"] if _out else {}
	eq([party.get("ended"), party.get("played")], ["closed", 1], "closed")
	check(not FileAccess.file_exists(FOLDER.path_join("open.json")), "gone once handed over")
	_drop()


func test_a_continued_party_goes_on_in_the_same_record() -> void:
	_fresh_files()
	_mount()
	_start(2, 3)
	_game(1000)
	var seed_held := _host.party.party_seed
	TextFile.new(FOLDER.path_join("party.json")).write("a save")
	_recorder.set_block_signals(true)
	_recorder.folder = FOLDER.path_join("elsewhere")
	_drop()
	_mount()
	_host.party = _party(2)
	_host.party.party_seed = seed_held
	_host.party.games_played = 1
	_host.party.phase = Party.Phase.BOARD
	_recorder.step(0)
	eq(_out.size(), 0, "nothing closed")
	_host.party.end_party()
	_recorder.step(0)
	_recorder.hand_over()
	var record: Dictionary = _out[0] if _out else {"party": {}, "rounds": []}
	var party: Dictionary = record["party"]
	var rounds: Array = record["rounds"]
	eq([party.get("resumed"), rounds.size()], [true, 1], "resumed")
	_drop()


## 900 s between the two parties is past the 600 that is told at most. Only a plain yes at the start is a yes.
func test_the_next_party_says_how_long_after_and_what_was_allowed() -> void:
	_fresh_files()
	_mount()
	_start(1, 3)
	_host.party.end_party()
	_recorder.step(0)
	_recorder.hand_over()
	_now += 900.0
	# The middle party has no plain yes, so it leaves no end time of its own.
	for yes: Variant in [1, true]:
		_recorder.allowed = func() -> Variant: return yes
		_host.party.fresh()
		_recorder.step(0)
		_host.party.start()
		_recorder.step(0)
		_host.party.end_party()
		_recorder.step(0)
		_recorder.hand_over()
	eq(_allowed, [true, false, true] as Array[bool], "allowed at start")
	var next: Dictionary = _out[2]["party"] if _out.size() > 2 else {}
	eq(next.get("afterS"), 600, "after")
	_drop()


## The save is there, but "Go on" is not taken: a lobby opens and a new party starts. Then the host goes.
func test_a_new_party_instead_of_the_saved_one_closes_the_old_record() -> void:
	_fresh_files()
	_mount()
	_start(2, 3)
	_game(1000)
	TextFile.new(FOLDER.path_join("party.json")).write("a save")
	_recorder.set_block_signals(true)
	_recorder.folder = FOLDER.path_join("elsewhere")
	_drop()
	_mount()
	_host.party = _party(2)
	_recorder.step(0)
	eq(_out.size(), 0, "still to be continued in the lobby")
	_host.party.party_seed = 1
	_host.party.start()
	_recorder.step(0)
	var old: Dictionary = _out[0]["party"] if _out else {}
	eq([old.get("ended"), old.get("played")], ["closed", 1], "the old one")
	_drop()
