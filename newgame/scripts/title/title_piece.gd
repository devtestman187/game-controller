## One puzzle piece of the title's name (title_pieces.gd cuts them).
extends RefCounted

## About its own middle, at the letter size the pieces are cut at.
var shape := PackedVector2Array()
## A light line just inside the shape.
var rim := PackedVector2Array()
var color_number := 0
var home := Vector2.ZERO
var tilt := 0.0
