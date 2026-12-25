## Who may ask what in which phase, by the plan's "Rules" and "Messages".
extends "res://tests/party_case.gd"

## Everything that can be asked, in the order of the plan's "Messages".
const EVERY: Array[Asks.What] = [
	Asks.What.READY, Asks.What.UNREADY, Asks.What.START, Asks.What.NEXT, Asks.What.PAUSE,
	Asks.What.GO_ON, Asks.What.SKIP, Asks.What.END, Asks.What.AGAIN, Asks.What.FRESH,
]


## What this actor would be allowed to ask right now.
func _open(party: Party, actor: int) -> Array[Asks.What]:
	var open: Array[Asks.What] = []
	for what in EVERY:
		if Asks.allowed(party, actor, what):
			open.append(what)
	return open


func _expect(party: Party, wanted: Array, where: String) -> void:
	# Player 1 leads, player 2 does not.
	var actors: Array[int] = [1, 2, Party.SCREEN]
	for i in actors.size():
		eq(_open(party, actors[i]), wanted[i], "%s, actor %d" % [where, actors[i]])


func test_in_the_lobby() -> void:
	var party := _party(2)
	var w := Asks.What
	_expect(party, [[w.READY, w.UNREADY], [w.READY, w.UNREADY], [w.START]], "lobby")


func test_on_a_card_and_in_a_game() -> void:
	var w := Asks.What
	var lead: Array = [w.PAUSE, w.SKIP, w.END]
	_expect(_at_card(2), [lead, [w.PAUSE], lead], "card")
	_expect(_at_game(2), [lead, [w.PAUSE], lead], "game")


func test_at_results_and_the_board() -> void:
	var w := Asks.What
	var lead: Array = [w.NEXT, w.PAUSE, w.END]
	var party := _at_game(2)
	_finish(party)
	_expect(party, [lead, [w.PAUSE], lead], "results")
	_ask(party, 1, Asks.What.NEXT)
	_expect(party, [lead, [w.PAUSE], lead], "board")


func test_at_the_end() -> void:
	var w := Asks.What
	var lead: Array = [w.AGAIN, w.FRESH]
	_expect(_at_end(2), [lead, [], lead], "end")


func test_while_paused_the_pauser_and_the_leader_go_on() -> void:
	var w := Asks.What
	var party := _at_game(3)
	_ask(party, 2, Asks.What.PAUSE)
	eq(party.paused_by, 2, "pauser")
	var lead: Array = [w.GO_ON, w.SKIP, w.END]
	_expect(party, [lead, [w.GO_ON], lead], "paused game")
	eq(_open(party, 3), [] as Array[Asks.What], "another player")
	party.set_here(2, false)
	eq(_ask(party, 3, Asks.What.GO_ON), false, "another player, pauser away")
	eq(_ask(party, 1, Asks.What.GO_ON), true, "the leader, pauser away")
	eq(party.paused, false, "goes on")


func test_paused_at_the_board_there_is_no_next_and_no_skip() -> void:
	var w := Asks.What
	var party := _at_game(2)
	_finish(party)
	_ask(party, 1, Asks.What.NEXT)
	_ask(party, Party.SCREEN, Asks.What.PAUSE)
	eq(party.paused_by, Party.SCREEN, "pauser")
	var lead: Array = [w.GO_ON, w.END]
	_expect(party, [lead, [], lead], "paused board")


func test_an_away_player_and_a_stranger_may_ask_nothing() -> void:
	var party := _at_card(2)
	party.set_here(1, false)
	eq(_open(party, 1), [] as Array[Asks.What], "away")
	eq(_open(party, 9), [] as Array[Asks.What], "stranger")
	eq(_open(party, Player.COMPUTER), [] as Array[Asks.What], "computer car")
	eq(_open(party, Party.NOBODY), [] as Array[Asks.What], "nobody")
	eq(_ask(party, 2, Asks.What.SKIP), true, "the next one leads")


func test_only_a_request_with_the_current_turn_is_taken() -> void:
	var party := _at_game(2)
	_finish(party)
	var turn := party.turn
	eq(Asks.take(party, 1, Asks.What.NEXT, turn - 1), false, "old turn")
	eq(Asks.take(party, 1, Asks.What.NEXT, turn + 1), false, "coming turn")
	eq(party.phase, Party.Phase.RESULTS, "phase")
	eq(Asks.take(party, 1, Asks.What.NEXT, turn), true, "first tap")
	eq(Asks.take(party, Party.SCREEN, Asks.What.NEXT, turn), false, "second tap of the same turn")
	eq(party.phase, Party.Phase.REWARD, "one step only")


func test_ready_does_not_move_the_turn_so_every_player_counts() -> void:
	var party := _party(3)
	for number: int in [1, 2, 3]:
		eq(Asks.take(party, number, Asks.What.READY, 0), true, "player %d" % number)
	eq(party.turn, 0, "turn")
	eq(party.everyone_ready(), true, "everyone")
	eq(Asks.take(party, 2, Asks.What.UNREADY, 0), true, "unready")
	eq(party.everyone_ready(), false, "not everyone")
	eq(party.turn, 0, "turn")


func test_start_needs_everyone_ready_from_a_phone() -> void:
	var party := _party(2)
	_ask(party, 1, Asks.What.READY)
	eq(_ask(party, 1, Asks.What.START), false, "one not ready")
	eq(party.phase, Party.Phase.LOBBY, "phase")
	_ask(party, 2, Asks.What.READY)
	eq(_ask(party, 2, Asks.What.START), false, "not the leader")
	eq(_ask(party, 1, Asks.What.START), true, "all ready")


func test_the_big_screen_starts_with_one_player_here() -> void:
	var party := _party(2)
	party.set_here(1, false)
	eq(_ask(party, Party.SCREEN, Asks.What.START), true, "one here, none ready")
	eq(party.phase, Party.Phase.CARD, "phase")


func test_with_no_player_here_nobody_can_start() -> void:
	var empty := _party(0)
	eq(_ask(empty, Party.SCREEN, Asks.What.START), false, "empty lobby")
	var party := _party(1)
	_ask(party, 1, Asks.What.READY)
	party.set_here(1, false)
	eq(_ask(party, Party.SCREEN, Asks.What.START), false, "screen")
	eq(_ask(party, 1, Asks.What.START), false, "the away player")
	eq(party.phase, Party.Phase.LOBBY, "phase")
	var ended := _at_end(1)
	ended.set_here(1, false)
	eq(_ask(ended, Party.SCREEN, Asks.What.AGAIN), false, "play again")
