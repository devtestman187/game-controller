## Which piece of the puzzle each face of a one-color animal belongs to: the one whose outline, at its target place, is
## nearest, seen from the front. In model units the pieces' box stands with its foot at y = 0 and its middle at x = 0,
## moved by "shift" when the builder's shapes stand elsewhere. Used by tools/models builders; it makes no node.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")

## The height of every piece's back and how thick it gets on the reveal's stand: as the thick middle pieces of the
## windmill. A builder may set its own after parts_into().
const BACK_THICK := Vector2(-4, 8)
## The stand's middle: inside its ring, under the grass.
const STAND_MIDDLE := Vector3(0, -1.5, 0)

var _puzzle: Puzzle
## The model's (0, 0) on the board, where y grows downwards.
var _origin: Vector2


func _init(puzzle: Puzzle, shift := Vector2.ZERO) -> void:
	_puzzle = puzzle
	var box := Rect2()
	for i in puzzle.pieces.size():
		var piece := puzzle.pieces[i]
		var own := piece.outline.bounds(piece.target_angle_deg)
		own.position += piece.target
		box = own if i == 0 else box.merge(own)
	_origin = Vector2(box.get_center().x - shift.x, box.end.y + shift.y)


## The piece's number; where outlines cover each other, the later one, which lies on top in the picture.
func part_at(at: Vector3) -> int:
	var spot := _origin + Vector2(at.x, -at.y)
	var best := INF
	var out := 0
	for i in _puzzle.pieces.size():
		var piece := _puzzle.pieces[i]
		var far := piece.outline.distance_to(spot, piece.target, piece.target_angle_deg)
		if far <= best:
			best = far
			out = i
	return out


## Gives every face that m got from corner "from" on its piece as its part, whole faces at a time. The parts' numbers
## are those of parts_into().
func split(m: Mesher, from: int) -> void:
	m.part_by_face(from, part_at)


## The parts, their middles and their backs: every piece, then the stand.
func parts_into(data: ModelData) -> void:
	for piece in _puzzle.pieces:
		var at := piece.target + piece.outline.bounds(piece.target_angle_deg).get_center() - _origin
		data.parts.append(piece.id)
		data.middles.append(Vector3(at.x, -at.y, 0))
		data.back_thick.append(BACK_THICK)
	data.parts.append(ModelData.STAND)
	data.middles.append(STAND_MIDDLE)
	data.back_thick.append(Vector2.ZERO)
