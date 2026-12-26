## One egg of an animal's head (an ear, an eye bump, a snout), in the units of a head of radius 1 round the origin, the face
## toward +Z.
extends RefCounted

## What it is painted: the player's color darker, the pale skin of the face, paler still, white or ink.
enum Paint { DEEP, SKIN, PALE, WHITE, INK }

var center: Vector3
var radii: Vector3
var paint: Paint
## Corners round as seen from the front, and rings from front to back.
var detail: Vector2i


func _init(at: Vector3, size: Vector3, painted: Paint, fine := Vector2i(10, 5)) -> void:
	center = at
	radii = size
	paint = painted
	detail = fine


## How far a point is from its middle, 1 on its skin.
func reach(point: Vector3) -> float:
	return ((point - center) / radii).length()
