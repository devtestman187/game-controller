## Which piece fits which target, and at what angle: pieces with the same outline fill each other's targets. One
## table, made once for a puzzle and shared by the boards that lay it out.
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")

var _count: int
## By piece, then by slot; NAN where the outlines are not twins.
var _angles := PackedFloat64Array()


func _init(puzzle: Puzzle) -> void:
	_count = puzzle.pieces.size()
	for piece in puzzle.pieces:
		for slot in puzzle.pieces:
			var turn := piece.outline.turn_onto(slot.outline)
			_angles.append(NAN if turn < 0 else slot.target_angle_deg + turn)


## The angle at which the piece fills the slot, or NAN when it does not fit there.
func angle(piece: int, slot: int) -> float:
	return _angles[piece * _count + slot]
