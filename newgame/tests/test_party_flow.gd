## The party's way through its phases, by the plan's "Rules".
extends "res://tests/party_case.gd"


func test_a_new_party_is_an_empty_lobby_of_five_games() -> void:
	var party := _party(0)
	eq(party.phase, Party.Phase.LOBBY, "phase")
	eq(party.length, 5, "length")
	eq(party.players.size(), 0, "players")
	eq(party.paused, false, "paused")


func test_length_is_3_5_or_7_and_set_in_the_lobby_only() -> void:
	var party := _party(1)
	for length: int in [3, 7, 5]:
		eq(party.set_length(length), true, "set %d" % length)
		eq(party.length, length, "length")
	for length: int in [0, 1, 4, 6, 8]:
		eq(party.set_length(length), false, "set %d" % length)
	eq(party.length, 5, "length after refusals")
	_ask(party, Party.SCREEN, Asks.What.START)
	eq(party.set_length(7), false, "set on a card")
	eq(party.length, 5, "length on a card")


func test_a_freed_seat_takes_the_links_next_number() -> void:
	var party := _party(2)
	eq(_numbers(party), [1, 2], "numbers")
	eq(party.highest_number, 2, "highest")
	party.set_here(2, false)
	party.step(AWAY_LIMIT_MS)
	var late := party.join(2, 3)
	eq(late.number if late != null else 0, 3, "number in the freed seat")
	eq(party.highest_number, 3, "highest")


func test_a_taken_seat_a_seat_outside_1_to_8_and_a_ninth_player_are_refused() -> void:
	var party := _party(1)
	eq(party.join(1, 2) == null, true, "taken seat")
	eq(party.join(0, 2) == null, true, "seat 0")
	eq(party.join(9, 2) == null, true, "seat 9")
	var full := _party(8)
	eq(full.players.size(), 8, "eight")
	eq(full.join(5, 9) == null, true, "ninth")


func test_joining_is_only_in_the_lobby() -> void:
	var party := _at_card(1)
	eq(party.join(2, 2) == null, true, "on a card")
	eq(party.players.size(), 1, "players")


func test_the_card_lasts_3_s_and_then_the_game_starts() -> void:
	var party := _at_card(1)
	party.step(2999)
	eq(party.phase, Party.Phase.CARD, "at 2999 ms")
	party.step(1)
	eq(party.phase, Party.Phase.GAME, "at 3000 ms")


func test_the_card_waits_while_nobody_is_here() -> void:
	var party := _at_card(1)
	party.step(1000)
	party.set_here(1, false)
	party.step(60000)
	eq(party.phase, Party.Phase.CARD, "nobody here")
	eq(party.is_running(), false, "running")
	party.set_here(1, true)
	party.step(1999)
	eq(party.phase, Party.Phase.CARD, "1000 + 1999 ms")
	party.step(1)
	eq(party.phase, Party.Phase.GAME, "1000 + 2000 ms")


func test_results_and_board_never_move_on_by_themselves() -> void:
	var party := _at_game(2)
	_finish(party)
	party.step(600000)
	eq(party.phase, Party.Phase.RESULTS, "results")
	_ask(party, 1, Asks.What.NEXT)
	party.step(600000)
	eq(party.phase, Party.Phase.BOARD, "board")
	_ask(party, 1, Asks.What.NEXT)
	eq(party.phase, Party.Phase.CARD, "next from the board")


func test_a_result_is_taken_once_and_only_in_the_game() -> void:
	var party := _at_card(2)
	eq(_finish(party), false, "on the card")
	eq(_points(party), [0, 0], "points on the card")
	party.step(CARD_MS)
	eq(_finish(party), true, "in the game")
	eq(party.phase, Party.Phase.RESULTS, "phase")
	eq(party.games_played, 1, "played")
	eq(_finish(party), false, "a second time")
	# A Rally's first and second: 3 and 2.
	eq(_points(party), [3, 2], "points")
	eq(party.gains, {1: 3, 2: 2} as Dictionary[int, int], "gains")


func test_the_last_game_counts_double_and_its_results_lead_to_the_end() -> void:
	var party := _at_card(2)
	for game in 2:
		_play(party)
		_next_and_moment(party)
		_ask(party, 1, Asks.What.NEXT)
	_play(party)
	# 3 + 3 + 2 * 3 and 2 + 2 + 2 * 2.
	eq(_points(party), [12, 8], "points")
	eq(party.games_played, 3, "played")
	_next_and_moment(party)
	eq(party.phase, Party.Phase.END, "phase")
	eq(party.champions(), [1] as Array[int], "champion")


func test_equal_points_are_all_champions() -> void:
	var party := _at_card(3)
	_ask(party, 1, Asks.What.END)
	eq(party.phase, Party.Phase.END, "phase")
	# Nobody has a point: nobody wins. Equal points after a game still share it.
	eq(party.champions(), [] as Array[int], "champions")
	for player in party.players:
		player.points = 4
	eq(party.champions(), [1, 2, 3] as Array[int], "champions on equal points")


func test_skip_counts_as_played_gives_no_points_and_goes_to_the_board() -> void:
	var party := _at_game(2)
	_finish(party)
	_next_and_moment(party)
	_ask(party, 1, Asks.What.NEXT)
	eq(_ask(party, 1, Asks.What.SKIP), true, "skip on a card")
	eq(party.phase, Party.Phase.BOARD, "phase")
	eq(party.games_played, 2, "played")
	eq(_points(party), [3, 2], "points")
	eq(party.gains.size(), 0, "gains")


func test_skipping_the_last_game_ends_with_the_points_as_they_are() -> void:
	var party := _at_card(2)
	_play(party)
	_next_and_moment(party)
	_ask(party, 1, Asks.What.NEXT)
	_ask(party, 1, Asks.What.SKIP)
	_ask(party, 1, Asks.What.NEXT)
	party.step(CARD_MS)
	eq(_ask(party, 1, Asks.What.SKIP), true, "skip the third")
	eq(party.phase, Party.Phase.END, "phase")
	eq(_points(party), [3, 2], "points")


func test_play_again_keeps_players_and_length_and_goes_to_the_first_card() -> void:
	var party := _at_end(2)
	party.set_here(2, false)
	var turn := party.turn
	eq(_ask(party, 1, Asks.What.AGAIN), true, "again")
	eq(party.phase, Party.Phase.CARD, "phase")
	eq(_numbers(party), [1, 2], "players")
	eq(_points(party), [0, 0], "points")
	eq(party.games_played, 0, "played")
	eq(party.length, 3, "length")
	eq(party.turn, turn + 1, "turn")


func test_new_party_opens_the_lobby_and_keeps_who_is_here() -> void:
	var party := _party(2)
	_ask(party, 1, Asks.What.READY)
	_ask(party, 2, Asks.What.READY)
	_ask(party, 1, Asks.What.START)
	_play(party)
	_ask(party, 1, Asks.What.END)
	# One game won and lost, and ending early changes nothing: 3 and 2.
	eq(_points(party), [3, 2], "points at the end")
	party.set_here(2, false)
	var turn := party.turn
	eq(_ask(party, 1, Asks.What.FRESH), true, "fresh")
	eq(party.phase, Party.Phase.LOBBY, "phase")
	eq(_numbers(party), [1], "players")
	eq(_points(party), [0], "points")
	eq(party.games_played, 0, "played")
	eq(party.players.size() == 1 and party.players[0].ready, false, "ready again")
	eq(party.turn, turn + 1, "turn")
	eq(party.highest_number, 2, "highest")


func test_one_kind_is_played_every_game() -> void:
	var party := _at_card(1)
	for game in 3:
		eq(party.kind(), RALLY, "game %d" % game)
		_ask(party, 1, Asks.What.SKIP)
		_ask(party, 1, Asks.What.NEXT)


func test_two_kinds_take_turns_and_the_first_is_by_chance() -> void:
	var firsts: Dictionary[int, bool] = {}
	for chance_seed in 40:
		var party := _party(1, [RALLY, SHAPE], chance_seed)
		_ask(party, 1, Asks.What.READY)
		_ask(party, 1, Asks.What.START)
		var seen: Array[int] = []
		for game in 5:
			seen.append(party.kind())
			_ask(party, 1, Asks.What.SKIP)
			_ask(party, 1, Asks.What.NEXT)
		var other := SHAPE if seen[0] == RALLY else RALLY
		eq(seen, [seen[0], other, seen[0], other, seen[0]], "seed %d" % chance_seed)
		firsts[seen[0]] = true
		var twin := _party(1, [RALLY, SHAPE], chance_seed)
		_ask(twin, Party.SCREEN, Asks.What.START)
		eq(twin.kind(), seen[0], "same seed, same first")
	eq(firsts.size(), 2, "both kinds come first")


func test_a_save_is_due_at_start_and_after_each_game_or_skip_only() -> void:
	var party := _party(2)
	var saves: Array[int] = [0]
	party.save_due.connect(func() -> void: saves[0] += 1)
	_ask(party, 1, Asks.What.READY)
	_ask(party, 2, Asks.What.READY)
	eq(saves[0], 0, "in the lobby")
	_ask(party, 1, Asks.What.START)
	eq(saves[0], 1, "start")
	party.step(CARD_MS)
	_ask(party, 1, Asks.What.PAUSE)
	_ask(party, 1, Asks.What.GO_ON)
	eq(saves[0], 1, "card, game, pause, go on")
	_finish(party)
	eq(saves[0], 2, "points")
	_next_and_moment(party)
	_ask(party, 1, Asks.What.NEXT)
	eq(saves[0], 2, "board and card")
	_ask(party, 1, Asks.What.SKIP)
	eq(saves[0], 3, "skip")
	_ask(party, 1, Asks.What.END)
	eq(saves[0], 3, "end")
	_ask(party, 1, Asks.What.AGAIN)
	eq(saves[0], 4, "again is a start")


func test_a_party_built_from_saved_fields_goes_on() -> void:
	var party := _party(0)
	var player := Player.new()
	player.number = 4
	player.seat = 2
	player.points = 6
	party.players.append(player)
	party.highest_number = 5
	party.length = 3
	party.games_played = 2
	party.turn = 1010
	party.phase = Party.Phase.BOARD
	eq(party.leader(), Party.NOBODY, "everyone away")
	party.set_here(4, true)
	eq(_ask(party, 4, Asks.What.NEXT), true, "next")
	eq(party.turn, 1011, "turn")
	_play(party)
	# Alone in first place, 3, doubled in the third of three games: 6 + 6.
	eq(_points(party), [12], "points")
