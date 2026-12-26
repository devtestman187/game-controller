## The rules of a board with a shelf: every piece starts on it, a hand pulls one out, and a piece let go over the shelf
## goes back to its own cell. Field units; the shelf is made by hand. Today's reach is 2.6 * 1.3 = 3.38.
extends "res://tests/case.gd"

const Board := preload("res://scripts/shape/shape_board.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const Frames := preload("res://scripts/shape/shape_frames.gd")
const Shelf := preload("res://scripts/shape/shape_shelf.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")

## Three cells of 10: two in the first row, one below the first. By cell, pieces 1, 0 and 2.
const CELLS: Array[Rect2] = [Rect2(101, 21, 10, 10), Rect2(113, 21, 10, 10), Rect2(101, 33, 10, 10)]
const CENTERS: Array[Vector2] = [Vector2(106, 26), Vector2(118, 26), Vector2(106, 38)]


## Three 10 x 10 squares, the first turned at the start, with targets at field (36, 33), (56, 33) and (76, 33).
func _puzzle() -> Puzzle:
	var list := PackedStringArray()
	for i in 3:
		list.append('{"id": "p%d", "shape": {"rect": [10, 10]}, "color": "red", "at": [%d, 20]%s}'
			% [i, 20 + 20 * i, ', "rotated": true' if i == 0 else ""])
	var loader := Loader.new()
	var out := loader.parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s]}' % ", ".join(list), "t")
	eq(loader.error, "", "test puzzle")
	return out


func _frames() -> Frames:
	var out := Frames.new()
	var shelf := Shelf.new()
	shelf.rect = Rect2(100, 20, 24, 24)
	shelf.cells = CELLS.duplicate()
	shelf.pieces = [1, 0, 2]
	out.shelf = shelf
	out.field = out.board_frame.merge(shelf.rect)
	return out


func _board(frames: Frames = null) -> Board:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return Board.new(_puzzle(), rng, _frames() if frames == null else frames)


func _press(board: Board, hand: int = 0) -> void:
	var controls: Array[Controls] = []
	for i in board.hands.size():
		var one := Controls.new()
		one.grab = i == hand
		controls.append(one)
	board.step_hands(0.1, controls)
	var none: Array[Controls] = []
	for i in board.hands.size():
		none.append(Controls.new())
	board.step_hands(0.1, none)


## Takes the piece of the cell and carries it, by hand, to a place.
func _carry(board: Board, cell: int, to: Vector2) -> int:
	board.pointer = CENTERS[cell]
	_press(board)
	var piece := board.held
	if piece >= 0:
		board.lies[piece].pos = to
		board.pointer = to
	return piece


func _on_shelf(board: Board, piece: int, at: Vector2, what: String) -> void:
	eq(board.lies[piece].state, Lie.State.ON_SHELF, "%s: state" % what)
	eq(board.lies[piece].pos, at, "%s: place" % what)


func test_every_piece_starts_in_its_cell_at_the_deals_angle() -> void:
	var board := _board()
	var plain := _board(Frames.new())
	_on_shelf(board, 1, CENTERS[0], "piece 1")
	_on_shelf(board, 0, CENTERS[1], "piece 0")
	_on_shelf(board, 2, CENTERS[2], "piece 2")
	for i in 3:
		eq(board.lies[i].angle_deg, plain.lies[i].angle_deg, "angle of %d" % i)


## The round's frames name the shelf as the toy's room, far too narrow to hold a row of pieces: the angles are still
## the first drawing's, not the drawing that sticks out of it least.
func test_the_angles_do_not_depend_on_the_room_the_shelf_takes() -> void:
	for number in 8:
		var frames := _frames()
		frames.tray_frame = frames.shelf.rect
		var rng := RandomNumberGenerator.new()
		rng.seed = number
		var narrow := Board.new(_puzzle(), rng, frames)
		var again := RandomNumberGenerator.new()
		again.seed = number
		var plain := Board.new(_puzzle(), again, Frames.new())
		eq(narrow.lies[0].angle_deg, plain.lies[0].angle_deg, "angle at seed %d" % number)


## The turned piece is wider than its cell: the field is given room for it beside the shelf.
func test_grab_pulls_a_piece_from_its_cell_into_the_hand() -> void:
	var frames := _frames()
	frames.field = frames.field.grow(10.0)
	var board := _board(frames)
	var angle := board.lies[0].angle_deg
	board.pointer = CENTERS[1]
	_press(board)
	eq(board.held, 0, "held")
	eq(board.lies[0].state, Lie.State.HELD, "state")
	eq(board.lies[0].pos, CENTERS[1], "in the hand")
	eq(board.lies[0].angle_deg, angle, "angle kept")


## At (99, 26) the first cell is 2 away; at (90, 26) it is 11 away.
func test_the_board_says_which_cell_a_hand_would_take() -> void:
	var board := _board()
	board.pointer = CENTERS[2]
	eq(board.cell_for(), 2, "the cell under it")
	board.pointer = Vector2(99, 26)
	eq(board.cell_for(), 0, "the nearest within reach")
	board.pointer = Vector2(90, 26)
	eq(board.cell_for(), -1, "too far")
	board.pointer = CENTERS[0]
	_press(board)
	eq(board.cell_for(), -1, "a full hand")


## (110, 26) is in the first cell and 3 from the second; after the first piece is gone, standing on it takes nothing.
func test_standing_on_an_empty_cell_takes_nothing() -> void:
	var board := _board()
	_carry(board, 0, Vector2(40, 60))
	_press(board)
	board.pointer = Vector2(110, 26)
	eq(board.cell_for(), -1, "empty cell")
	_press(board)
	eq(board.held, -1, "nothing taken")


## A 10 x 10 piece at (94, 26) has its edge at x = 99: at (99.5, 26) it is 0.5 away, the first cell 1.5.
func test_a_loose_piece_with_a_nearer_outline_wins_over_a_cell() -> void:
	var board := _board()
	board.lies[2].state = Lie.State.LOOSE
	board.lies[2].pos = Vector2(94, 26)
	board.lies[2].angle_deg = 0.0
	board.pointer = Vector2(99.5, 26)
	eq(board.cell_for(), -1, "the piece is nearer")
	_press(board)
	eq(board.held, 2, "the loose piece")


## At (100.5, 26) the cell is 0.5 away and the piece's edge 1.5; inside the cell only a piece stood on wins.
func test_a_nearer_cell_wins_and_a_piece_stood_on_wins_over_a_cell() -> void:
	var board := _board()
	board.lies[2].state = Lie.State.LOOSE
	board.lies[2].pos = Vector2(94, 26)
	board.lies[2].angle_deg = 0.0
	board.pointer = Vector2(100.5, 26)
	eq(board.cell_for(), 0, "the cell is nearer")
	board.lies[2].pos = Vector2(104, 26)
	board.pointer = CENTERS[0]
	eq(board.cell_for(), -1, "stood on")
	_press(board)
	eq(board.held, 2, "the piece stood on")


func test_dropped_over_the_shelf_it_goes_back_to_its_own_cell_as_turned() -> void:
	var board := _board()
	var piece := _carry(board, 1, Vector2(110, 40))
	board.lies[piece].angle_deg = 123.0
	_press(board)
	_on_shelf(board, 0, CENTERS[1], "back")
	eq(board.lies[0].angle_deg, 123.0, "its new angle")


## (60, 70) is on the board and far from every target; (99, 60) is beside board and shelf.
func test_dropped_anywhere_else_it_stays_there() -> void:
	var board := _board()
	_carry(board, 0, Vector2(60, 70))
	_press(board)
	eq(board.lies[1].state, Lie.State.WRONG, "on the board")
	eq(board.lies[1].pos, Vector2(60, 70), "where it was dropped")
	_carry(board, 2, Vector2(99, 60))
	_press(board)
	eq(board.lies[2].state, Lie.State.LOOSE, "beside")
	eq(board.lies[2].pos, Vector2(99, 60), "where it was dropped")


func test_dropped_on_its_target_it_snaps_in() -> void:
	var board := _board()
	_carry(board, 0, Vector2(56.5, 33))
	_press(board)
	eq(board.lies[1].state, Lie.State.LOCKED, "locked")


func test_put_down_and_leave_follow_the_same_rule() -> void:
	var board := _board()
	_carry(board, 0, Vector2(105, 25))
	board.put_down()
	_on_shelf(board, 1, CENTERS[0], "put down over the shelf")
	_carry(board, 0, Vector2(40, 60))
	board.put_down()
	eq(board.lies[1].state, Lie.State.LOOSE, "put down elsewhere")
	eq(board.lies[1].pos, Vector2(40, 60), "where it was")
	_carry(board, 2, Vector2(120, 40))
	board.leave(0)
	_on_shelf(board, 2, CENTERS[2], "left over the shelf")


## The field ends at the shelf's right, 124; the pointer stays 2.6 inside it.
func test_a_hand_walks_over_the_shelf_and_carries_over_it() -> void:
	var board := _board()
	board.pointer = Vector2(90, 30)
	var controls := Controls.new()
	controls.move = Vector2.RIGHT
	for i in 20:
		board.step(0.1, controls)
	check(absf(board.pointer.x - 121.4) < 0.01, "walked to %s" % board.pointer.x)


## The second hand's frame moved on to the filled cell nearest to it, which its press takes.
func test_two_hands_cannot_take_one_piece() -> void:
	var nearest: Dictionary[Vector2, int] = {CENTERS[0] + Vector2(1, 0): 0, CENTERS[0] + Vector2(0, 1): 2}
	for pointer in nearest:
		var board := _board()
		board.seat_hands(2)
		board.hands[0].pointer = pointer
		board.hands[1].pointer = pointer
		_press(board, 0)
		_press(board, 1)
		eq([board.hands[0].held, board.hands[1].held], [1, nearest[pointer]], "held, both at %s" % pointer)
