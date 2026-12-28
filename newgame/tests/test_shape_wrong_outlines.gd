## The red outline of a wrong piece is worked out when that piece comes or moves, and copied otherwise. Measured on
## the TV: working out every outline again when one wrong piece came or went took up to 3.5 ms of a picture.
extends "res://tests/shape_big_case.gd"

const HandMarks := preload("res://scripts/shape/shape_hand_marks.gd")
const Marks := preload("res://scripts/shape/shape_marks.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const PieceModels := preload("res://scripts/shape/shape_models.gd")
const BoardNode := preload("res://scripts/shape/shape_board_node.gd")
const Models := preload("res://scripts/models.gd")

var _game: Match
var _view: BigView


func _set_up() -> void:
	var layout := layout_for(TV, 2)
	_game = new_match(layout)
	_view = view_of(_game, layout)


## The left board's piece lies wrong, this far along the board's middle line, and a picture is drawn.
func _wrong(piece: int, along: float) -> void:
	var board := _game.boards[0]
	var frame := board.frames.board_frame
	board.lies[piece].state = Lie.State.WRONG
	board.lies[piece].pos = frame.position + frame.size * Vector2(along, 0.5)
	_view.show_match(_game, 0.1)


func _marks() -> HandMarks:
	return _view.marks[0]


func _corners() -> int:
	var mesh: Mesh = _marks().wrong.mesh
	if mesh == null:
		return 0
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return points.size()


## Two triangles a side.
func _triangles(piece: int) -> int:
	return Marks.corners_of(_game.boards[0], piece, 1.0).size() * 2


func test_a_second_wrong_piece_copies_the_firsts_outline() -> void:
	_set_up()
	_wrong(0, 0.2)
	check(_marks().wrong_parts.has(0), "no outline kept for piece 0")
	if not _marks().wrong_parts.has(0):
		return
	var first := _marks().wrong_parts[0]
	eq(first.triangles(), _triangles(0), "piece 0's outline")
	var up: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP]
	# A mark on the one kept is seen on the copy made after it.
	first.tri([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK], Shapes.WRONG, up)
	_wrong(1, 0.7)
	check(_marks().wrong_parts[0] == first, "worked out again")
	eq(_corners(), (_triangles(0) + 1 + _triangles(1)) * 3, "a copy with the mark, and piece 1's")


func test_only_the_piece_that_moved_is_worked_out_again() -> void:
	_set_up()
	_wrong(0, 0.2)
	_wrong(1, 0.7)
	check(_marks().wrong_parts.has(0) and _marks().wrong_parts.has(1), "no outlines kept")
	if not (_marks().wrong_parts.has(0) and _marks().wrong_parts.has(1)):
		return
	var still := _marks().wrong_parts[0]
	var moved := _marks().wrong_parts[1]
	_wrong(1, 0.5)
	check(_marks().wrong_parts[0] == still, "piece 0 did not move")
	check(_marks().wrong_parts[1] != moved, "piece 1 did")
	eq(_corners(), (_triangles(0) + _triangles(1)) * 3, "both outlines")


func test_a_turned_piece_is_worked_out_again() -> void:
	_set_up()
	_wrong(0, 0.2)
	check(_marks().wrong_parts.has(0), "no outline kept for piece 0")
	if not _marks().wrong_parts.has(0):
		return
	var before := _marks().wrong_parts[0]
	_game.boards[0].lies[0].angle_deg += 45.0
	_view.show_match(_game, 0.1)
	check(_marks().wrong_parts[0] != before, "the outline of the old angle")


func test_the_copies_are_what_working_them_out_gave() -> void:
	_set_up()
	_wrong(0, 0.2)
	_wrong(1, 0.7)
	_game.boards[0].lies[0].state = Lie.State.ON_SHELF
	_view.show_match(_game, 0.1)
	_wrong(2, 0.4)
	var board := _game.boards[0]
	var high := 2 * board.lies.size() * BoardNode.LAYER_STEP + PieceModels.PIECE_HEIGHT + 0.2
	var built := Models.Mesher.new()
	for piece: int in [1, 2]:
		Shapes.outline(built, Marks.corners_of(board, piece, 1.0), Vector2(Marks.EDGE_WIDTH, high), Shapes.WRONG)
	var want: PackedVector3Array = built.mesh(null).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var mesh: Mesh = _marks().wrong.mesh
	check(mesh != null, "no mesh")
	if mesh == null:
		return
	var got: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	eq(got.size(), want.size(), "corners of pieces 1 and 2")
	for i in mini(got.size(), want.size()):
		if got[i].distance_to(want[i]) > 0.0001:
			check(false, "corner %d: got %s, want %s" % [i, got[i], want[i]])
			return
