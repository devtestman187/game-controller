## The phase in which sides are picked: when it comes, who stands where, what a tap does, and how it ends.
extends "res://tests/party_case.gd"

const Teams := preload("res://scripts/party/party_teams.gd")
const Told := preload("res://scripts/party/party_told.gd")

## A page's first moment, in which a press counts for nothing.
const FRESH_MS := 500
const HOUR_MS := 3600000


## A started party of a kind with teams (Shape Race only, unless other kinds are given), past the page's first moment.
func _picking(count: int, kinds: Array[int] = [SHAPE]) -> Party:
	var party := _party(count, kinds)
	party.set_length(3)
	_ask(party, Party.SCREEN, Asks.What.START)
	party.step(FRESH_MS)
	return party


func _sides(party: Party) -> Array:
	return Array(party.sides)


## The numbers of those who stand on this side.
func _on(party: Party, side: int) -> Array[int]:
	var numbers: Array[int] = []
	for i in party.sides.size():
		if party.sides[i] == side:
			numbers.append(party.players[i].number)
	return numbers


func _pick(party: Party, number: int, side: int) -> bool:
	return _ask(party, number, Asks.What.PICK_0 if side == 0 else Asks.What.PICK_1)


func test_a_kind_with_teams_has_the_phase_before_the_card() -> void:
	var party := _picking(2)
	eq(party.phase, Party.Phase.TEAMS, "phase")
	eq(party.sides.size(), 2, "a side each")
	eq(_on(party, 0).size(), 1, "one on Left")
	eq(_on(party, 1).size(), 1, "one on Right")


func test_four_players_stand_two_against_two_and_three_two_against_one() -> void:
	var four := _picking(4)
	eq([_on(four, 0).size(), _on(four, 1).size()], [2, 2], "four")
	var three := _picking(3)
	var counts := [_on(three, 0).size(), _on(three, 1).size()]
	counts.sort()
	eq(counts, [1, 2], "three")


func test_the_phase_follows_the_goal() -> void:
	var party := _party(2, [SHAPE])
	party.goal_length_ms = Party.GOAL_MS
	_ask(party, Party.SCREEN, Asks.What.START)
	eq(party.phase, Party.Phase.GOAL, "the goal first")
	party.next_step()
	eq(party.phase, Party.Phase.TEAMS, "then the sides")


## Two kinds take turns and the Rally, which has places, is first and last: Rally, Shape Race, Rally.
func test_a_rally_has_no_phase_and_no_sides_and_the_board_leads_to_it() -> void:
	var party := _picking(2, [RALLY, SHAPE])
	eq(party.phase, Party.Phase.CARD, "a Rally goes to its card")
	eq(_sides(party), [], "no sides")
	_play(party)
	_next_and_moment(party)
	eq(party.phase, Party.Phase.BOARD, "board")
	_ask(party, 1, Asks.What.NEXT)
	eq(party.phase, Party.Phase.TEAMS, "the Shape Race's sides")


func test_one_player_and_one_team_skip_the_phase_with_everybody_on_one_side() -> void:
	var alone := _picking(1)
	eq(alone.phase, Party.Phase.CARD, "one player")
	eq(_sides(alone), [0], "one board")
	var together := _party(3, [SHAPE])
	together.one_team = true
	_ask(together, Party.SCREEN, Asks.What.START)
	eq(together.phase, Party.Phase.CARD, "one team")
	eq(_sides(together), [0, 0, 0], "one board")


## Three games of four players: there are three pairings, so player 1 has each of the others once.
func test_each_shape_race_deals_new_partners() -> void:
	var party := _picking(4)
	var partners: Array[int] = []
	for game in 3:
		eq(party.phase, Party.Phase.TEAMS, "game %d" % game)
		var mine := _on(party, party.sides[0])
		mine.erase(1)
		partners.append_array(mine)
		party.skip()
		if game < 2:
			_ask(party, Party.SCREEN, Asks.What.NEXT)
	partners.sort()
	eq(partners, [2, 3, 4] as Array[int], "partners of player 1")


func test_the_first_half_second_takes_no_press() -> void:
	var party := _party(3, [SHAPE])
	_ask(party, Party.SCREEN, Asks.What.START)
	var before := _sides(party)
	var lone := _on(party, 0 if _on(party, 0).size() == 1 else 1)[0]
	var mate := 1 if lone != 1 else 2
	check(not _pick(party, mate, party.sides[lone - 1]), "a pick")
	check(not _ask(party, mate, Asks.What.READY), "ready")
	check(not _ask(party, 1, Asks.What.START), "Start by a phone")
	check(not _ask(party, Party.SCREEN, Asks.What.START), "Start by the TV")
	eq(_sides(party), before, "nothing moved")
	eq(party.phase, Party.Phase.TEAMS, "still picking")
	party.step(FRESH_MS)
	check(_ask(party, Party.SCREEN, Asks.What.START), "after 0.5 s")
	eq(party.phase, Party.Phase.CARD, "the card")


## A child who taps all the time only holds up their own buttons.
func test_one_who_taps_all_the_time_holds_up_nobody_else() -> void:
	var party := _party(4, [SHAPE])
	_ask(party, Party.SCREEN, Asks.What.START)
	for i in 10:
		party.step(100)
		check(not _pick(party, 4, 0) and not _pick(party, 4, 1), "tap %d comes too soon after the last" % i)
	check(_ask(party, 2, Asks.What.READY), "another player's tap counts")
	check(_ask(party, Party.SCREEN, Asks.What.START), "and so does the TV's")
	eq(party.phase, Party.Phase.CARD, "phase")


func test_on_when_all_who_are_here_are_ready_and_not_before() -> void:
	var party := _picking(3)
	check(_ask(party, 1, Asks.What.READY), "1")
	check(_ask(party, 2, Asks.What.READY), "2")
	party.step(0)
	eq(party.phase, Party.Phase.TEAMS, "3 is not ready")
	check(_ask(party, 3, Asks.What.UNREADY), "3 unready")
	check(_ask(party, 3, Asks.What.READY), "3")
	party.step(0)
	eq(party.phase, Party.Phase.CARD, "all ready")


func test_the_readiness_of_the_lobby_does_not_count() -> void:
	var party := _party(2, [SHAPE])
	_ask(party, 1, Asks.What.READY)
	_ask(party, 2, Asks.What.READY)
	_ask(party, 1, Asks.What.START)
	party.step(FRESH_MS)
	eq(party.phase, Party.Phase.TEAMS, "picking")
	eq(party.players.map(func(p: Player) -> bool: return p.ready), [false, false], "nobody is ready yet")


func test_somebody_away_keeps_the_side_and_holds_up_nobody() -> void:
	var party := _picking(3)
	var before := _sides(party)
	party.set_here(3, false)
	eq(_sides(party), before, "the side stays")
	_ask(party, 1, Asks.What.READY)
	_ask(party, 2, Asks.What.READY)
	party.step(0)
	eq(party.phase, Party.Phase.CARD, "without 3")


func test_the_leaders_start_and_the_tvs_go_on_without_anybody_ready() -> void:
	var party := _picking(2)
	check(not _ask(party, 2, Asks.What.START), "not the leader")
	check(_ask(party, 1, Asks.What.START), "the leader")
	eq(party.phase, Party.Phase.CARD, "card")
	var screen := _picking(2)
	check(_ask(screen, Party.SCREEN, Asks.What.START), "the TV")
	eq(screen.phase, Party.Phase.CARD, "card")


## With one of two left there is nothing to pick; with nobody nothing starts, as in the lobby.
func test_fewer_than_2_here_ends_the_phase() -> void:
	var party := _picking(2)
	party.set_here(2, false)
	party.step(0)
	eq(party.phase, Party.Phase.CARD, "one here")
	var empty := _picking(2)
	empty.set_here(1, false)
	empty.set_here(2, false)
	empty.step(HOUR_MS)
	eq(empty.phase, Party.Phase.TEAMS, "nobody here")
	check(not _ask(empty, Party.SCREEN, Asks.What.START), "nobody to start for")


func test_no_clock_runs() -> void:
	var party := _picking(2)
	party.step(HOUR_MS)
	eq(party.phase, Party.Phase.TEAMS, "after an hour")
	check(not party.is_running(), "no game time")


func test_pause_skip_and_end_work() -> void:
	var party := _picking(2)
	check(_ask(party, 2, Asks.What.PAUSE), "pause")
	check(not _ask(party, 2, Asks.What.READY), "no ready while paused")
	check(not _pick(party, 2, party.sides[0]), "no pick while paused")
	check(not _ask(party, 1, Asks.What.START), "no Start while paused")
	_ask(party, 1, Asks.What.READY)
	party.step(0)
	eq(party.phase, Party.Phase.TEAMS, "paused")
	check(_ask(party, 2, Asks.What.GO_ON), "go on")
	check(not _ask(party, 2, Asks.What.SKIP), "only the leader skips")
	check(_ask(party, 1, Asks.What.SKIP), "skip")
	eq([party.phase, party.games_played], [Party.Phase.BOARD, 1], "the game counts as played")
	var ending := _picking(2)
	check(_ask(ending, 1, Asks.What.END), "end")
	eq(ending.phase, Party.Phase.END, "end")


func test_a_tap_moves_a_player_where_there_is_room() -> void:
	var party := _picking(3)
	var two_side := 0 if _on(party, 0).size() == 2 else 1
	var mover := _on(party, two_side)[0]
	var turn := party.turn
	check(_pick(party, mover, 1 - two_side), "taken")
	eq(party.sides[mover - 1], 1 - two_side, "moved")
	eq(_on(party, two_side).size(), 1, "one stays behind")
	eq(party.turn, turn, "a pick is no new turn, so others' taps still count")


## One against one: going over would empty a side, so the tap only waits for the other one.
func test_two_who_both_tap_trade_places() -> void:
	var party := _picking(2)
	var before := _sides(party)
	_pick(party, 1, 1 - party.sides[0])
	eq(_sides(party), before, "nobody's side is emptied")
	_pick(party, 2, 1 - party.sides[1])
	eq(_sides(party), [before[1], before[0]], "traded")


func test_somebody_gone_no_longer_asks_to_trade() -> void:
	var party := _picking(3)
	var full := 0 if _on(party, 0).size() == 2 else 1
	var alone := _on(party, 1 - full)[0]
	_pick(party, alone, full)
	party.set_here(alone, false)
	party.set_here(alone, true)
	var mate := _on(party, full)[0]
	_pick(party, mate, 1 - full)
	# Three may stand 1 and 2 either way round, so the mate goes over alone and the one who was gone stays.
	eq(party.sides[alone - 1], 1 - full, "stays")


func test_an_old_or_late_tap_is_dropped() -> void:
	var party := _picking(3)
	var full := 0 if _on(party, 0).size() == 2 else 1
	var mover := _on(party, full)[0]
	var what := Asks.What.PICK_1 if full == 0 else Asks.What.PICK_0
	var before := _sides(party)
	check(not Asks.take(party, mover, what, party.turn - 1), "an old turn")
	eq(_sides(party), before, "nothing moved")
	_ask(party, Party.SCREEN, Asks.What.START)
	check(not _pick(party, mover, 1 - full), "after the phase")
	eq(_sides(party), before, "nothing moved")


func test_only_a_phone_picks_and_only_left_or_right() -> void:
	var party := _picking(3)
	for what: Asks.What in [Asks.What.PICK_0, Asks.What.PICK_1]:
		check(not _ask(party, Party.SCREEN, what), "the TV picks nothing")
	for what: Asks.What in [Asks.What.PICK_2, Asks.What.PICK_3]:
		check(not _ask(party, 1, what), "no third side")


func test_a_phone_is_told_of_the_phase() -> void:
	var party := _picking(2)
	_ask(party, 2, Asks.What.READY)
	var player := party.player(2)
	eq(Told.value("phase", party, player), "teams", "phase")
	eq(Told.value("kind", party, player), "shape", "kind")
	eq(Told.value("game", party, player), 1, "game")
	eq(Told.value("ready", party, player), true, "ready")
	eq(Told.value("can_start", party, player), false, "player 2 does not lead")
	eq(Told.value("can_start", party, party.player(1)), true, "the leader")
	eq(Told.value("place", party, player), 0, "place")
	eq(Told.value("who", party, player), "", "who")


func test_again_and_new_party_forget_the_sides() -> void:
	var party := _picking(2)
	_ask(party, Party.SCREEN, Asks.What.END)
	_ask(party, Party.SCREEN, Asks.What.FRESH)
	eq(_sides(party), [], "new party")
