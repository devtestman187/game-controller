## Several hands on one board, in seat order. Positions are field units: the board starts at (16, 13), so a target
## at [20, 20] lies at (36, 33).
extends "res://tests/case.gd"

const Board := preload("res://scripts/shape/shape_board.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const ShapeEvent := preload("res://scripts/shape/shape_event.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const STEP_S := 0.0625
const NEAR := 0.001
const SQUARE := '{"rect": [10, 10]}'


## Pieces with targets at [20 + 30 i, 20], so in the field at (36 + 30 i, 33).
func _board(shapes: Array[String], count: int) -> Board:
	var list := PackedStringArray()
	for i in shapes.size():
		list.append('{"id": "p%d", "shape": %s, "color": "red", "at": [%d, 20]}' % [i, shapes[i], 20 + 30 * i])
	var loader := Loader.new()
	var puzzle := loader.parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s]}' % ", ".join(list), "t")
	eq(loader.error, "", "test puzzle")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var board := Board.new(puzzle, rng)
	board.seat_hands(count)
	eq(board.hands.size(), count, "hands")
	return board


func _still(count: int) -> Array[Controls]:
	var out: Array[Controls] = []
	for i in count:
		out.append(Controls.new())
	return out


## One press and release by the hands given; the events of the press.
func _tap(board: Board, seats: Array[int]) -> Array[ShapeEvent]:
	var controls := _still(board.hands.size())
	for seat in seats:
		controls[seat].grab = true
	var events := board.step_hands(STEP_S, controls)
	board.step_hands(STEP_S, _still(board.hands.size()))
	return events


func _lay(board: Board, i: int, at: Vector2) -> void:
	board.lies[i].state = Lie.State.LOOSE
	board.lies[i].pos = at
	board.lies[i].angle_deg = 0.0


func _heights(board: Board) -> Array[float]:
	var out: Array[float] = []
	for hand in board.hands:
		out.append(hand.pointer.y)
	return out


func _seated(board: Board) -> bool:
	return board.hands.size() >= 2


func test_one_hand_starts_at_the_frames_start() -> void:
	var board := _board([SQUARE], 1)
	if board.hands.size() == 1:
		eq(board.hands[0].pointer, Vector2(8, 49), "start")


## The field starts at y 10 and is 80 high; the start is at (8, 49). Hands stand 12 apart around it, so 2 are at
## 43 and 55 and 4 at 31, 43, 55 and 67.
func test_hands_start_in_seat_order_from_the_top() -> void:
	eq(_heights(_board([SQUARE], 2)), [43.0, 55.0] as Array[float], "two")
	eq(_heights(_board([SQUARE], 4)), [31.0, 43.0, 55.0, 67.0] as Array[float], "four")
	var eight := _heights(_board([SQUARE], 8))
	eq(eight.size(), 8, "eight")
	for i in eight.size():
		check(eight[i] >= 12.6 - NEAR and eight[i] <= 87.4 + NEAR, "hand %d inside the field: %s" % [i, eight[i]])
		check(i == 0 or eight[i] > eight[i - 1] + 5.0, "hand %d below the one before" % i)


func test_each_hand_takes_and_moves_its_own_piece() -> void:
	var board := _board([SQUARE, SQUARE], 2)
	if not _seated(board):
		return
	_lay(board, 0, Vector2(60, 40))
	_lay(board, 1, Vector2(90, 60))
	board.hands[0].pointer = Vector2(60, 40)
	board.hands[1].pointer = Vector2(90, 60)
	_tap(board, [0, 1])
	eq([board.hands[0].held, board.hands[1].held], [0, 1], "held")
	var controls := _still(2)
	controls[0].move = Vector2(1, 0)
	controls[1].move = Vector2(-1, 0)
	board.step_hands(STEP_S, controls)
	# 48 units a second for 1/16 s is 3 units.
	eq([board.lies[0].pos, board.lies[1].pos], [Vector2(63, 40), Vector2(87, 60)], "moved")


func test_two_hands_on_one_piece_in_one_step_give_it_to_the_lower_seat() -> void:
	var board := _board([SQUARE], 2)
	if not _seated(board):
		return
	_lay(board, 0, Vector2(60, 50))
	board.hands[0].pointer = Vector2(62, 50)
	board.hands[1].pointer = Vector2(60, 50)
	var events := _tap(board, [1, 0])
	eq([board.hands[0].held, board.hands[1].held], [0, -1], "held")
	eq(events.size(), 1, "one pickup")


func test_a_held_piece_is_not_taken_by_another_hand() -> void:
	var board := _board([SQUARE, SQUARE], 2)
	if not _seated(board):
		return
	_lay(board, 0, Vector2(60, 50))
	_lay(board, 1, Vector2(120, 50))
	board.hands[1].pointer = Vector2(60, 50)
	_tap(board, [1])
	eq(board.hands[1].held, 0, "the second hand grabs")
	board.hands[0].pointer = board.lies[0].pos
	var events := _tap(board, [0])
	eq([board.hands[0].held, board.hands[1].held, events.size()], [-1, 0, 0], "not taken from the higher seat")


func test_hands_pass_through_each_other() -> void:
	var board := _board([SQUARE], 2)
	if not _seated(board):
		return
	board.hands[0].pointer = Vector2(50, 50)
	board.hands[1].pointer = Vector2(56, 50)
	var controls := _still(2)
	controls[0].move = Vector2(1, 0)
	controls[1].move = Vector2(-1, 0)
	board.step_hands(STEP_S, controls)
	eq([board.hands[0].pointer, board.hands[1].pointer], [Vector2(53, 50), Vector2(53, 50)], "same spot")
	board.step_hands(STEP_S, controls)
	eq([board.hands[0].pointer, board.hands[1].pointer], [Vector2(56, 50), Vector2(50, 50)], "past")


func test_a_twin_cannot_fill_a_target_another_hand_has_filled() -> void:
	var board := _board([SQUARE, SQUARE], 2)
	if not _seated(board):
		return
	_lay(board, 0, Vector2(70, 60))
	_lay(board, 1, Vector2(100, 60))
	board.hands[0].pointer = Vector2(70, 60)
	board.hands[1].pointer = Vector2(100, 60)
	_tap(board, [0, 1])
	board.lies[0].pos = Vector2(36, 33)
	board.lies[1].pos = Vector2(36, 33)
	eq(board.drop_slot(1), 0, "both fit before")
	_tap(board, [0, 1])
	eq([board.lies[0].slot, board.lies[1].slot], [0, -1], "the lower seat fills it")
	eq(board.lies[1].state, Lie.State.WRONG, "the other lies wrong")


func test_a_hand_that_leaves_puts_its_piece_down_unjudged_and_comes_back_empty() -> void:
	var board := _board([SQUARE, SQUARE], 2)
	if not _seated(board):
		return
	_lay(board, 1, Vector2(70, 60))
	board.hands[1].pointer = Vector2(70, 60)
	_tap(board, [1])
	board.lies[1].pos = Vector2(66, 33)
	board.leave(1)
	eq([board.lies[1].state, board.lies[1].pos, board.hands[1].held],
		[Lie.State.LOOSE, Vector2(66, 33), -1], "put down where it is, not judged")
	eq(board.hands[1].last, Hand.Happening.DROPPED, "dropped")
	var before := board.hands[1].pointer
	var controls := _still(2)
	controls[1].move = Vector2(1, 0)
	controls[1].grab = true
	board.step_hands(STEP_S, controls)
	eq([board.hands[1].pointer, board.hands[1].held], [before, -1], "an away hand does nothing")
	board.come_back(1)
	eq([board.hands[1].held, board.hands[1].away], [-1, false], "comes back empty")


func test_a_hand_tells_what_it_holds_and_whether_it_turns() -> void:
	var board := _board([SQUARE, '{"rect": [20, 10]}'], 2)
	if not _seated(board):
		return
	_lay(board, 1, Vector2(100, 60))
	board.hands[1].pointer = Vector2(100, 60)
	_tap(board, [1])
	var hand := board.hands[1]
	eq([hand.held, hand.weight, hand.turning], [1, Hand.Weight.HEAVY, false], "held")
	var controls := _still(2)
	controls[1].turn_buttons = 1
	board.step_hands(STEP_S, controls)
	eq(hand.turning, true, "turning")
	board.step_hands(STEP_S, _still(2))
	eq(hand.turning, false, "still again")
	controls[0].turn_buttons = 1
	board.step_hands(STEP_S, controls)
	eq(board.hands[0].turning, false, "an empty hand turns nothing")


func test_a_hand_tells_the_last_thing_that_happened() -> void:
	var board := _board([SQUARE, '{"circle": 5}'], 2)
	if not _seated(board):
		return
	var hand := board.hands[1]
	eq([hand.last, hand.happenings], [Hand.Happening.NONE, 0], "nothing yet")
	_lay(board, 0, Vector2(130, 60))
	hand.pointer = Vector2(130, 60)
	_tap(board, [1])
	_tap(board, [1])
	eq([hand.last, hand.happenings], [Hand.Happening.DROPPED, 1], "off the board")
	_tap(board, [1])
	board.lies[0].pos = Vector2(66, 33)
	_tap(board, [1])
	eq([hand.last, hand.happenings], [Hand.Happening.WRONG, 2], "wrong place")
	_tap(board, [1])
	board.lies[0].pos = Vector2(36, 33)
	_tap(board, [1])
	eq([hand.last, hand.happenings], [Hand.Happening.PLACED, 3], "placed right")
	eq(board.hands[0].last, Hand.Happening.NONE, "the other hand's stays")


## Limits: light under 90 square units, heavy from 200. 9 x 9 = 81, 9 x 10 = 90, 199 x 1 = 199, 20 x 10 = 200;
## a circle of 5 has 78.5, of 8 has 201.1; the triangle with legs 30 and 20 has 300.
func test_the_weight_comes_from_the_area() -> void:
	var cases: Array[Array] = [['{"rect": [9, 9]}', 81.0, Hand.Weight.LIGHT],
		['{"rect": [9, 10]}', 90.0, Hand.Weight.MIDDLE], ['{"rect": [199, 1]}', 199.0, Hand.Weight.MIDDLE],
		['{"rect": [20, 10]}', 200.0, Hand.Weight.HEAVY], ['{"circle": 5}', 78.54, Hand.Weight.LIGHT],
		['{"circle": 8}', 201.06, Hand.Weight.HEAVY],
		['{"polygon": [[0, 0], [30, 0], [0, 20]]}', 300.0, Hand.Weight.HEAVY]]
	for case: Array in cases:
		var shape: String = case[0]
		var want: float = case[1]
		var board := _board([shape], 1)
		var area := Hand.area_of(board.puzzle.pieces[0].outline)
		check(absf(area - want) < 0.01, "%s area: got %s, want %s" % [case[0], area, case[1]])
		eq(Hand.weight_of(area), case[2], "%s weight" % case[0])


func test_each_hand_has_its_own_hint_after_10_seconds() -> void:
	var board := _board([SQUARE, '{"circle": 5}'], 2)
	if not _seated(board):
		return
	_lay(board, 1, Vector2(100, 60))
	board.hands[1].pointer = Vector2(100, 60)
	_tap(board, [1])
	# 10 s are 160 steps; taking it counted one.
	for i in 158:
		board.step_hands(STEP_S, _still(2))
	eq(board.hands[1].hint_slot, -1, "one step short")
	board.step_hands(STEP_S, _still(2))
	eq([board.hands[0].hint_slot, board.hands[1].hint_slot], [-1, 1], "after 10 s")
