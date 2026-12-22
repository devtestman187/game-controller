## One piece of a picture and where it belongs.
extends RefCounted

const Outline := preload("res://scripts/shape/shape_outline.gd")

var id: String = ""
## Pieces of one kind are interchangeable; a piece with no kind of its own is its own kind.
var kind: String = ""
var outline: Outline
var color: Color
## Where the outline's center belongs, in board units.
var target: Vector2 = Vector2.ZERO
var target_angle_deg: float = 0.0
## true: the piece starts turned, so it has to be turned back.
var rotated: bool = false
## A piece two team players carry together; for one player it is an ordinary piece.
var big: bool = false
