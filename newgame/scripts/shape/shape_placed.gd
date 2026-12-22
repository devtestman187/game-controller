## One piece of a finished picture, where it came to lie.
extends RefCounted

const Piece := preload("res://scripts/shape/shape_piece.gd")

## Its shape and color.
var piece: Piece
## Field units. For twins this can be the other one's target.
var pos: Vector2
var angle_deg: float


func _init(of_piece: Piece, at: Vector2, turned_deg: float) -> void:
	piece = of_piece
	pos = at
	angle_deg = turned_deg
