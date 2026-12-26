## What phones do to the party: coming, going, saying a name and asking.
extends "res://tests/party_phones_case.gd"

const Names := preload("res://scripts/party/party_names.gd")


func test_a_phone_in_the_lobby_joins_the_party() -> void:
	_room(0)
	phones.came(3, 7)
	var player := party.player(7)
	eq(party.players.size(), 1, "players")
	eq(player != null and player.seat == 3 and player.here, true, "number 7 here on seat 3")


func test_a_phone_that_goes_is_away_and_comes_back() -> void:
	_room(2)
	phones.gone(2)
	eq(party.players.size() == 2 and not party.player(2).here, true, "away")
	phones.came(2, 2)
	eq(party.players.size() == 2 and party.player(2).here, true, "back")


func test_a_phone_that_comes_back_during_a_party_is_here_again() -> void:
	_room(2)
	phones.asked(1, "ready", 0)
	phones.asked(2, "ready", 0)
	phones.asked(1, "start", 0)
	phones.gone(2)
	eq(party.player(2) != null and not party.player(2).here, true, "away in the party")
	phones.came(2, 2)
	eq(party.player(2) != null and party.player(2).here, true, "back in the party")


func test_an_unknown_number_during_a_party_is_ignored() -> void:
	_room(1)
	phones.asked(1, "ready", 0)
	phones.asked(1, "start", 0)
	phones.came(5, 9)
	phones.named(9, "Leo")
	phones.asked(9, "end", party.turn)
	_tick()
	eq(party.phase, Party.Phase.CARD, "phase")
	eq(party.players.size(), 1, "players")
	eq(_count(9), 0, "told nothing")


func test_a_seat_nobody_is_on_can_go() -> void:
	_room(1)
	phones.gone(6)
	eq(party.players.size() == 1 and party.players[0].here, true, "the player stays")


## The number is the seat's: a phone is told its seat and can say the same name itself.
func test_a_phone_without_a_name_is_player_and_its_number() -> void:
	_room(8)
	var names: Array[String] = []
	for player in party.players:
		names.append(player.name)
	eq(names, ["Player 1", "Player 2", "Player 3", "Player 4", "Player 5", "Player 6", "Player 7",
		"Player 8"] as Array[String], "names")


func test_a_nameless_phone_beside_a_typed_player_2_gets_another_name() -> void:
	_room(1)
	phones.named(1, "player 2")
	phones.came(2, 2)
	eq(_name(2), "Player 2 2", "10 characters, the most there are")


func test_a_typed_player_2_beside_a_nameless_one_gets_another_name() -> void:
	_room(2)
	phones.named(1, "Player 2")
	eq([_name(1), _name(2)], ["Player 2 2", "Player 2"], "names")


func test_a_nameless_phone_keeps_its_number_after_leaving_and_coming_back() -> void:
	_room(3)
	phones.gone(2)
	phones.came(2, 2)
	eq(_name(2), "Player 2", "name")


func test_a_phone_that_comes_back_keeps_its_name() -> void:
	_room(1)
	phones.named(1, "Leo")
	phones.gone(1)
	phones.came(1, 1)
	eq(_name(1), "Leo", "name")


func test_a_name_is_made_different_from_the_others() -> void:
	_room(2)
	phones.named(1, "Leo")
	phones.named(2, "leo")
	eq(_name(2), "leo 2", "the double")
	phones.named(1, "Leo")
	eq(_name(1), "Leo", "its own name is no double")


func test_a_refused_name_keeps_the_old_one() -> void:
	_room(1)
	phones.named(1, "Leo")
	for refused: String in ["", "Leo!", "abcdefghijk"]:
		phones.named(1, refused)
		eq(_name(1), "Leo", "after '%s'" % refused)


func test_a_name_changes_in_the_lobby_only() -> void:
	_room(1)
	phones.named(1, "Leo")
	phones.asked(1, "ready", 0)
	phones.asked(1, "start", 0)
	phones.named(1, "Ann")
	eq(_name(1), "Leo", "name on the card")


func test_each_word_a_phone_can_ask_does_that_thing() -> void:
	_room(1)
	eq(party.players.size(), 1, "players")
	if party.players.is_empty():
		return
	phones.asked(1, "ready", party.turn)
	eq(party.players[0].ready, true, "ready")
	phones.asked(1, "unready", party.turn)
	eq(party.players[0].ready, false, "unready")
	phones.asked(1, "ready", party.turn)
	phones.asked(1, "start", party.turn)
	eq(party.phase, Party.Phase.CARD, "start")
	phones.asked(1, "pause", party.turn)
	eq(party.paused, true, "pause")
	phones.asked(1, "go_on", party.turn)
	eq(party.paused, false, "go_on")
	phones.asked(1, "skip", party.turn)
	eq(party.phase, Party.Phase.BOARD, "skip")
	phones.asked(1, "next", party.turn)
	eq(party.phase, Party.Phase.CARD, "next")
	phones.asked(1, "end", party.turn)
	eq(party.phase, Party.Phase.END, "end")
	phones.asked(1, "again", party.turn)
	eq(party.phase, Party.Phase.CARD, "again")
	phones.asked(1, "end", party.turn)
	phones.asked(1, "fresh", party.turn)
	eq(party.phase, Party.Phase.LOBBY, "fresh")


func test_an_ask_for_an_old_turn_does_nothing() -> void:
	_room(1)
	phones.asked(1, "ready", 0)
	phones.asked(1, "start", 0)
	eq(party.turn, 1, "turn on the card")
	phones.asked(1, "end", 0)
	eq(party.phase, Party.Phase.CARD, "phase")


func test_nothing_an_ask_holds_does_anything_wrong() -> void:
	_room(1)
	phones.asked(1, "ready", 0)
	phones.asked(1, "dance", 0)
	phones.asked(1, "", -5)
	phones.asked(99, "start", 0)
	phones.asked(0, "start", 0)
	# The big screen's number: a phone that carried it would start without anybody being asked.
	phones.asked(Party.SCREEN, "start", 0)
	phones.asked(Party.NOBODY, "start", 0)
	eq(party.players.size(), 1, "players")
	eq(party.phase, Party.Phase.LOBBY, "phase")
	eq(party.players.size() == 1 and party.players[0].ready, true, "still ready")
