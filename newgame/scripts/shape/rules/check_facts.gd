## What the checker is told about a puzzle besides its pieces.
extends RefCounted

const Layout := preload("res://scripts/shape/rules/screen_layout.gd")

var boards: Dictionary[String, Color] = {}
var layouts: Array[Layout] = []
## Recorded start angles, one list per start, in the pieces' order. Empty: the starts are drawn.
var starts: Array[PackedFloat64Array] = []
