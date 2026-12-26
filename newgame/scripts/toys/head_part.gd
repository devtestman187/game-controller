## One egg of an animal's head (an ear, an eye bump), in the units of a head of radius 1 round the origin, the face
## toward +Z.
extends RefCounted

## What it is painted: the player's color, darker or as it is, the pale skin of the face, or white.
enum Paint { DEEP, OWN, SKIN, WHITE }

var center: Vector3
var radii: Vector3
var paint: Paint
## Segments and rings.
var detail: Vector2i


func _init(at: Vector3, size: Vector3, painted: Paint, fine := Vector2i(10, 5)) -> void:
	center = at
	radii = size
	paint = painted
	detail = fine


## How far a point is from its middle, 1 on its skin.
func reach(point: Vector3) -> float:
	return ((point - center) / radii).length()
