## What the reveal's tests share: a finished picture as the ending is handed it, and the reveal mounted on it.
extends "res://tests/case.gd"

const Reveal := preload("res://scripts/shape/shape_reveal.gd")
const Done := preload("res://scripts/shape/shape_done.gd")
const Placed := preload("res://scripts/shape/shape_placed.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const ToyModel := preload("res://scripts/shape/models/toy_model.gd")
const Models := preload("res://scripts/shape/shape_finished_models.gd")

## The board's corner and middle in field units, and the height between two layers of the game's picture.
const BOARD_AT := Vector2(16, 13)
const MIDDLE := Vector2(56, 49)
const LAYER := 0.15


func _puzzle(id: String) -> Puzzle:
	return Loader.new().load_puzzle(id)


## Every piece on its own target, placed last to first so that the placed order is not the puzzle's.
func _done(puzzle: Puzzle) -> Done:
	var out := Done.new()
	out.puzzle_id = puzzle.id
	for i in range(puzzle.pieces.size() - 1, -1, -1):
		var piece := puzzle.pieces[i]
		out.pieces.append(Placed.new(piece, BOARD_AT + piece.target, piece.target_angle_deg))
	return out


func _placed(done: Done, id: String) -> Placed:
	for placed in done.pieces:
		if placed.piece.id == id:
			return placed
	return null


## Two pieces lie in each other's places.
func _swap(done: Done, a: String, b: String) -> void:
	var first := _placed(done, a)
	var second := _placed(done, b)
	var pos := first.pos
	first.pos = second.pos
	second.pos = pos


func _node(reveal: Reveal, done: Done, id: String) -> MeshInstance3D:
	return reveal.pieces[done.pieces.find(_placed(done, id))]


func _reveal(puzzle: Puzzle, done: Done, with_model: bool = true, trophy := Color(0, 0, 0, 0)) -> Reveal:
	var out := Reveal.new()
	out.setup(done, puzzle, StandardMaterial3D.new())
	if with_model:
		out.add_model(Models.load_data(puzzle.id), trophy)
	await mount(out, Vector2i(100, 100))
	return out


## Where a piece is on the stand, in the stand's own units.
func _on_stand(reveal: Reveal, node: Node3D) -> Transform3D:
	return reveal.stand.transform.affine_inverse() * node.transform


## A piece's turn, clockwise in degrees, from its place on the flat stage or on the stand.
static func _turn_deg(at: Transform3D) -> float:
	return rad_to_deg(atan2(-at.basis.x.y, at.basis.x.x))
