## The goal page's phase between the start and the first card, and Rally as the first game.
extends "res://tests/party_case.gd"

const Told := preload("res://scripts/party/party_told.gd")


## A lobby whose party will show the goal, at the plan's 5 s unless told otherwise.
func _with_goal(count: int, kinds: Array[int] = [RALLY]) -> Party:
	var party := _party(count, kinds)
	party.goal_length_ms = Party.GOAL_MS
	party.set_length(3)
	return party


func _at_goal(count: int, kinds: Array[int] = [RALLY]) -> Party:
	var party := _with_goal(count, kinds)
	_ask(party, Party.SCREEN, Asks.What.START)
	return party


func test_the_shells_have_no_goal_page_so_start_shows_the_card_at_once() -> void:
	var party := _party(1)
	eq(party.goal_length_ms, 0, "length of the shells")
	_ask(party, Party.SCREEN, Asks.What.START)
	eq(party.phase, Party.Phase.CARD, "phase")


func test_start_shows_the_goal_for_5_s_and_then_a_whole_card() -> void:
	var party := _with_goal(2)
	var saves: Array[int] = [0]
	party.save_due.connect(func() -> void: saves[0] += 1)
	_ask(party, Party.SCREEN, Asks.What.START)
	eq(party.phase, Party.Phase.GOAL, "after the start")
	eq(saves[0], 1, "a save is due at the start")
	party.step(4999)
	eq(party.phase, Party.Phase.GOAL, "at 4999 ms")
	var turn := party.turn
	party.step(1)
	eq(party.phase, Party.Phase.CARD, "at 5000 ms")
	eq(party.turn, turn + 1, "a new turn")
	eq(party.card_ms, 0, "the card has not run yet")


func test_play_again_shows_the_goal_again() -> void:
	var party := _at_end(2)
	party.goal_length_ms = Party.GOAL_MS
	_ask(party, 1, Asks.What.AGAIN)
	eq(party.phase, Party.Phase.GOAL, "phase")


func test_go_on_does_nothing_before_1200_ms_and_moves_on_after() -> void:
	var party := _at_goal(2)
	party.step(1200)
	eq(_ask(party, 1, Asks.What.NEXT), true, "at 1200 ms")
	eq(party.phase, Party.Phase.CARD, "phase")
	var early := _at_goal(2)
	early.step(1100)
	eq(_ask(early, 1, Asks.What.NEXT), false, "at 1100 ms")
	eq(early.phase, Party.Phase.GOAL, "still the goal")


func test_a_swallowed_go_on_asks_for_a_pause_of_300_ms() -> void:
	var party := _at_goal(1)
	party.step(1100)
	_ask(party, 1, Asks.What.NEXT)
	# 100 ms after the swallowed press: past 1.2 s, but not quiet yet.
	party.step(100)
	eq(_ask(party, 1, Asks.What.NEXT), false, "100 ms after")
	party.step(300)
	eq(_ask(party, 1, Asks.What.NEXT), true, "300 ms after")


func test_only_the_leader_and_the_screen_go_on() -> void:
	var party := _at_goal(2)
	party.step(1200)
	eq(Asks.allowed(party, 2, Asks.What.NEXT), false, "not the leader")
	eq(Asks.allowed(party, 1, Asks.What.NEXT), true, "the leader")
	eq(Asks.allowed(party, Party.SCREEN, Asks.What.NEXT), true, "the screen")


func test_the_goals_time_and_its_quiet_moment_stand_still_while_paused() -> void:
	var party := _at_goal(1)
	party.step(1000)
	eq(_ask(party, 1, Asks.What.PAUSE), true, "pause")
	party.step(60000)
	eq(party.phase, Party.Phase.GOAL, "paused")
	eq(_ask(party, 1, Asks.What.NEXT), false, "no go on while paused")
	eq(_ask(party, 1, Asks.What.GO_ON), true, "the pause ends")
	eq(_ask(party, 1, Asks.What.NEXT), false, "only 1000 ms have run")
	party.step(3999)
	eq(party.phase, Party.Phase.GOAL, "1000 + 3999 ms")
	party.step(1)
	eq(party.phase, Party.Phase.CARD, "1000 + 4000 ms")


func test_the_goal_waits_for_nobody() -> void:
	var party := _at_goal(2)
	party.set_here(1, false)
	party.set_here(2, false)
	party.step(5000)
	eq(party.phase, Party.Phase.CARD, "all away")
	eq(party.paused, false, "not paused by itself")


func test_on_the_goal_nothing_is_skipped_and_the_party_can_end() -> void:
	var party := _at_goal(2)
	eq(_ask(party, 1, Asks.What.SKIP), false, "skip")
	eq(party.games_played, 0, "played")
	eq(_ask(party, 1, Asks.What.END), true, "end")
	eq(party.phase, Party.Phase.END, "phase")


func test_on_the_goal_a_phone_comes_back_and_no_new_one_joins() -> void:
	var party := _at_goal(2)
	eq(party.join(3, 3) == null, true, "a new phone")
	party.set_here(2, false)
	party.step(100)
	party.set_here(2, true)
	eq(party.player(2).here, true, "back")
	eq(party.phase, Party.Phase.GOAL, "phase")


func test_a_phone_is_told_the_goal_with_no_game_played() -> void:
	var party := _at_goal(2, [SHAPE, RALLY])
	var player := party.player(2)
	var want := {"phase": "goal", "game": 0, "games": 3, "kind": "rally", "place": 0, "points": 0, "gain": 0,
			"who": "", "can_start": false}
	for field: String in want:
		eq(Told.value(field, party, player), want[field], field)


func test_rally_is_the_first_game_and_stays_first_on_play_again() -> void:
	for chance_seed in 40:
		var party := _party(1, [SHAPE, RALLY], chance_seed)
		_ask(party, Party.SCREEN, Asks.What.START)
		# A party of five games, listed whole at Start.
		eq(party.kinds, [RALLY, SHAPE, RALLY, SHAPE, RALLY] as Array[int], "seed %d" % chance_seed)
		_ask(party, 1, Asks.What.END)
		_ask(party, 1, Asks.What.AGAIN)
		eq(party.kind(), RALLY, "again, seed %d" % chance_seed)


func test_without_rally_the_offered_order_stays() -> void:
	var party := _party(1, [SHAPE])
	_ask(party, Party.SCREEN, Asks.What.START)
	eq(party.kinds, [SHAPE, SHAPE, SHAPE, SHAPE, SHAPE] as Array[int], "kinds")
