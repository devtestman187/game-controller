## A picture made of pieces, in the order they are drawn (a later piece lies over an earlier one).
extends RefCounted

const Piece := preload("res://scripts/shape/shape_piece.gd")

var id: String = ""
var title: String = ""
## "easy", "medium" or "hard".
var level: String = ""
var pieces: Array[Piece] = []
