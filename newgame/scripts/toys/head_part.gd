## One part of an animal's head (an ear, an eye bump, a snout, a spike), in the units of a head of radius 1 round the
## origin, the face toward +Z. Most are eggs; one with an outline is a flat shape with rounded faces instead.
extends RefCounted

## What it is painted: the player's color darker, the pale skin of the face, paler still, white, ink or pink.
enum Paint { DEEP, SKIN, PALE, WHITE, INK, PINK }

## An egg's or a flat shape's middle; its z is how far forward it is.
var center: Vector3
## An egg's size; a flat shape uses z alone, half its thickness.
var radii: Vector3
var paint: Paint
## Corners round as seen from the front, and rings from front to back.
var detail: Vector2i
## How far an egg is turned in the picture's plane, anticlockwise.
var turn := 0.0
## A flat shape's corners as seen from the front, going round; empty for an egg.
var rim := PackedVector2Array()
## A flat shape that lies on the skull where the skull is further forward than it.
var drape := false
## A rounded part given by the rings of its surface (loft.gd) in place of an egg or a flat shape; its outline as seen
## from the front is in rim, and center.z and radii.z are the middle and half of its depth.
var rings: Array[PackedVector3Array] = []


func _init(at: Vector3, size: Vector3, painted: Paint, fine := Vector2i(10, 5)) -> void:
	center = at
	radii = size
	paint = painted
	detail = fine


## How far forward a flat shape's middle is at a place seen from the front.
func front_at(at: Vector2) -> float:
	if not drape:
		return center.z
	return maxf(center.z, 0.95 * sqrt(maxf(0.0, 1.0 - at.x * at.x - pow(at.y / 0.95, 2.0))) + radii.z)


## How far a point is from its middle, 1 on its skin; for a flat shape 1 on its skin, too, and otherwise 1 plus the
## distance outside or less the depth inside.
func reach(point: Vector3) -> float:
	var at := Vector2(point.x, point.y)
	if rim.is_empty():
		var off := (at - Vector2(center.x, center.y)).rotated(-turn)
		return Vector3(off.x / radii.x, off.y / radii.y, (point.z - center.z) / radii.z).length()
	var edge := INF
	for i in rim.size():
		var near := Geometry2D.get_closest_point_to_segment(at, rim[i], rim[(i + 1) % rim.size()])
		edge = minf(edge, at.distance_to(near))
	var across := -edge if Geometry2D.is_point_in_polygon(at, rim) else edge
	var deep := absf(point.z - front_at(at)) - radii.z
	return 1.0 + maxf(across, deep)


## Whether it is over this place as seen from the front.
func covers(at: Vector2) -> bool:
	if rim.is_empty():
		var off := (at - Vector2(center.x, center.y)).rotated(-turn)
		return Vector2(off.x / radii.x, off.y / radii.y).length() < 1.0
	return Geometry2D.is_point_in_polygon(at, rim)
