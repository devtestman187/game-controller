## A match of one or two boards: the same tray, one clock and every ending. Steps are 1/16 s, which adds up exactly,
## so 30 s are 480 steps. Positions are field units; targets at [20 + 20 i, 20] lie at (36 + 20 i, 33).
extends "res://tests/case.gd"

const Match := preload("res://scripts/shape/shape_match.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Done := preload("res://scripts/shape/shape_done.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const ShapeEvent := preload("res://scripts/shape/shape_event.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const STEP_S := 0.0625
const AWAY_STEPS := 480
## Six pieces that are each their own kind, so only the right one fills a target.
const PIECES := 6


func _puzzle(pieces: int = PIECES) -> Puzzle:
	var list := PackedStringArray()
	for i in pieces:
		list.append('{"id": "p%d", "shape": {"rect": [%d, 8]}, "color": "red", "at": [%d, 20], "rotated": true}'
			% [i, 6 + 2 * i, 10 + 12 * i])
	var loader := Loader.new()
	var puzzle := loader.parse('{"id": "t", "name": "t", "level": "hard", "pieces": [%s]}' % ", ".join(list), "t")
	eq(loader.error, "", "test puzzle")
	return puzzle


func _match(side_of: Array[int], clock_s: float = 120.0, pieces: int = PIECES) -> Match:
	var tuning := Tuning.new()
	tuning.clock_s = clock_s
	var out := Match.new(_puzzle(pieces), 7, PackedInt32Array(side_of), tuning)
	var sides: int = side_of.max() + 1
	eq(out.boards.size(), sides, "boards")
	return out


func _still(players: int) -> Array[Controls]:
	var out: Array[Controls] = []
	for i in players:
		out.append(Controls.new())
	return out


func _run(game: Match, players: int, steps: int) -> Array[ShapeEvent]:
	var events: Array[ShapeEvent] = []
	for i in steps:
		events.append_array(game.step(STEP_S, _still(players)))
	return events


## The first [count] pieces of a board sit in their targets.
func _fill(board: Board, count: int) -> void:
	for i in count:
		board.lies[i].state = Lie.State.LOCKED
		board.lies[i].slot = i
		board.lies[i].pos = board.target_at(i)


## The player holds the board's last piece over its target, so that the next press completes it.
func _hold_last(game: Match, player: int) -> void:
	var board := game.board_of(player)
	var last := board.lies.size() - 1
	var hand := game.hand_of(player)
	hand.held = last
	hand.grip = Vector2.ZERO
	board.lies[last].state = Lie.State.HELD
	board.lies[last].pos = board.target_at(last)
	board.lies[last].angle_deg = 0.0
	hand.pointer = board.lies[last].pos


func _press(game: Match, players: int, who: Array[int]) -> Array[ShapeEvent]:
	var controls := _still(players)
	for player in who:
		controls[player].grab = true
	return game.step(STEP_S, controls)


func _trays(game: Match) -> Array[String]:
	var out: Array[String] = []
	for board in game.boards:
		var parts := PackedStringArray()
		for lie in board.lies:
			parts.append("%s %.3f %d" % [lie.pos, lie.angle_deg, lie.layer])
		out.append(";".join(parts))
	return out


func _two(game: Match) -> bool:
	return game.boards.size() == 2


func test_both_boards_start_with_the_same_tray_from_the_seed() -> void:
	var game := _match([0, 1])
	if not _two(game):
		return
	var trays := _trays(game)
	eq(trays[1], trays[0], "the same")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var alone := Board.new(_puzzle(), rng)
	var parts := PackedStringArray()
	for lie in alone.lies:
		parts.append("%s %.3f %d" % [lie.pos, lie.angle_deg, lie.layer])
	eq(trays[0], ";".join(parts), "as a board alone with that seed")
	check(game.boards[0].lies != game.boards[1].lies and game.boards[0].twins == game.boards[1].twins,
		"own pieces, one table")


func test_the_hands_of_a_side_are_in_seat_order() -> void:
	var game := _match([0, 1, 0, 1])
	if not _two(game):
		return
	eq([game.boards[0].hands.size(), game.boards[1].hands.size()], [2, 2], "hands")
	check(game.board_of(2) == game.boards[0] and game.hand_of(2) == game.boards[0].hands[1], "player 2")
	check(game.board_of(3) == game.boards[1] and game.hand_of(3) == game.boards[1].hands[1], "player 3")


func test_one_side_is_one_board() -> void:
	var game := _match([0, 0, 0])
	eq([game.boards.size(), game.boards[0].hands.size()], [1, 3], "together")


func test_the_clock_is_the_one_given_and_time_ends_it() -> void:
	for clock: int in [90, 120, 180]:
		var game := _match([0, 1], clock)
		if not _two(game):
			return
		_run(game, 2, clock * 16 - 1)
		eq([game.phase, game.time_left_s], [Match.Phase.PLAYING, STEP_S], "%d s, a step before" % clock)
		var events := _run(game, 2, 1)
		eq([events.size(), game.phase, game.why], [1, Match.Phase.OVER, Match.Why.TIME_UP], "%d s" % clock)


func test_the_warning_seconds_tick_once_for_the_whole_match() -> void:
	var game := _match([0, 1], 30.0)
	if not _two(game):
		return
	var ticks := 0
	for event in _run(game, 2, 30 * 16 - 1):
		ticks += int(event.kind == ShapeEvent.Kind.TICK)
	# The shown second changes on leaving 15 s only once 14 is reached: 14 down to 1.
	eq(ticks, 14, "ticks")


func test_no_hand_reaches_the_other_board() -> void:
	var game := _match([0, 1])
	if not _two(game):
		return
	var left := game.boards[0]
	left.lies[0].state = Lie.State.LOOSE
	left.lies[0].pos = Vector2(60, 70)
	game.boards[1].lies[0].pos = Vector2(130, 40)
	game.hand_of(1).pointer = Vector2(60, 70)
	for lie in game.boards[1].lies:
		lie.state = Lie.State.LOCKED
	game.boards[1].lies[0].state = Lie.State.LOOSE
	var events := _press(game, 2, [1])
	eq([events.size(), game.hand_of(1).held], [0, -1], "nothing in reach on their own board")
	eq([left.lies[0].state, left.lies[0].pos], [Lie.State.LOOSE, Vector2(60, 70)], "the other piece stays")


func test_the_first_full_board_wins() -> void:
	var game := _match([0, 1])
	if not _two(game):
		return
	_fill(game.boards[0], 3)
	_fill(game.boards[1], PIECES - 1)
	_hold_last(game, 1)
	game.hand_of(0).held = 4
	game.boards[0].lies[4].state = Lie.State.HELD
	var events := _press(game, 2, [1])
	eq([game.phase, game.why, game.winner, game.drawn()],
		[Match.Phase.OVER, Match.Why.FULL_BOARD, 1, false], "the second side wins")
	eq(game.finish_time_s, STEP_S, "time taken")
	var kinds: Array[int] = []
	for event in events:
		kinds.append(event.kind)
	eq(kinds, [ShapeEvent.Kind.SNAP, ShapeEvent.Kind.FINISHED] as Array[int], "events")
	eq(Array(game.event_sides), [1, 1], "of the second side")
	eq([game.hand_of(0).held, game.boards[0].lies[4].state], [-1, Lie.State.LOOSE], "the other side lets go")


func test_both_boards_full_in_one_step_is_a_draw() -> void:
	var game := _match([0, 1])
	if not _two(game):
		return
	for side in 2:
		_fill(game.boards[side], PIECES - 1)
		_hold_last(game, side)
	_press(game, 2, [0, 1])
	eq([game.phase, game.why, game.winner, game.drawn()],
		[Match.Phase.OVER, Match.Why.FULL_BOARD, Match.NOBODY, true], "draw")


func test_at_time_up_more_pieces_win_and_equal_counts_draw() -> void:
	for case: Array in [[5, 5, Match.NOBODY, true], [3, 2, 0, false], [0, 1, 1, false], [0, 0, Match.NOBODY, true]]:
		var game := _match([0, 1], 30.0)
		if not _two(game):
			return
		var left: int = case[0]
		var right: int = case[1]
		_fill(game.boards[0], left)
		_fill(game.boards[1], right)
		_run(game, 2, 30 * 16)
		var want: int = case[2]
		var draw: bool = case[3]
		eq([game.why, game.winner, game.drawn()], [Match.Why.TIME_UP, want, draw], "%d against %d" % [left, right])


func test_one_board_alone_is_finished_or_not() -> void:
	var finished := _match([0, 0])
	_fill(finished.board_of(0), PIECES - 1)
	_hold_last(finished, 0)
	_press(finished, 2, [0])
	eq([finished.phase, finished.winner, finished.drawn()], [Match.Phase.OVER, 0, false], "finished")
	var not_finished := _match([0, 0], 30.0)
	_fill(not_finished.board_of(0), PIECES - 1)
	_run(not_finished, 2, 30 * 16)
	eq([not_finished.why, not_finished.winner, not_finished.drawn()],
		[Match.Why.TIME_UP, Match.NOBODY, false], "not finished")


func test_a_whole_side_away_for_30_seconds_ends_it_for_the_other() -> void:
	var game := _match([0, 1, 1])
	if not _two(game):
		return
	game.hand_of(0).pointer = Vector2(50, 50)
	game.leave(1)
	game.leave(2)
	check(game.waiting(), "waits")
	var moving := _still(3)
	moving[0].move = Vector2(1, 0)
	for i in AWAY_STEPS - 1:
		game.step(STEP_S, moving)
	eq([game.phase, game.time_left_s, game.elapsed_s], [Match.Phase.PLAYING, 120.0, 0.0], "a step before")
	eq(game.hand_of(0).pointer, Vector2(50, 50), "the other side waits too")
	game.step(STEP_S, _still(3))
	eq([game.phase, game.why, game.winner], [Match.Phase.OVER, Match.Why.AWAY, 0], "after 30 s")


func test_a_side_that_comes_back_stops_the_count() -> void:
	var game := _match([0, 1])
	if not _two(game):
		return
	game.leave(1)
	_run(game, 2, AWAY_STEPS - 1)
	game.come_back(1)
	eq(game.waiting(), false, "goes on")
	_run(game, 2, 16)
	eq(game.time_left_s, 119.0, "the clock runs again")
	game.leave(1)
	_run(game, 2, AWAY_STEPS - 1)
	eq(game.phase, Match.Phase.PLAYING, "30 s anew")
	_run(game, 2, 1)
	eq(game.winner, 0, "now")


func test_one_player_of_a_side_leaving_does_not_stop_the_match() -> void:
	var game := _match([0, 1, 1])
	if not _two(game):
		return
	_hold_last(game, 1)
	game.leave(1)
	eq([game.waiting(), game.hand_of(1).held, game.boards[1].lies[PIECES - 1].state],
		[false, -1, Lie.State.LOOSE], "goes on, the piece is put down")
	_run(game, 3, 16)
	eq(game.time_left_s, 119.0, "the clock runs")


func test_both_sides_leaving_together_is_a_draw_and_one_board_alone_is_not_finished() -> void:
	var game := _match([0, 1])
	if _two(game):
		game.leave(0)
		game.leave(1)
		_run(game, 2, AWAY_STEPS)
		eq([game.why, game.winner, game.drawn()], [Match.Why.AWAY, Match.NOBODY, true], "both gone")
	var alone := _match([0, 0])
	alone.leave(0)
	alone.leave(1)
	_run(alone, 2, AWAY_STEPS)
	eq([alone.why, alone.winner, alone.drawn()], [Match.Why.AWAY, Match.NOBODY, false], "not finished")


func test_nothing_happens_after_the_end() -> void:
	var game := _match([0, 1], 30.0)
	if not _two(game):
		return
	_run(game, 2, 30 * 16)
	var before := game.hand_of(0).pointer
	var moving := _still(2)
	moving[0].move = Vector2(1, 0)
	moving[0].grab = true
	eq(game.step(STEP_S, moving).size(), 0, "no events")
	eq([game.hand_of(0).pointer, game.elapsed_s], [before, 30.0], "still")


## The ending is handed the winners' board: its pieces in the order they were placed.
func test_the_ending_gets_the_pieces_of_a_board() -> void:
	var game := _match([0, 0], 120.0, 2)
	_fill(game.board_of(0), 1)
	game.board_of(0).placed_order.append(0)
	_hold_last(game, 0)
	_press(game, 2, [0])
	var done := Done.of_board(game.board_of(0), 3, Color.BLUE)
	eq([done.puzzle_id, done.player, done.color, done.pieces.size()], ["t", 3, Color.BLUE, 2], "what and whose")
	if done.pieces.size() == 2:
		eq([done.pieces[0].pos, done.pieces[1].pos], [Vector2(26, 33), Vector2(38, 33)], "in order")
