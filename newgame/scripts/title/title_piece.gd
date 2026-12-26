## One puzzle piece of the title's name (title_pieces.gd cuts them).
extends RefCounted

## About its own middle, at the letter size the pieces are cut at.
var shape := PackedVector2Array()
## A light line just inside the shape.
var rim := PackedVector2Array()
var color_number := 0
var home := Vector2.ZERO
var tilt := 0.0
## Worked out once by whoever first draws the piece (title_wood.gd), as each of its many tiles needs them: the triangles
## of the shape, and the shape grown by its dark edge with its triangles.
var triangles := PackedInt32Array()
var wide := PackedVector2Array()
var wide_triangles := PackedInt32Array()
