## The ways a Shape Race between two sides ends: time up with more pieces, with equal pieces, with none, and both
## pictures finished in one picture; what the big screen and each phone then say and what each tower gets.
extends "res://tests/party_shape_whole_case.gd"


func test_time_up_with_more_pieces_wins_for_that_side() -> void:
	await to_shape_match(2)
	var side := side_of(0)
	fill(side, 2)
	fill(1 - side, 1)
	match_to_results()
	var left := side == 0
	says(page.results_page, "Left wins!" if left else "Right wins!", "big screen")
	says(phones[0].pages.results, "You won!", "the side with 2")
	says(phones[1].pages.results, "They won", "the side with 1")
	_gained([3, 1], [1, 0])


func test_time_up_with_equal_pieces_is_a_draw() -> void:
	await to_shape_match(2)
	fill(0, 1)
	fill(1, 1)
	match_to_results()
	_drawn()


func test_time_up_with_nothing_placed_is_a_draw() -> void:
	await to_shape_match(2)
	match_to_results()
	_drawn()


func test_both_sides_finishing_in_one_picture_is_a_draw() -> void:
	await to_shape_match(2)
	var last := game_match().boards[0].lies.size() - 1
	var sides: Array[int] = [side_of(0), side_of(1)]
	fill(0, last)
	fill(1, last)
	for at in 2:
		if not carry(at, last):
			return
	eq(game_match().phase, Match.Phase.PLAYING, "nobody has put theirs down")
	# Both fingers on Drop before the next picture, so the host hears both in one step.
	for at in 2:
		var grab := phones[at].pages.shape.pad.grab
		press(at, grab, true)
		press(at, grab, false)
	OS.delay_msec(20)
	picture()
	eq(game_match().phase, Match.Phase.OVER, "over")
	eq([game_match().winner, game_match().why], [Match.NOBODY, Match.Why.FULL_BOARD], "both at once")
	for side in sides:
		eq(game_match().boards[side].placed_count(), last + 1, "full board")
	pictures_to(Party.Phase.RESULTS)
	go()
	_drawn()


func _drawn() -> void:
	says(page.results_page, "Draw!", "big screen")
	for at in 2:
		says(phones[at].pages.results, "Draw!", "phone %d" % at)
	_gained([2, 2], [0, 0])


## `points` and `statues` by phone.
func _gained(points: Array[int], statues: Array[int]) -> void:
	for at in 2:
		var player := player_at(at)
		eq(party().gains.get(player.number), points[at], "points of phone %d" % at)
		# The Rally before gave at most one cup or car, which names no puzzle.
		var with_puzzle := 0
		for reward in player.rewards:
			with_puzzle += 1 if reward.puzzle != "" else 0
		eq(with_puzzle, statues[at], "statues of phone %d" % at)
