## What a joined phone sends about its play: nothing but "no" without a yes, and with one the tallies at each game's
## end. Over the real client and host.
extends "res://tests/join_client_case.gd"

const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const PhoneStats := preload("res://scripts/stats/phone_stats.gd")
const TOUCH: Dictionary = {"t": 3, "pr": {"left": 2}, "ps": 40.0}


## A real host, and no answer on this device's own test file.
func _begin() -> void:
	SharingFile.default_path = RunFolder.path + "/stats_phone_sharing.json"
	DirAccess.make_dir_recursive_absolute(RunFolder.path)
	DirAccess.remove_absolute(SharingFile.default_path)
	start()


func _quiet() -> void:
	for i in 50:
		tick(5)


func _phase(player: JoinClient, phase: String) -> void:
	var message := Message.party()
	message.turn = 1
	message.phase = phase
	message.kind = Message.KIND_RALLY
	message.games = 5
	check(server.send_party(1, message), "the host says %s" % phase)
	check(until(func() -> bool: return player.party() != null and player.party().phase == phase), phase)


## One game on this phone, with something counted in it.
func _game(player: JoinClient) -> void:
	_phase(player, Message.PARTY_GAME)
	player.phone_stats.touch["rally"] = TOUCH.duplicate(true)
	# 1.5 s of step time: a ping goes out once a second.
	for i in 150:
		tick(10)
	_phase(player, Message.PARTY_RESULTS)
	_quiet()


func _kept() -> Dictionary:
	return server.stats.of(1)


func test_no_answer_and_no_send_no_tally() -> void:
	_begin()
	var player := seated()
	_game(player)
	eq(_kept(), {"share": false, "touch": {}}, "no answer")
	SharingFile.new().answer_stats(false)
	_game(player)
	eq(_kept(), {"share": false, "touch": {}}, "a no")


func test_a_yes_brings_the_tallies_at_the_games_end() -> void:
	_begin()
	SharingFile.new().answer_stats(true)
	var player := seated()
	_game(player)
	var kept := _kept()
	var touch: Dictionary = kept.get("touch", {})
	var rally: Dictionary = touch.get("rally", {})
	eq([rally.get("t"), rally.get("pr"), rally.get("ps")], [3, {"left": 2}, 40.0], "the counts")
	var join: Dictionary = kept.get("join", {})
	eq(join.get("tries"), 1, "one try")
	check(kept.get("install", "") == SharingFile.new().install(), "the install id")
	var device: Dictionary = kept.get("device", {})
	eq(device.get("kind"), "pc", "the tests run on a PC")
	var ping: Dictionary = kept.get("ping", {})
	check(ping.has("median"), "pings of the game")
	# The join is sent once: a second one would be the host's newest word, so it is taken away first.
	server.stats.new_party()
	_game(player)
	check(not _kept().has("join"), "join stats only once")
	var next: Dictionary = _kept().get("touch", {})
	check(next.has("rally"), "the next game's counts")


func test_an_answer_changed_to_no_says_no_and_nothing_more() -> void:
	_begin()
	SharingFile.new().answer_stats(true)
	var player := seated()
	_quiet()
	eq(_kept().get("share"), true, "the yes is said after joining")
	_phase(player, Message.PARTY_GAME)
	player.phone_stats.touch["rally"] = TOUCH.duplicate(true)
	SharingFile.new().answer_stats(false)
	_quiet()
	eq(_kept(), {"share": false, "touch": {}}, "the no is said at once")
	_phase(player, Message.PARTY_RESULTS)
	_quiet()
	eq(_kept(), {"share": false, "touch": {}}, "nothing more")
	SharingFile.new().answer_stats(true)
	_quiet()
	eq(_kept().get("share"), true, "a new yes is said")


func test_fun_is_sent_when_it_is_set() -> void:
	_begin()
	SharingFile.new().answer_stats(true)
	var player := seated()
	player.phone_stats.say_fun(3)
	_quiet()
	eq(_kept().get("fun"), 3, "the answer to Was that fun?")


func test_a_refused_code_is_a_failed_try() -> void:
	_begin()
	SharingFile.new().answer_stats(true)
	var player := new_player()
	eq(player.start(LOOPBACK, server.port(), wrong_code()), OK, "started")
	check(reaches(player, JoinClient.State.NEEDS_CODE), "refused")
	check(player.submit_code(server.code()), "typed")
	check(reaches(player, JoinClient.State.PLAYING), "in")
	_game(player)
	var join: Dictionary = _kept().get("join", {})
	eq([join.get("tries"), join.get("failed")], [2, {"wrong_code": 1}], "two tries, one refused")
