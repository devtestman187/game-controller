## Turn numbers, pause, and players who are away, by the plan's "Rules".
extends "res://tests/party_case.gd"


func test_the_turn_goes_up_by_one_on_every_phase_change_pause_and_go_on() -> void:
	var party := _party(1)
	eq(party.turn, 0, "new")
	_ask(party, Party.SCREEN, Asks.What.START)
	eq(party.turn, 1, "card")
	_ask(party, 1, Asks.What.PAUSE)
	eq(party.turn, 2, "pause")
	_ask(party, 1, Asks.What.GO_ON)
	eq(party.turn, 3, "go on")
	party.step(CARD_MS)
	eq(party.turn, 4, "game")
	_finish(party)
	eq(party.turn, 5, "results")
	_ask(party, 1, Asks.What.NEXT)
	eq(party.turn, 6, "board")
	_ask(party, 1, Asks.What.PAUSE)
	_ask(party, 1, Asks.What.END)
	eq(party.turn, 8, "pause, then end from the pause counts once")
	_ask(party, 1, Asks.What.AGAIN)
	eq(party.turn, 9, "again does not reset")
	eq(party.games_played, 0, "the turn is not the game number")


func test_nothing_runs_while_paused() -> void:
	var party := _at_card(1)
	party.step(2000)
	_ask(party, 1, Asks.What.PAUSE)
	party.step(60000)
	eq(party.phase, Party.Phase.CARD, "paused card")
	eq(party.is_running(), false, "running")
	_ask(party, 1, Asks.What.GO_ON)
	party.step(999)
	eq(party.phase, Party.Phase.CARD, "2000 + 999 ms")
	party.step(1)
	eq(party.phase, Party.Phase.GAME, "2000 + 1000 ms")
	_ask(party, 1, Asks.What.PAUSE)
	eq(_finish(party), false, "a result while paused")
	eq(party.phase, Party.Phase.GAME, "phase")


func test_skip_from_a_pause_is_not_paused_any_more() -> void:
	var party := _at_game(1)
	_ask(party, 1, Asks.What.PAUSE)
	var turn := party.turn
	eq(_ask(party, 1, Asks.What.SKIP), true, "skip")
	eq(party.phase, Party.Phase.BOARD, "phase")
	eq(party.paused, false, "paused")
	eq(party.turn, turn + 1, "turn")


func test_the_party_pauses_itself_when_everybody_is_away_in_a_game() -> void:
	var party := _at_game(2)
	var turn := party.turn
	party.set_here(1, false)
	party.step(0)
	eq(party.paused, false, "one still here")
	party.set_here(2, false)
	eq(party.paused, false, "not before the step: the same phone may be back within it")
	party.step(0)
	eq(party.paused, true, "nobody here")
	eq(party.paused_by, Party.NOBODY, "nobody paused it")
	eq(party.turn, turn + 1, "turn")
	party.set_here(2, true)
	eq(party.paused, true, "waits for go on")
	eq(_ask(party, 2, Asks.What.GO_ON), true, "the leader goes on")


func test_everybody_away_outside_a_game_does_not_pause() -> void:
	var party := _at_card(1)
	party.set_here(1, false)
	party.step(0)
	eq(party.paused, false, "card")
	var results := _at_game(1)
	_finish(results)
	results.set_here(1, false)
	results.step(0)
	eq(results.paused, false, "results")


func test_the_leader_is_the_first_player_here_in_seat_order() -> void:
	var party := _party(0)
	party.join(5, 1)
	party.join(2, 2)
	party.join(7, 3)
	# Numbers 1, 2, 3 sit at seats 5, 2, 7.
	eq(party.leader(), 2, "seat 2")
	party.set_here(2, false)
	eq(party.leader(), 1, "seat 5")
	party.set_here(1, false)
	party.set_here(3, false)
	eq(party.leader(), Party.NOBODY, "nobody")
	party.set_here(2, true)
	eq(party.leader(), 2, "back")


func test_a_lobby_player_away_30_s_frees_the_place() -> void:
	var party := _party(2)
	party.set_here(2, false)
	party.step(AWAY_LIMIT_MS - 1)
	eq(_numbers(party), [1, 2], "at 29999 ms")
	party.step(1)
	eq(_numbers(party), [1], "at 30000 ms")


func test_coming_back_starts_the_30_s_anew() -> void:
	var party := _party(1)
	party.set_here(1, false)
	party.step(20000)
	party.set_here(1, true)
	party.set_here(1, false)
	party.step(20000)
	eq(_numbers(party), [1], "20 s after the second leaving")


func test_in_a_party_a_place_is_kept_however_long_away() -> void:
	var party := _at_game(2)
	party.set_here(2, false)
	party.step(600000)
	eq(_numbers(party), [1, 2], "players")


func test_start_waits_for_an_away_player_who_was_not_ready_for_30_s() -> void:
	var party := _party(2)
	_ask(party, 1, Asks.What.READY)
	party.set_here(2, false)
	party.step(AWAY_LIMIT_MS - 1)
	eq(_ask(party, 1, Asks.What.START), false, "at 29999 ms")
	party.step(1)
	eq(_ask(party, 1, Asks.What.START), true, "at 30000 ms")
