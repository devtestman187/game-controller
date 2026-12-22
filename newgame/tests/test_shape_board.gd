## The rules of one board and one player. Positions are field units: the board starts at (16, 13), so a target at
## [20, 20] lies at (36, 33). Expected values are worked by hand from today's settings.
extends "res://tests/case.gd"

const Board := preload("res://scripts/shape/shape_board.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const ShapeEvent := preload("res://scripts/shape/shape_event.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const NEAR := 0.001
const STEP_S := 0.1
const SQUARE := '{"rect": [10, 10]}'


func _near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < NEAR, "%s: got %s, want %s" % [what, got, want])


func _at(got: Vector2, want: Vector2, what: String) -> void:
	check(got.distance_to(want) < NEAR, "%s: got %s, want %s" % [what, got, want])


func _piece(shape: String, at: Vector2, more := "") -> String:
	return '"shape": %s, "color": "red", "at": [%s, %s]%s' % [shape, at.x, at.y, more]


func _puzzle(pieces: Array[String]) -> Puzzle:
	var list := PackedStringArray()
	for i in pieces.size():
		list.append('{"id": "p%d", %s}' % [i, pieces[i]])
	var text := '{"id": "t", "name": "t", "level": "easy", "pieces": [%s]}' % ", ".join(list)
	var loader := Loader.new()
	var puzzle := loader.parse(text, "t")
	eq(loader.error, "", "test puzzle")
	return puzzle


func _board(pieces: Array[String], seed_value := 1) -> Board:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return Board.new(_puzzle(pieces), rng)


func _lay(board: Board, i: int, at: Vector2, angle := 0.0) -> void:
	board.lies[i].state = Lie.State.LOOSE
	board.lies[i].pos = at
	board.lies[i].angle_deg = angle


func _controls(move := Vector2.ZERO, turn := 0, stick := 0.0, grab := false) -> Controls:
	var controls := Controls.new()
	controls.move = move
	controls.turn_buttons = turn
	controls.turn_stick = stick
	controls.grab = grab
	return controls


## One press and release of the grab button; the events of the press.
func _tap(board: Board) -> Array[ShapeEvent]:
	var events := board.step(STEP_S, _controls(Vector2.ZERO, 0, 0.0, true))
	board.step(STEP_S, _controls())
	return events


func _kinds(events: Array[ShapeEvent]) -> Array[int]:
	var kinds: Array[int] = []
	for event in events:
		kinds.append(event.kind)
	return kinds


## A board whose one piece, a square with its target at (36, 33), is in hand with its middle at [at].
func _holding(shape: String, at: Vector2, angle := 0.0) -> Board:
	var board := _board([_piece(shape, Vector2(20, 20))])
	_lay(board, 0, Vector2(60, 50))
	board.pointer = Vector2(60, 50)
	_tap(board)
	eq(board.held, 0, "picked up for the case")
	board.lies[0].pos = at
	board.lies[0].angle_deg = angle
	return board


func test_the_deal_lays_rows_in_the_tray_tallest_first() -> void:
	var board := _board([_piece('{"rect": [30, 10]}', Vector2(20, 20)), _piece('{"rect": [10, 20]}', Vector2(40, 20)),
		_piece('{"rect": [30, 8]}', Vector2(60, 20))])
	# Tray (102, 13, 54 x 72), gap 2. The 10 x 20 starts at (104, 15); the 30 x 10 follows at x 116; the 30 x 8
	# would reach 178, past 154, so it starts a row under the 20 high one, at y 37.
	_at(board.lies[1].pos, Vector2(109, 25), "tallest")
	_at(board.lies[0].pos, Vector2(131, 20), "second")
	_at(board.lies[2].pos, Vector2(119, 41), "new row")
	eq([board.lies[1].layer, board.lies[0].layer, board.lies[2].layer], [0, 1, 2], "layers in the order laid")
	for lie in board.lies:
		eq(lie.state, Lie.State.TRAY, "in the tray")
		_near(lie.angle_deg, 0, "a piece that is not turned starts at its target angle")
	eq(board.held, -1, "nothing in hand")
	_at(board.pointer, Vector2(8, 49), "pointer beside the board, at its middle height")


func test_a_turned_piece_starts_at_least_the_levels_angle_off() -> void:
	var turned := ', "rotated": true'
	for seed_value in 20:
		var board := _board([_piece('{"rect": [8, 12]}', Vector2(20, 20), turned),
			_piece('{"polygon": [[-19, 9], [0, -9], [19, 9]]}', Vector2(50, 20), turned),
			_piece('{"circle": 5}', Vector2(60, 50), turned)], seed_value)
		# Easy is 30 degrees; a rectangle is at most 90 off, a shape with no symmetry 180.
		var door := Outline.angle_error_deg(board.lies[0].angle_deg, 0, 180)
		check(door >= 30 - NEAR and door <= 90 + NEAR, "door off by %s" % door)
		var roof := Outline.angle_error_deg(board.lies[1].angle_deg, 0, 360)
		check(roof >= 30 - NEAR, "roof off by %s" % roof)
		_near(board.lies[2].angle_deg, 0, "a circle is never turned")


func test_the_same_seed_deals_the_same_and_another_seed_does_not() -> void:
	var piece := _piece('{"rect": [8, 12]}', Vector2(20, 20), ', "rotated": true')
	_near(_board([piece], 7).lies[0].angle_deg, _board([piece], 7).lies[0].angle_deg, "same seed")
	check(_board([piece], 7).lies[0].angle_deg != _board([piece], 8).lies[0].angle_deg, "another seed")


func test_a_piece_is_taken_within_the_reach_and_not_past_it() -> void:
	# The reach is 2.6 * 1.3 = 3.38 from the outline; the square's left side is at x 55.
	for case: Array in [[51.7, 0], [51.5, -1]]:
		var board := _board([_piece(SQUARE, Vector2(20, 20))])
		_lay(board, 0, Vector2(60, 50))
		var x: float = case[0]
		board.pointer = Vector2(x, 50)
		var events := _tap(board)
		eq(board.held, case[1], "held from x %s" % x)
		eq(events.size(), 1 if board.held == 0 else 0, "events from x %s" % x)


func test_from_below_the_body_over_the_pointer_reaches_too() -> void:
	# The body is 1.35 * 3.38 = 4.563 above the pointer; the square's bottom is at y 55.
	for case: Array in [[62.86, 0], [63.06, -1]]:
		var board := _board([_piece(SQUARE, Vector2(20, 20))])
		_lay(board, 0, Vector2(60, 50))
		var y: float = case[0]
		board.pointer = Vector2(60, y)
		_tap(board)
		eq(board.held, case[1], "held from y %s" % y)


func test_the_nearest_outline_is_taken_though_its_middle_is_farther() -> void:
	var board := _board([_piece('{"rect": [40, 4]}', Vector2(20, 20)), _piece('{"rect": [4, 4]}', Vector2(40, 20))])
	_lay(board, 0, Vector2(40, 50))
	_lay(board, 1, Vector2(63, 50))
	# 0.2 past the plank's end at x 60, 0.8 short of the tile's side at x 61.
	board.pointer = Vector2(60.2, 50)
	var events := _tap(board)
	eq(board.held, 0, "the plank")
	eq(_kinds(events), [ShapeEvent.Kind.PICKUP] as Array[int], "pickup")
	eq(events[0].piece, 0, "the event names the piece")
	eq(board.lies[0].state, Lie.State.HELD, "state")


func test_of_two_equally_near_the_top_one_is_taken() -> void:
	var board := _board([_piece(SQUARE, Vector2(20, 20)), _piece(SQUARE, Vector2(50, 20))])
	_lay(board, 0, Vector2(60, 50))
	_lay(board, 1, Vector2(66, 50))
	board.lies[0].layer = 5
	board.lies[1].layer = 4
	board.pointer = Vector2(63, 62)
	_tap(board)
	eq(board.held, 0, "the higher layer")


func test_the_piece_under_the_pointer_beats_a_higher_one_touching_the_body() -> void:
	var board := _board([_piece(SQUARE, Vector2(20, 20)), _piece(SQUARE, Vector2(50, 20))])
	_lay(board, 0, Vector2(60, 50))
	_lay(board, 1, Vector2(60, 39.5))
	board.lies[1].layer = 9
	# The pointer is in the lower square; the body at y 42.4 is in the upper one.
	board.pointer = Vector2(60, 47)
	_tap(board)
	eq(board.held, 0, "the piece stood on")


func test_a_held_button_acts_once() -> void:
	var board := _board([_piece(SQUARE, Vector2(20, 20))])
	_lay(board, 0, Vector2(60, 50))
	board.pointer = Vector2(60, 50)
	board.step(STEP_S, _controls(Vector2.ZERO, 0, 0.0, true))
	var again := board.step(STEP_S, _controls(Vector2.ZERO, 0, 0.0, true))
	eq(board.held, 0, "still in hand")
	eq(again.size(), 0, "no second action")


func test_the_pointer_moves_48_a_second_and_stays_in_the_field() -> void:
	var board := _board([_piece(SQUARE, Vector2(20, 20))])
	board.step(STEP_S, _controls(Vector2(1, 0)))
	_at(board.pointer, Vector2(12.8, 49), "full push")
	board.step(STEP_S, _controls(Vector2(0.5, 0)))
	_at(board.pointer, Vector2(15.2, 49), "half push")
	board.step(STEP_S, _controls(Vector2(3, 4)))
	_at(board.pointer, Vector2(18.08, 52.84), "a push over 1 counts as 1")
	for i in 30:
		board.step(STEP_S, _controls(Vector2(-1, -1)))
	# Radius 2.6, under the strip that ends at y 10.
	_at(board.pointer, Vector2(2.6, 12.6), "corner")


func test_a_long_step_counts_as_a_tenth_of_a_second() -> void:
	var board := _board([_piece(SQUARE, Vector2(20, 20))])
	board.step(2.0, _controls(Vector2(1, 0)))
	_at(board.pointer, Vector2(12.8, 49), "clamped step")
	board.step(-1.0, _controls(Vector2(1, 0)))
	_at(board.pointer, Vector2(12.8, 49), "no step back")


func test_a_carried_piece_keeps_the_grab_and_stops_at_the_edge() -> void:
	var board := _board([_piece(SQUARE, Vector2(20, 20))])
	_lay(board, 0, Vector2(60, 50))
	board.pointer = Vector2(57, 50)
	_tap(board)
	board.step(STEP_S, _controls(Vector2(1, 0)))
	_at(board.lies[0].pos, Vector2(64.8, 50), "piece")
	_at(board.pointer, Vector2(61.8, 50), "pointer 3 left of it")
	for i in 40:
		board.step(STEP_S, _controls(Vector2(-1, 0)))
	_at(board.lies[0].pos, Vector2(5, 50), "the whole piece stays in the field")
	_at(board.pointer, Vector2(2.6, 50), "pointer at its own edge")


func test_the_turn_buttons_turn_a_held_piece_180_degrees_a_second() -> void:
	var board := _holding(SQUARE, Vector2(60, 50))
	board.step(STEP_S, _controls(Vector2.ZERO, 1))
	_near(board.lies[0].angle_deg, 18, "clockwise")
	board.step(STEP_S, _controls(Vector2.ZERO, -1))
	board.step(STEP_S, _controls(Vector2.ZERO, -1))
	_near(board.lies[0].angle_deg, 342, "back past zero")


func test_the_turn_stick_starts_past_its_dead_zone() -> void:
	# Full push is 180 * 1.5 = 270 a second; 0.575 is half way from 0.15 to 1.
	for case: Array in [[0.15, 0.0], [0.575, 13.5], [1.0, 27.0], [-1.0, 333.0]]:
		var board := _holding(SQUARE, Vector2(60, 50))
		var stick: float = case[0]
		var want: float = case[1]
		board.step(STEP_S, _controls(Vector2.ZERO, 0, stick))
		_near(board.lies[0].angle_deg, want, "stick %s" % stick)


func test_turning_with_empty_hands_turns_nothing() -> void:
	var board := _board([_piece(SQUARE, Vector2(20, 20))])
	_lay(board, 0, Vector2(8, 49))
	board.step(STEP_S, _controls(Vector2.ZERO, 1, 1.0))
	_near(board.lies[0].angle_deg, 0, "not held")


func test_turning_at_the_edge_pushes_the_piece_back_in() -> void:
	var board := _holding('{"rect": [30, 4]}', Vector2(2, 50), 90)
	for i in 5:
		board.step(STEP_S, _controls(Vector2.ZERO, -1))
	_near(board.lies[0].angle_deg, 0, "lying flat")
	_near(board.lies[0].pos.x, 15, "half its length from the edge")


func test_a_drop_near_enough_snaps_and_past_it_stays_wrong() -> void:
	# 0.25 of the square's size 14.142 is 3.536.
	var board := _holding(SQUARE, Vector2(39.5, 33))
	var events := _tap(board)
	eq(_kinds(events), [ShapeEvent.Kind.SNAP] as Array[int], "3.5 off")
	eq(board.lies[0].state, Lie.State.LOCKED, "locked")
	eq(board.lies[0].slot, 0, "slot")
	_at(board.lies[0].pos, Vector2(36, 33), "moved onto the target")
	eq(board.placed_count(), 1, "placed")
	eq(board.held, -1, "let go")
	board = _holding(SQUARE, Vector2(39.6, 33))
	events = _tap(board)
	eq(_kinds(events), [ShapeEvent.Kind.WRONG] as Array[int], "3.6 off")
	eq(board.lies[0].state, Lie.State.WRONG, "marked")
	_at(board.lies[0].pos, Vector2(39.6, 33), "stays where it was put")
	eq(board.placed_count(), 0, "not placed")


func test_a_circle_snaps_within_a_quarter_of_its_diameter() -> void:
	for case: Array in [[38.4, Lie.State.LOCKED], [38.6, Lie.State.WRONG]]:
		var x: float = case[0]
		var board := _holding('{"circle": 5}', Vector2(x, 33), 77)
		_tap(board)
		eq(board.lies[0].state, case[1], "from x %s" % x)


func test_the_angle_limit_is_15_degrees_counting_the_symmetry() -> void:
	for case: Array in [[15.0, Lie.State.LOCKED, 0.0], [16.0, Lie.State.WRONG, 16.0], [100.0, Lie.State.LOCKED, 90.0]]:
		var angle: float = case[0]
		var want: float = case[2]
		var board := _holding(SQUARE, Vector2(36, 33), angle)
		_tap(board)
		eq(board.lies[0].state, case[1], "at %s degrees" % angle)
		_near(board.lies[0].angle_deg, want, "angle after %s" % angle)


func test_a_drop_off_the_board_is_neither_right_nor_wrong() -> void:
	# The board is x 16 to 96.
	for case: Array in [[120.0, Lie.State.LOOSE, 0], [96.0, Lie.State.LOOSE, 0], [95.9, Lie.State.WRONG, 1]]:
		var x: float = case[0]
		var board := _holding(SQUARE, Vector2(x, 50))
		var events := _tap(board)
		eq(board.lies[0].state, case[1], "at x %s" % x)
		eq(events.size(), case[2], "events at x %s" % x)


func test_a_dropped_piece_lies_on_top() -> void:
	var board := _board([_piece(SQUARE, Vector2(20, 20)), _piece('{"rect": [4, 4]}', Vector2(50, 20))])
	_lay(board, 0, Vector2(60, 50))
	board.pointer = Vector2(60, 50)
	_tap(board)
	_tap(board)
	# The deal used layers 0 and 1.
	eq(board.lies[0].layer, 2, "layer")


func test_a_wrong_piece_can_be_taken_again_and_a_placed_one_cannot() -> void:
	var board := _holding(SQUARE, Vector2(60, 50))
	_tap(board)
	board.pointer = Vector2(60, 50)
	eq(_kinds(_tap(board)), [ShapeEvent.Kind.PICKUP] as Array[int], "wrong piece taken again")
	board.lies[0].pos = Vector2(36, 33)
	_tap(board)
	board.pointer = Vector2(36, 33)
	eq(_tap(board).size(), 0, "placed piece stays")
	eq(board.held, -1, "nothing in hand")


func test_a_piece_fills_any_target_of_its_twin_but_only_while_free() -> void:
	var board := _board([_piece(SQUARE, Vector2(20, 20)), _piece(SQUARE, Vector2(50, 20))])
	_lay(board, 0, Vector2(66, 33))
	board.pointer = Vector2(66, 33)
	_tap(board)
	_tap(board)
	eq(board.lies[0].slot, 1, "snapped into the other square's target")
	_lay(board, 1, Vector2(90, 70))
	board.pointer = Vector2(90, 70)
	_tap(board)
	board.lies[1].pos = Vector2(66, 33)
	eq(_kinds(_tap(board)), [ShapeEvent.Kind.WRONG] as Array[int], "target taken")


func test_a_twin_on_its_side_snaps_turned() -> void:
	var board := _board([_piece('{"rect": [8, 12]}', Vector2(20, 20)), _piece('{"rect": [12, 8]}', Vector2(50, 20))])
	_lay(board, 0, Vector2(66, 33), 85)
	board.pointer = Vector2(66, 33)
	_tap(board)
	_tap(board)
	eq(board.lies[0].slot, 1, "the lying rectangle's target")
	_near(board.lies[0].angle_deg, 90, "turned to fit")


func test_another_shape_on_a_target_is_wrong() -> void:
	var board := _board([_piece(SQUARE, Vector2(20, 20)), _piece('{"circle": 5}', Vector2(50, 20))])
	_lay(board, 0, Vector2(66, 33))
	board.pointer = Vector2(66, 33)
	_tap(board)
	eq(_kinds(_tap(board)), [ShapeEvent.Kind.WRONG] as Array[int], "square on the circle's target")
