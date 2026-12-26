## The party host going on with a saved party: what comes back, and when it is refused.
extends "res://tests/party_host_case.gd"

const SECRET := "0123456789abcdef0123456789abcdef"
const SAVED_TURN := 7


func test_the_saved_party_opens_on_the_board_with_everyone_away() -> void:
	_save("Zoë", 1)
	mount_host()
	check(hosting.go_on_saved(), "goes on")
	if hosting.party == null:
		return
	eq(hosting.party.phase, Party.Phase.BOARD, "board")
	# The saved turn 7 and the restored step of 1000.
	eq(hosting.party.turn, 1007, "turn")
	eq(saved().get("turn"), 1007.0, "written at once")
	var zoe := hosting.party.player(2)
	eq([zoe.seat, zoe.name, zoe.points, zoe.here], [3, "Zoë", 3, false], "as saved, away")


func test_a_phone_comes_back_to_its_seat_and_a_new_one_waits_for_the_next_party() -> void:
	_save("Zoë", 1)
	mount_host()
	check(hosting.go_on_saved(), "goes on")
	if hosting.party == null:
		return
	var back := arrive(Codec.encode(Message.join_with_secret(SECRET)))
	eq(first_answer(back).seat, 3, "the seat")
	check(hosting.party.player(2).here, "here")
	eq(first_answer(arrive(join_text())).reason, Message.PARTY_ON, "a new phone")


## The counter was 5, so the next new player is number 6.
func test_a_new_player_in_the_next_party_gets_a_new_number() -> void:
	_save("Zoë", 1)
	mount_host()
	check(hosting.go_on_saved(), "goes on")
	if hosting.party == null:
		return
	check(screen(Asks.What.END), "ended")
	check(screen(Asks.What.FRESH), "new party")
	arrive(join_text())
	check(hosting.party.player(6) != null, "number 6")


## save_due is connected: the next game's points or skip are saved too.
func test_the_gone_on_party_is_saved_as_it_plays_on() -> void:
	_save("Zoë", 1)
	mount_host()
	check(hosting.go_on_saved(), "goes on")
	if hosting.party == null:
		return
	arrive(Codec.encode(Message.join_with_secret(SECRET)))
	check(screen(Asks.What.NEXT), "card")
	check(screen(Asks.What.SKIP), "skipped")
	eq(saved().get("played"), 2.0, "written")


func test_a_save_with_every_game_played_opens_the_end() -> void:
	_save("Zoë", 3)
	mount_host()
	check(hosting.go_on_saved(), "goes on")
	if hosting.party != null:
		eq(hosting.party.phase, Party.Phase.END, "end")


func test_a_name_that_fails_refuses_the_save_and_keeps_the_file() -> void:
	for bad: String in ["Bad<", "", "  "]:
		_save(bad, 1)
		mount_host()
		check(not hosting.has_saved(), "nothing to go on with: '%s'" % bad)
		eq(hosting.go_on_saved(), false, "refused: '%s'" % bad)
		check(hosting.party == null, "no party")
		eq(saved().get("turn"), float(SAVED_TURN), "the file stays")
		drop_host()


## A phone was heard first, so the server takes no seats back.
func test_a_server_that_refuses_the_seats_leaves_no_party_and_the_file() -> void:
	_save("Zoë", 1)
	mount_host()
	server.step(PICTURE_MS)
	eq(hosting.go_on_saved(), false, "refused")
	check(hosting.party == null, "no party")
	eq(saved().get("turn"), float(SAVED_TURN), "the file stays")
	hosting.open_party()
	eq(first_answer(arrive(join_text())).type, Message.WELCOME, "a new one can be chosen")


func test_no_file_or_a_broken_one_is_no_party() -> void:
	remove_save()
	mount_host()
	check(not hosting.has_saved(), "no file")
	eq(hosting.go_on_saved(), false, "nothing")
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string("{\"version\":1,")
	file.close()
	check(not hosting.has_saved(), "broken")
	eq(hosting.go_on_saved(), false, "still nothing")


## Written by hand: one player, number 2 on seat 3 of a counter at 5.
func _save(name: String, played: int) -> void:
	remove_save()
	eq(SavedJson.write(SAVE_PATH, PartySave.VERSION, {
		"length": 3, "turn": SAVED_TURN, "kinds": [Result.Game.RALLY], "played": played, "highest": 5, "seed": 1,
		"players": [{
			"number": 2, "seat": 3, "name": name,
			"parts": {"color": 0, "hat": "ears"},
			"points": 3, "secret_hash": SECRET.sha256_text(), "rewards": [], "entries": ["-3"],
		}],
	}), OK, "a save")
