## The Shape Race as the party's host runs it: the match from the puzzle, the seed, the sides and the time chosen, and
## the result it gives. Points are the plan's section 3: 3 and 1, a draw 2, together 3 or 1.
extends "res://tests/party_shape_case.gd"

const Loader := preload("res://scripts/shape/shape_loader.gd")


func test_the_boards_get_the_shelf_of_the_layout_and_no_clock_runs_in_the_count() -> void:
	make(4, [0, 1, 0, 1])
	var of_match := start_and_wait()
	if of_match == null:
		return
	eq(of_match.boards.size(), 2, "two boards")
	check(game.layout != null, "a layout")
	if game.layout == null:
		return
	var shelf := of_match.boards[0].frames.shelf
	check(shelf != null and shelf == of_match.boards[1].frames.shelf, "both on the layout's shelf")
	for i in of_match.boards[0].lies.size():
		var left := of_match.boards[0].lies[i]
		var right := of_match.boards[1].lies[i]
		# The same seed: each piece in the same cell of both shelves, turned alike.
		eq([left.state, right.state], [Lie.State.ON_SHELF, Lie.State.ON_SHELF], "piece %d on the shelf" % i)
		eq([left.pos, left.angle_deg], [right.pos, right.angle_deg], "piece %d" % i)
	# 2.9 s of the 3 s count: the clock still stands at the chosen 120 s.
	pictures(29)
	eq(of_match.time_left_s, 120.0, "in the count")
	pictures(11)
	# 4 s in all, the count took 3: about 1 s of the clock is gone, within one step.
	check(of_match.time_left_s < 119.1 and of_match.time_left_s > 118.8, "clock %s" % of_match.time_left_s)


func test_the_result_of_a_full_board_gives_three_and_one() -> void:
	make(4, [0, 1, 0, 1])
	var of_match := play()
	if of_match == null:
		return
	eq(game.result(players), null, "while it runs")
	var total := of_match.boards[0].lies.size()
	fill(of_match, 0, 2)
	fill(of_match, 1, total)
	pictures(END_PICTURES)
	var result := game.result(players) as SideResult
	check(result != null and game.is_over(), "over with a result")
	if result == null:
		return
	eq([result.kind, result.teams], [Result.Game.SHAPE_RACE, Result.Teams.SIDES], "a Shape Race between sides")
	eq(result.sides, [PackedInt32Array([1, 3]), PackedInt32Array([2, 4])], "sides")
	eq([result.winner, result.finished, result.pieces], [1, true, total], "Right finished")
	eq(result.placed, PackedInt32Array([2, total]), "placed")
	eq(result.puzzle, of_match.boards[0].puzzle.id, "the statue")
	eq(Points.award(players, result, false), {1: 1, 2: 3, 3: 1, 4: 3} as Dictionary[int, int], "stars")
	Rewards.give(players, result)
	eq(players[1].rewards.map(func(reward: RefCounted) -> String: return str(reward.call("text"))),
		["statue:" + result.puzzle], "the winner's statue")


func test_time_up_with_the_same_count_is_a_draw_of_two_stars() -> void:
	make(2, [0, 1])
	var of_match := play()
	if of_match == null:
		return
	fill(of_match, 0, 1)
	fill(of_match, 1, 1)
	of_match.time_left_s = 0.01
	pictures(END_PICTURES)
	var result := game.result(players) as SideResult
	check(result != null, "over")
	if result == null:
		return
	eq([result.winner, result.finished], [Result.DRAW, false], "a draw")
	eq(Points.award(players, result, false), {1: 2, 2: 2} as Dictionary[int, int], "stars")


func test_one_team_builds_on_one_board_for_three_or_one() -> void:
	for finished: bool in [true, false]:
		# As the party tells it with "One team": everybody Left.
		make(3, [0, 0, 0])
		game.one_team = true
		var of_match := play()
		if of_match == null:
			return
		eq(of_match.boards.size(), 1, "one board")
		if finished:
			fill(of_match, 0, of_match.boards[0].lies.size())
		else:
			of_match.time_left_s = 0.01
		pictures(END_PICTURES)
		var result := game.result(players) as SideResult
		check(result != null, "over")
		if result == null:
			return
		eq([result.teams, result.finished], [Result.Teams.TOGETHER, finished], "together")
		var want := 3 if finished else 1
		eq(Points.award(players, result, false), {1: want, 2: want, 3: want} as Dictionary[int, int], "stars")
		unmount()


func test_sides_that_leave_a_board_empty_are_dealt_anew() -> void:
	make(2, [1, 1])
	var of_match := start_and_wait()
	if of_match == null:
		return
	eq(of_match.boards.size(), 2, "somebody on each side")
	eq([of_match.boards[0].hands.size(), of_match.boards[1].hands.size()], [1, 1], "one each")


func test_who_is_away_at_the_end_gets_one_star_and_no_statue() -> void:
	make(4, [0, 1, 0, 1])
	var of_match := play()
	if of_match == null:
		return
	game.gone(3)
	fill(of_match, 0, of_match.boards[0].lies.size())
	pictures(END_PICTURES)
	var result := game.result(players) as SideResult
	check(result != null, "over")
	if result == null:
		return
	eq(result.away, [3] as Array[int], "away")
	eq(Points.award(players, result, false), {1: 3, 2: 1, 3: 1, 4: 1} as Dictionary[int, int], "stars")


func test_the_same_picture_never_comes_twice_in_a_party() -> void:
	var library := Loader.new().library_ids()
	# Every picture but two is already a floor of a tower: one of those two is taken, whatever the seed.
	var left: Array[String] = [library[1], library[library.size() - 1]]
	for game_seed in 6:
		make(2, [0, 1])
		for id in library:
			if not left.has(id):
				players[0].entries.append(Entry.of(id, 1))
		var of_match := start_and_wait(game_seed)
		if of_match == null:
			return
		check(left.has(of_match.boards[0].puzzle.id), "seed %d: %s" % [game_seed, of_match.boards[0].puzzle.id])
		unmount()


func test_a_side_of_three_gets_no_picture_with_fewer_than_eight_pieces() -> void:
	# Every easy picture has 4 or 5 pieces.
	SetupFile.new().set_puzzles("easy")
	for game_seed in 6:
		make(4, [0, 0, 0, 1])
		game.read_choices()
		var of_match := start_and_wait(game_seed)
		if of_match == null:
			return
		check(of_match.boards[0].lies.size() >= 8, "%d pieces" % of_match.boards[0].lies.size())
		unmount()


func test_two_a_side_keep_the_easy_pictures_and_the_time_chosen() -> void:
	SetupFile.new().set_puzzles("easy")
	SetupFile.new().set_puzzle_time_s(90)
	make(4, [0, 0, 1, 1])
	game.read_choices()
	var of_match := start_and_wait()
	if of_match == null:
		return
	eq(of_match.boards[0].puzzle.level, "easy", "level")
	eq(of_match.limit_s, 90.0, "time")


func test_a_game_with_no_picture_to_play_is_never_started() -> void:
	make(2, [0, 1])
	game.loader.data_dir = "res://build/no_such_folder/"
	eq(game.start(players, 1), false, "never to be played")
	eq(game.under_way(), false, "nothing started")


func test_stopping_before_the_match_is_built_leaves_nothing() -> void:
	make(4, [0, 1, 0, 1])
	check(game.start(players, 3), "started")
	check(game.under_way() and game.game_match == null, "getting ready")
	game.stop()
	eq([game.under_way(), game.planned_puzzle()], [false, ""], "nothing left")
	game.ahead(players, func() -> int: return 3)
	check(game.planned_puzzle() != "", "asked for early")
	game.drop_ahead()
	eq(game.planned_puzzle(), "", "taken back")


func test_a_start_after_asking_early_takes_the_same_picture() -> void:
	make(2, [0, 1])
	game.ahead(players, func() -> int: return 11)
	var asked := game.planned_puzzle()
	check(asked != "", "a picture was picked")
	var of_match := start_and_wait(999)
	if of_match != null:
		eq(of_match.boards[0].puzzle.id, asked, "the same one")


func test_the_game_is_over_only_once_the_finished_picture_came_to_life() -> void:
	# What is on the boards at the end, and how long the big screen shows it before the results.
	for case: Array in [["finished", 6000], ["more pieces", 1500], ["draw", 1500]]:
		make(2, [0, 1])
		var of_match := play()
		if of_match == null:
			return
		match case[0]:
			"finished":
				fill(of_match, 0, of_match.boards[0].lies.size())
			"more pieces":
				fill(of_match, 0, 1)
				of_match.time_left_s = 0.01
			"draw":
				of_match.time_left_s = 0.01
		pictures(1)
		eq(of_match.phase, Match.Phase.OVER, "%s: the match is over" % case[0])
		var most: int = case[1]
		pictures(most / PICTURE_MS - 1)
		# The result is there already, for a party that leaves now.
		eq([game.result(players) != null, game.is_over()], [true, false], "%s: still shown" % case[0])
		# Who leaves now was there for the whole game.
		game.gone(2)
		game.hold(true, true)
		pictures(5)
		eq(game.is_over(), false, "%s: a pause holds it" % case[0])
		game.hold(false, true)
		pictures(1)
		var result := game.result(players) as SideResult
		check(result != null and game.is_over(), "%s: the results" % case[0])
		if result != null:
			eq(result.away, [] as Array[int], "%s: nobody was away" % case[0])
		unmount()
