## The one table of which piece fits which target, and at what angle. Expected angles are worked by hand: the
## target's own angle plus the least turn that lays the piece's outline on the target piece's.
extends "res://tests/case.gd"

const Twins := preload("res://scripts/shape/shape_twins.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")

## p0 and p1 are one rectangle, p1's target turned by 90; p2 is that rectangle drawn upright; p3 is longer; p4 and
## p5 are one circle; p6 is a smaller one.
const PIECES: Array[String] = ['{"rect": [14, 8]}, "angle": 0', '{"rect": [14, 8]}, "angle": 90',
	'{"rect": [8, 14]}, "angle": 0', '{"rect": [18, 8]}, "angle": 0', '{"circle": 5}, "angle": 0',
	'{"circle": 5}, "angle": 0', '{"circle": 3}, "angle": 0']


func _puzzle() -> Puzzle:
	var list := PackedStringArray()
	for i in PIECES.size():
		list.append('{"id": "p%d", "color": "red", "at": [%d, 20], "shape": %s}' % [i, 8 + 10 * i, PIECES[i]])
	var loader := Loader.new()
	var puzzle := loader.parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s]}' % ", ".join(list), "t")
	eq(loader.error, "", "test puzzle")
	return puzzle


## NAN as -1, so that rows can be compared.
func _row(twins: Twins, piece: int) -> Array[float]:
	var out: Array[float] = []
	for slot in PIECES.size():
		var angle := twins.angle(piece, slot)
		out.append(-1.0 if is_nan(angle) else snappedf(angle, 0.001))
	return out


func test_equal_pieces_fit_each_others_targets_at_the_targets_angle() -> void:
	var twins := Twins.new(_puzzle())
	eq(_row(twins, 0), [0.0, 90.0, 90.0, -1.0, -1.0, -1.0, -1.0] as Array[float], "the first rectangle")
	eq(_row(twins, 1), [0.0, 90.0, 90.0, -1.0, -1.0, -1.0, -1.0] as Array[float], "its equal")
	# Drawn upright, it needs a quarter turn to lie on the flat ones.
	eq(_row(twins, 2), [90.0, 180.0, 0.0, -1.0, -1.0, -1.0, -1.0] as Array[float], "the upright one")


func test_a_piece_of_another_size_or_shape_fits_only_its_own_target() -> void:
	var twins := Twins.new(_puzzle())
	eq(_row(twins, 3), [-1.0, -1.0, -1.0, 0.0, -1.0, -1.0, -1.0] as Array[float], "the longer rectangle")
	eq(_row(twins, 4), [-1.0, -1.0, -1.0, -1.0, 0.0, 0.0, -1.0] as Array[float], "a circle and its equal")
	eq(_row(twins, 6), [-1.0, -1.0, -1.0, -1.0, -1.0, -1.0, 0.0] as Array[float], "the small circle")


## A table in which nothing fits.
class Nothing extends Twins:
	func angle(_piece: int, _slot: int) -> float:
		return NAN


## Piece 0 lies on its equal's target, turned as that one is.
func _on_the_equals_target(board: Board) -> void:
	board.lies[0].state = Lie.State.LOOSE
	board.lies[0].pos = board.target_at(1)
	board.lies[0].angle_deg = 90.0
	board.hands[0].held = 0


## The table is what the board asks: the same object for two boards, and a table that says nothing fits lets
## nothing snap.
func test_a_board_asks_the_table_it_is_given() -> void:
	var puzzle := _puzzle()
	var rng := RandomNumberGenerator.new()
	var table := Twins.new(puzzle)
	var first := Board.new(puzzle, rng, null, null, table)
	var second := Board.new(puzzle, rng, null, null, table)
	check(first.twins == table and second.twins == table, "one table for both")
	_on_the_equals_target(first)
	eq([first.nearest_free_slot(0), first.drop_slot()], [1, 1], "the equal's target")
	var empty := Board.new(puzzle, rng, null, null, Nothing.new(puzzle))
	_on_the_equals_target(empty)
	eq([empty.nearest_free_slot(0), empty.drop_slot()], [-1, -1], "nothing fits")
