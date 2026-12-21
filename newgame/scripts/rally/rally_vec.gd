## A point or direction in tile units (a tile center is at tile + 0.5), y growing down. Its own class because the
## engine's Vector2 holds 32-bit numbers and the rules need 64-bit ones.
extends RefCounted

var x: float
var y: float


func _init(at_x: float, at_y: float) -> void:
	x = at_x
	y = at_y
