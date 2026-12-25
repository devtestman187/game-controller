## The party host's side of the phones over a real server: a new party, when joining is open, the big screen's asks
## and the app going to the background.
extends "res://tests/party_host_case.gd"


func test_a_new_party_offers_rally_only_and_takes_four_phones() -> void:
	open_room(4)
	eq(hosting.party.kinds, [Result.Game.RALLY] as Array[int], "Rally only")
	eq(hosting.party.players.size(), 4, "four in")
	var fifth := arrive(join_text())
	eq(first_answer(fifth).reason, Message.FULL, "the fifth")


func test_a_phones_start_closes_joining_before_the_next_phone_is_heard() -> void:
	open_room(1)
	var leader := clients[0]
	say_ask(leader, "ready")
	check(until(func() -> bool: return hosting.party.everyone_ready()), "ready")
	var newcomer := connect_client()
	say_ask(leader, "start")
	newcomer.socket.send_text(join_text())
	newcomer.poll()
	check(got(newcomer, 1), "answered")
	eq(hosting.party.phase, Party.Phase.CARD, "started")
	eq(first_answer(newcomer).reason, Message.PARTY_ON, "the newcomer")


func test_a_party_phone_comes_back_while_joining_is_closed() -> void:
	open_room(2)
	var secret := first_answer(clients[1]).secret
	check(screen(Asks.What.START), "started")
	drop(clients[1], 2)
	var back := arrive(Codec.encode(Message.join_with_secret(secret)))
	eq(first_answer(back).type, Message.WELCOME, "welcomed")
	check(hosting.party.player(2).here, "here again")


func test_play_again_keeps_joining_closed_and_new_party_opens_it() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	check(screen(Asks.What.END), "ended")
	check(screen(Asks.What.AGAIN), "again")
	eq(first_answer(arrive(join_text())).reason, Message.PARTY_ON, "during the second party")
	check(screen(Asks.What.END), "ended")
	check(screen(Asks.What.FRESH), "new party")
	eq(first_answer(arrive(join_text())).type, Message.WELCOME, "in the new lobby")
	eq(hosting.party.players.size(), 2, "both in")


## Four phones fill the cap of 4 (CAP). One goes away in the first game; the party is played out by three skips (the
## shortest length is 3), then New party. The three still here hold 3 seats, so a newcomer is the 4th and is welcomed.
## Without New party freeing the seat of the one away, 3 + 1 = 4 holders and the newcomer is turned away as full.
func test_new_party_frees_a_dropped_players_seat_for_a_newcomer() -> void:
	open_room(4)
	check(hosting.set_length(3), "three games")
	check(screen(Asks.What.START), "started")
	drop(clients[3], 4)
	for i in 2:
		check(screen(Asks.What.SKIP), "skipped")
		check(screen(Asks.What.NEXT), "the next card")
	check(screen(Asks.What.SKIP), "the last game skipped")
	eq(hosting.party.phase, Party.Phase.END, "the party is at its end")
	check(screen(Asks.What.FRESH), "new party")
	eq(first_answer(arrive(join_text())).type, Message.WELCOME, "the newcomer is welcomed, not full")
	eq(hosting.party.players.size(), 4, "three still here and the newcomer")


func test_the_big_screen_asks_with_the_turn_it_shows() -> void:
	open_room(1)
	var shown := hosting.party.turn
	check(screen(Asks.What.START), "started")
	eq(hosting.ask(Asks.What.PAUSE, shown), false, "the old turn")
	eq(hosting.party.paused, false, "not paused")
	check(screen(Asks.What.PAUSE), "the current turn")
	eq(hosting.party.paused_by, Party.SCREEN, "by the big screen")


## Lobby and end have no game to hold up.
func test_the_background_pauses_from_card_to_board_and_nowhere_else() -> void:
	open_room(1)
	background()
	eq(hosting.party.paused, false, "lobby")
	check(screen(Asks.What.START), "started")
	_pauses("card")
	check(pictures_to(Party.Phase.GAME), "game")
	_pauses("game")
	var result := Result.new()
	result.places = [1] as Array[int]
	check(hosting.party.game_done(result), "results")
	_pauses("results")
	check(screen(Asks.What.NEXT), "board")
	_pauses("board")
	check(screen(Asks.What.END), "end")
	background()
	eq(hosting.party.paused, false, "end")


func test_the_background_leaves_a_players_pause_theirs() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	check(screen(Asks.What.PAUSE), "paused")
	var turn := hosting.party.turn
	background()
	eq(hosting.party.paused_by, Party.SCREEN, "still the big screen's")
	eq(hosting.party.turn, turn, "no new turn")


# Paused by the party itself; then the big screen goes on, for the next phase to be checked.
func _pauses(phase: String) -> void:
	background()
	eq(hosting.party.paused, true, phase)
	eq(hosting.party.paused_by, Party.NOBODY, phase + ": by the party")
	check(screen(Asks.What.GO_ON), phase + ": goes on")
