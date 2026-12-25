## The party host's save: when it is written and what it holds, a write that fails, and when it is removed.
extends "res://tests/party_host_case.gd"

## A folder that is never made, so that no file can be written in it.
var NOWHERE_PATH := run_path("party_host_no_such_folder/party.json")
## Host time for one turn of the lapse below: under the server's 4 s of silence.
const LAPSE_TURN_MS := 3000
## Turns until a gone phone is past the lobby's 30 s: 11 x 3 s = 33 s.
const LAPSE_TURNS := 11


func test_start_saves_the_party_with_each_phones_secret_hash() -> void:
	open_room(2)
	var first := first_answer(clients[0]).secret
	var second := first_answer(clients[1]).secret
	eq(saved(), {}, "nothing before the start")
	check(screen(Asks.What.START), "started")
	var data := saved()
	eq(data.get("played"), 0.0, "no game yet")
	eq(data.get("highest"), 2.0, "the counter")
	eq(_hashes(data), [first.sha256_text(), second.sha256_text()], "hashes of the secrets")


## The party still lists the player, whose 30 s are over on the link: joining must be closed before the save is made.
func test_a_listed_player_whose_link_lapsed_keeps_the_secret_hash() -> void:
	open_room(2)
	var first := first_answer(clients[0]).secret
	var second := first_answer(clients[1]).secret
	drop(clients[1], 2)
	for i in LAPSE_TURNS:
		clients[0].socket.send_text(Codec.encode(Message.ping(i, false)))
		clients[0].poll()
		OS.delay_msec(LINE_MS)
		server.step(LAPSE_TURN_MS)
	eq(server.saved_players().size(), 1, "lapsed on the link")
	check(screen(Asks.What.START), "started")
	eq(_hashes(saved()), [first.sha256_text(), second.sha256_text()], "both still saved")


func test_each_games_points_and_a_skip_are_saved() -> void:
	open_room(1)
	to_game()
	check(pictures_to(Party.Phase.RESULTS), "results")
	eq(saved().get("played"), 1.0, "one game")
	var points := hosting.party.player(1).points
	check(points > 0, "a finisher gets points")
	eq(_first(saved()).get("points"), float(points), "points")
	check(screen(Asks.What.NEXT), "the moment")
	check(pictures_to(Party.Phase.BOARD), "board")
	check(screen(Asks.What.NEXT), "card")
	check(screen(Asks.What.SKIP), "skipped")
	eq(saved().get("played"), 2.0, "the skipped game counts")


func test_nothing_else_writes() -> void:
	open_room(1)
	var secret := first_answer(clients[0]).secret
	check(screen(Asks.What.START), "started")
	remove_save()
	check(pictures_to(Party.Phase.GAME), "game")
	_not_written("entering the game")
	check(screen(Asks.What.PAUSE), "paused")
	_not_written("a pause")
	check(screen(Asks.What.GO_ON), "goes on")
	_not_written("going on")
	drop(clients[0], 1)
	picture()
	_not_written("a phone gone")
	arrive(Codec.encode(Message.join_with_secret(secret)))
	picture()
	_not_written("the phone back")


func test_a_failed_write_is_told_once_by_its_name_and_changes_nothing() -> void:
	open_room(1)
	check(FileAccess.open(NOWHERE_PATH, FileAccess.WRITE) == null, "cannot be written")
	var expected := error_string(FileAccess.get_open_error())
	var told_errors: Array[String] = []
	hosting.save_failed.connect(func(name: String) -> void: told_errors.append(name))
	hosting.save_path = NOWHERE_PATH
	check(screen(Asks.What.START), "started")
	for i in PING_EVERY:
		picture()
	eq(told_errors, [expected] as Array[String], "once, the error's name alone")
	eq(hosting.party.phase, Party.Phase.CARD, "the party goes on")
	eq(hosting.party.players.size(), 1, "with its player")


func test_opening_a_lobby_leaves_a_waiting_save() -> void:
	_save_a_party()
	mount_host()
	hosting.open_party()
	arrive(join_text())
	picture()
	eq(saved().get("turn"), 4.0, "as it was")


func test_new_party_removes_both_files() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	check(screen(Asks.What.END), "ended")
	_write_second_file()
	check(screen(Asks.What.FRESH), "new party")
	check(not FileAccess.file_exists(SAVE_PATH), "the first file")
	check(not FileAccess.file_exists(SAVE_PATH + SavedJson.SECOND_SUFFIX), "the second file")


func test_saying_no_to_going_on_removes_both_files() -> void:
	_save_a_party()
	_write_second_file()
	mount_host()
	check(hosting.has_saved(), "there is one")
	hosting.forget_saved()
	check(not hosting.has_saved(), "gone")
	check(not FileAccess.file_exists(SAVE_PATH), "the first file")
	check(not FileAccess.file_exists(SAVE_PATH + SavedJson.SECOND_SUFFIX), "the second file")


func test_leaving_at_the_end_says_ended_and_removes_the_save() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	check(screen(Asks.What.END), "ended")
	eq(_leave_and_hear(clients[0]), Message.BYE_ENDED, "bye")
	check(not FileAccess.file_exists(SAVE_PATH), "removed")


func test_leaving_before_the_end_says_closing_and_keeps_the_save() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	eq(_leave_and_hear(clients[0]), Message.BYE_CLOSING, "bye")
	eq(saved().get("played"), 0.0, "kept")


## The reader takes up to 8 players, but a party's Rally has 4 cars.
func test_a_saved_party_of_five_is_refused_and_the_file_stays() -> void:
	_save_a_party(5)
	mount_host()
	check(not hosting.has_saved(), "not offered")
	check(not hosting.go_on_saved(), "not gone on with")
	check(hosting.party == null, "no party")
	check(FileAccess.file_exists(SAVE_PATH), "the file stays")


func test_a_saved_party_of_four_is_gone_on_with() -> void:
	_save_a_party(4)
	mount_host()
	check(hosting.has_saved(), "offered")
	check(hosting.go_on_saved(), "gone on with")
	eq(0 if hosting.party == null else hosting.party.players.size(), 4, "all four")


## This host can only run a Rally; kind 1 is the Shape Race.
func test_a_saved_party_with_another_game_is_refused_and_the_file_stays() -> void:
	mount_host()
	for kinds: Array in [[1], [0, 1]]:
		_save_a_party(1, kinds)
		check(not hosting.has_saved(), "%s: not offered" % [kinds])
		check(not hosting.go_on_saved(), "%s: not gone on with" % [kinds])
		check(hosting.party == null, "%s: no party" % [kinds])
		check(FileAccess.file_exists(SAVE_PATH), "%s: the file stays" % [kinds])


func test_ending_early_from_a_phone_on_the_board_removes_both_files_at_once() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	check(screen(Asks.What.SKIP), "on the board")
	_write_second_file()
	say_ask(clients[0], "end")
	check(pictures_to(Party.Phase.END), "ended")
	check(not FileAccess.file_exists(SAVE_PATH), "the first file")
	check(not FileAccess.file_exists(SAVE_PATH + SavedJson.SECOND_SUFFIX), "the second file")


func test_ending_a_running_game_early_removes_the_save() -> void:
	open_room(1)
	to_game()
	check(screen(Asks.What.END), "ended")
	check(not FileAccess.file_exists(SAVE_PATH), "removed")


func test_ending_a_paused_game_early_removes_the_save() -> void:
	open_room(1)
	to_game()
	check(screen(Asks.What.PAUSE), "paused")
	check(screen(Asks.What.END), "ended")
	check(not FileAccess.file_exists(SAVE_PATH), "removed")


func test_a_party_that_played_its_last_game_keeps_the_save() -> void:
	_to_the_third_card()
	check(pictures_to(Party.Phase.RESULTS), "results")
	check(screen(Asks.What.NEXT), "the moment")
	check(pictures_to(Party.Phase.END), "the end")
	eq(hosting.party.phase, Party.Phase.END, "at the end")
	eq(saved().get("played"), 3.0, "kept")


func test_a_party_that_skipped_its_last_game_keeps_the_save() -> void:
	_to_the_third_card()
	check(screen(Asks.What.SKIP), "skipped")
	eq(hosting.party.phase, Party.Phase.END, "at the end")
	eq(saved().get("played"), 3.0, "kept")


func test_play_again_after_an_early_end_saves_anew() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	check(screen(Asks.What.END), "ended")
	check(screen(Asks.What.AGAIN), "again")
	eq(saved().get("played"), 0.0, "a new save")


## A file held open cannot be removed on Windows, where the tests run.
func test_a_failed_removal_at_an_early_end_is_told_once() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	var held := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var error := DirAccess.remove_absolute(SAVE_PATH)
	check(error != OK, "cannot be removed")
	var told_errors: Array[String] = []
	hosting.save_failed.connect(func(name: String) -> void: told_errors.append(name))
	check(screen(Asks.What.END), "ended")
	for i in PING_EVERY:
		picture()
	eq(told_errors, [error_string(error)] as Array[String], "once, the error's name alone")
	held.close()


func _not_written(after: String) -> void:
	check(not FileAccess.file_exists(SAVE_PATH), "not written on " + after)


## A party of three games with the first two skipped and the third on its card.
func _to_the_third_card() -> void:
	open_room(1)
	check(hosting.party.set_length(3), "three games")
	check(screen(Asks.What.START), "started")
	for i in 2:
		check(screen(Asks.What.SKIP), "skipped")
		check(screen(Asks.What.NEXT), "the next card")


## The host leaves while the phone reads on a thread of its own, as a real phone does: one that only reads afterwards
## gets the goodbye and the close together, and the engine then drops the message. Returns the reason it heard, or "".
func _leave_and_hear(client: Client) -> String:
	var reader := Thread.new()
	reader.start(func() -> void:
		for turn in MAX_TICKS:
			client.poll()
			OS.delay_msec(TICK_MS))
	hosting.leave()
	reader.wait_to_finish()
	for text in client.messages:
		var message := Codec.decode(text.to_utf8_buffer()).message
		if message != null and message.type == Message.BYE:
			return message.reason
	return ""


## A file another host left: turn 4, written by hand.
func _save_a_party(count := 1, kinds: Array = [Result.Game.RALLY]) -> void:
	remove_save()
	var players: Array = []
	for number in range(1, count + 1):
		players.append({
			"number": number, "seat": number, "name": "Zoe",
			"parts": {"color": 0, "hat": "ears"},
			"points": 3, "secret_hash": "", "rewards": [], "entries": ["-3"],
		})
	eq(SavedJson.write(SAVE_PATH, PartySave.VERSION, {
		"length": 3, "turn": 4, "kinds": kinds, "played": 1,"highest": count, "players": players,
	}), OK, "a save")


func _write_second_file() -> void:
	var file := FileAccess.open(SAVE_PATH + SavedJson.SECOND_SUFFIX, FileAccess.WRITE)
	file.store_string("{}")


func _first(data: Dictionary) -> Dictionary:
	var players: Array = data.get("players", [])
	return {} if players.is_empty() else players[0]


func _hashes(data: Dictionary) -> Array:
	var players: Array = data.get("players", [])
	return players.map(func(player: Dictionary) -> String: return player["secret_hash"])
