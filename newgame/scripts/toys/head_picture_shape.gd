## One flat part of a head, in points of 128: an oval or a filled polygon.
extends RefCounted

## The polygon's corners; an oval's middle alone.
var points: PackedVector2Array
## An oval's two radii; zero for a polygon.
var radius: Vector2
var color: Color
## What the part belongs to, such as "eye", "mouth" or "hat"; empty for the rest.
var tag: StringName


func is_oval() -> bool:
	return points.size() == 1


## The box round the part.
func bounds() -> Rect2:
	var box := Rect2(points[0], Vector2.ZERO)
	for at in points:
		box = box.expand(at)
	return box.grow_individual(radius.x, radius.y, radius.x, radius.y)
