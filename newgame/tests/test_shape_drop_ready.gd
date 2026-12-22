## The drop-ready query: it says where a drop would snap now, by the same rule that snaps, and changes nothing.
## A 10 x 10 square has radius sqrt(50) = 7.071, so it snaps within 0.25 * 2 * 7.071 = 3.54 units and 15 degrees.
## The target [20, 20] lies at (36, 33) in the field.
extends "res://tests/case.gd"

const Board := preload("res://scripts/shape/shape_board.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")


## Two equal squares, so that either one fits either target.
func _board() -> Board:
	var piece := '{"id": "%s", "shape": {"rect": [10, 10]}, "color": "red", "at": [%d, 20]}'
	var puzzle := Loader.new().parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s, %s]}'
		% [piece % ["a", 20], piece % ["b", 50]], "t")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return Board.new(puzzle, rng)


## Puts piece 0 in the hand at a place and angle.
func _holding(at: Vector2, angle_deg: float = 0.0) -> Board:
	var board := _board()
	board.held = 0
	board.lies[0].state = Lie.State.HELD
	board.lies[0].pos = at
	board.lies[0].angle_deg = angle_deg
	board.pointer = at
	return board


func test_an_empty_hand_is_never_ready() -> void:
	var board := _board()
	board.lies[0].pos = Vector2(36, 33)
	eq(board.drop_slot(), -1, "nothing held")


func test_ready_within_the_position_tolerance_only() -> void:
	eq(_holding(Vector2(36, 33)).drop_slot(), 0, "on the target")
	eq(_holding(Vector2(39.5, 33)).drop_slot(), 0, "3.5 units off")
	eq(_holding(Vector2(39.6, 33)).drop_slot(), -1, "3.6 units off")


func test_ready_within_the_angle_tolerance_only() -> void:
	eq(_holding(Vector2(36, 33), 15.0).drop_slot(), 0, "15 degrees off")
	eq(_holding(Vector2(36, 33), 16.0).drop_slot(), -1, "16 degrees off")


func test_a_filled_target_is_not_ready() -> void:
	var board := _holding(Vector2(36, 33))
	board.lies[1].state = Lie.State.LOCKED
	board.lies[1].slot = 0
	eq(board.drop_slot(), -1, "slot 0 is taken")


func test_the_query_changes_nothing_and_the_drop_agrees_with_it() -> void:
	var board := _holding(Vector2(66, 34))
	eq(board.drop_slot(), 1, "the other square's target")
	eq(board.held, 0, "still held")
	eq(board.lies[0].pos, Vector2(66, 34), "not moved")
	eq(board.lies[0].slot, -1, "not placed")
	var press := Controls.new()
	press.grab = true
	board.step(0.05, press)
	eq(board.lies[0].slot, 1, "the drop takes that slot")
