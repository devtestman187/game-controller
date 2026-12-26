## The reward as a phase: between the results and the board or the end, 8 s long like the card, moved on by "Next" from
## the first player or the big screen only after 1.5 s.
extends "res://tests/party_case.gd"

const Save := preload("res://scripts/party/party_save.gd")
const Told := preload("res://scripts/party/party_told.gd")

## The spec's "8 s" and "first 1.5 s".
const REWARD_MS := 8000
const DEAF_MS := 1500


## At the results of the first game, which player 1 won.
func _at_results(count: int, length: int = 3) -> Party:
	var party := _at_game(count, length)
	party.reward_length_ms = REWARD_MS
	_finish(party)
	return party


## Just come to the reward, by the leader's "Next".
func _at_reward(count: int) -> Party:
	var party := _at_results(count)
	_ask(party, 1, Asks.What.NEXT)
	return party


## At the results of the third and last game, player 1 having won all three.
func _at_last_results() -> Party:
	var party := _at_results(2)
	for game in 2:
		_ask(party, 1, Asks.What.NEXT)
		party.step(REWARD_MS)
		_ask(party, 1, Asks.What.NEXT)
		_play(party)
	return party


## A party as the app makes it, with no length set by the test.
func test_the_apps_reward_shows_for_8_s() -> void:
	var party := _at_game(2)
	_finish(party)
	_ask(party, 1, Asks.What.NEXT)
	eq(party.phase, Party.Phase.REWARD, "the reward")
	party.step(REWARD_MS - 1)
	eq(party.phase, Party.Phase.REWARD, "at 7.999 s")
	party.step(1)
	eq(party.phase, Party.Phase.BOARD, "at 8 s")


func test_next_from_the_results_of_a_won_game_shows_the_reward() -> void:
	var party := _at_results(2)
	var turn := party.turn
	eq(_ask(party, 1, Asks.What.NEXT), true, "taken")
	eq(party.phase, Party.Phase.REWARD, "the reward")
	eq(party.turn, turn + 1, "a new turn")


func test_after_the_last_game_the_reward_comes_before_the_end() -> void:
	var party := _at_last_results()
	_ask(party, 1, Asks.What.NEXT)
	eq(party.phase, Party.Phase.REWARD, "the reward first")
	party.step(REWARD_MS)
	eq(party.phase, Party.Phase.END, "then the end")


## A Shape Race nobody finished still gives everybody a 1-star floor, so its moment is shown, with no statue.
func test_a_game_nobody_won_has_its_moment_too() -> void:
	var party := _party(2, [SHAPE])
	party.reward_length_ms = REWARD_MS
	party.set_length(3)
	_ask(party, Party.SCREEN, Asks.What.START)
	past_goal(party)
	party.step(CARD_MS)
	var unfinished := Result.new()
	unfinished.kind = Result.Game.SHAPE_RACE
	unfinished.places = [1]
	party.game_done(unfinished)
	eq(party.player(2).entries.size(), 1, "a floor")
	_ask(party, 1, Asks.What.NEXT)
	eq(party.phase, Party.Phase.REWARD, "the moment")
	eq([_told(party, 1)[1], _told(party, 2)[1], _told(party, 1)[4]], [0, 0, ""], "nobody's reward")


func test_a_skipped_game_has_no_moment() -> void:
	var party := _at_game(2)
	party.reward_length_ms = REWARD_MS
	var skipped := Result.new()
	skipped.skipped = true
	party.game_done(skipped)
	_ask(party, 1, Asks.What.NEXT)
	eq(party.phase, Party.Phase.BOARD, "no reward page")


func test_the_reward_ends_by_itself_after_8_seconds() -> void:
	var party := _at_reward(2)
	party.step(7999)
	eq(party.phase, Party.Phase.REWARD, "at 7.999 s")
	party.step(1)
	eq(party.phase, Party.Phase.BOARD, "at 8 s")


func test_pause_holds_the_8_seconds() -> void:
	var party := _at_reward(2)
	party.step(3000)
	eq(_ask(party, 1, Asks.What.PAUSE), true, "paused")
	party.step(60000)
	eq(_ask(party, 1, Asks.What.GO_ON), true, "goes on")
	# 8000 - 3000 = 5000 left.
	party.step(4999)
	eq(party.phase, Party.Phase.REWARD, "1 ms left")
	party.step(1)
	eq(party.phase, Party.Phase.BOARD, "over")


func test_the_8_seconds_wait_while_nobody_is_here() -> void:
	var party := _at_reward(1)
	party.set_here(1, false)
	party.step(60000)
	eq(party.phase, Party.Phase.REWARD, "still there")
	eq(party.paused, false, "and not paused")


func test_next_is_refused_just_before_1500_ms() -> void:
	var party := _at_reward(2)
	party.step(DEAF_MS - 100)
	eq(_ask(party, 1, Asks.What.NEXT), false, "at 1.4 s")
	eq(party.phase, Party.Phase.REWARD, "still the reward")


func test_next_is_taken_at_1500_ms_and_starts_no_game() -> void:
	var party := _at_reward(2)
	party.step(DEAF_MS)
	eq(_ask(party, 1, Asks.What.NEXT), true, "at 1.5 s")
	eq(party.phase, Party.Phase.BOARD, "the board, not a card")


func test_next_in_the_last_games_reward_goes_to_the_end() -> void:
	var party := _at_last_results()
	_ask(party, 1, Asks.What.NEXT)
	party.step(DEAF_MS)
	eq(_ask(party, 1, Asks.What.NEXT), true, "taken")
	eq(party.phase, Party.Phase.END, "the end")


func test_a_press_also_waits_300_ms_after_a_swallowed_one() -> void:
	var party := _at_reward(2)
	party.step(1400)
	eq(_ask(party, 1, Asks.What.NEXT), false, "too early")
	# 1.6 s shown, but only 0.2 s after that press.
	party.step(200)
	eq(_ask(party, 1, Asks.What.NEXT), false, "too soon after it")
	party.step(300)
	eq(_ask(party, 1, Asks.What.NEXT), true, "taken")


func test_a_second_quick_next_from_the_results_leaves_the_reward() -> void:
	var party := _at_reward(2)
	eq(_ask(party, 1, Asks.What.NEXT), false, "refused")
	eq(party.phase, Party.Phase.REWARD, "showing")


func test_every_reward_has_its_own_1500_ms() -> void:
	var party := _at_reward(2)
	party.step(REWARD_MS)
	_ask(party, 1, Asks.What.NEXT)
	_play(party)
	_ask(party, 1, Asks.What.NEXT)
	eq(party.phase, Party.Phase.REWARD, "the second reward")
	eq(_ask(party, 1, Asks.What.NEXT), false, "deaf again")


func test_only_the_first_player_or_the_big_screen_moves_it_on() -> void:
	var party := _at_reward(2)
	party.step(2000)
	eq(_ask(party, 2, Asks.What.NEXT), false, "not player 2")
	eq(_ask(party, Party.SCREEN, Asks.What.NEXT), true, "the screen")


func test_skip_is_refused_and_end_is_taken_in_the_reward() -> void:
	var party := _at_reward(2)
	eq(_ask(party, 1, Asks.What.SKIP), false, "nothing to skip")
	eq(_ask(party, 1, Asks.What.END), true, "end")
	eq(party.phase, Party.Phase.END, "the end")


func test_a_restart_in_the_reward_opens_the_board_with_the_reward_there() -> void:
	var party := _at_reward(2)
	var back := Save.from_data(Save.to_data(party), RandomNumberGenerator.new())
	eq(back.phase, Party.Phase.BOARD, "the board")
	eq(back.player(1).rewards.size(), 1, "the cup")


## What player `number` is told, in the order phase, place, lead, kind, who, can_start.
func _told(party: Party, number: int) -> Array:
	var player := party.player(number)
	return ["phase", "place", "lead", "kind", "who", "can_start"].map(
			func(field: String) -> Variant: return Told.value(field, party, player))


func test_phones_are_told_whose_reward_it_is() -> void:
	var party := _at_results(2)
	party.player(1).name = "Mia"
	party.player(2).name = "Leo"
	_ask(party, 1, Asks.What.NEXT)
	eq(_told(party, 1), ["reward", 1, true, "rally", "Mia", false], "the winner")
	eq(_told(party, 2), ["reward", 0, false, "rally", "Mia", false], "the other")


func test_with_two_statues_each_winner_has_place_1_and_nobody_is_named() -> void:
	var party := _party(3, [SHAPE])
	party.reward_length_ms = REWARD_MS
	_ask(party, Party.SCREEN, Asks.What.START)
	past_goal(party)
	party.step(CARD_MS)
	var sides := Result.new()
	sides.kind = Result.Game.SHAPE_RACE
	sides.puzzle = "house"
	sides.teams = Result.Teams.SIDES
	sides.sides = [PackedInt32Array([1, 2]), PackedInt32Array([3])]
	sides.winner = 0
	party.game_done(sides)
	_ask(party, 1, Asks.What.NEXT)
	eq([_told(party, 1)[1], _told(party, 2)[1], _told(party, 3)[1]], [1, 1, 0], "places")
	eq(_told(party, 3)[4], "", "nobody named")
