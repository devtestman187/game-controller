## Where a winner's stars stand on the screen: in an arc over and beside the head. The hands are raised into that arc
## and turn with the car, so a star whose place a hand, another star, the screen's edge or the ranking takes slides
## along the arc to the nearest free one. The arc is wider than the head, so no star comes before the face.
extends RefCounted

## The arc's radius and, where the first is full, a second one; from the head's middle in head half widths.
const RADII: Array[float] = [1.9, 2.18]
## The arc runs from a little under the level of the head's middle on the right, over the top, to the same on the left.
const ARC_FROM_DEG := -30.0
const ARC_TO_DEG := 210.0
## How finely a free place is looked for.
const STEP_DEG := 8.0
## Stars' middles keep this far from each other, and a star's rim this far from a hand, in head half widths.
const APART := 0.8
const HAND_GAP := 0.06

## The stars' places of the last lay, in pixels.
var at := PackedVector2Array()
## The hands on the screen: the middle in x and y, the radius in z.
var hands := PackedVector3Array()
var screen := Vector2.ZERO
var keep_off := Rect2()

var _homes_deg := PackedFloat32Array()
# The head's middle and half width on the screen, a star's rim and its whole room, all in pixels.
var _middle := Vector2.ZERO
var _half_px := 0.0
var _star_px := 0.0
var _room_px := 0.0


## `homes` are the stars' places with nothing in the way, from the head's middle, y up.
func _init(homes: Array[Vector2], hand_count: int) -> void:
	for home in homes:
		_homes_deg.append(rad_to_deg(home.angle()))
	at.resize(homes.size())
	hands.resize(hand_count)


## `sizes` in pixels: the head's half width, a star's radius at its largest, and the room it takes from an edge.
func lay(middle: Vector2, sizes: Vector3) -> void:
	_middle = middle
	_half_px = sizes.x
	_star_px = sizes.y
	_room_px = sizes.z
	for i in at.size():
		if not _find(i):
			at[i] = _spot(_homes_deg[i], RADII[0])


# The free place nearest the star's home, on the inner arc before the outer.
func _find(star: int) -> bool:
	for radius in RADII:
		for step in int(180.0 / STEP_DEG) + 1:
			for way: float in [1.0, -1.0]:
				var deg := wrapf(_homes_deg[star] + way * step * STEP_DEG, -90.0, 270.0)
				if deg < ARC_FROM_DEG or deg > ARC_TO_DEG:
					continue
				var spot := _spot(deg, radius)
				if _free(spot, star):
					at[star] = spot
					return true
	return false


func _spot(deg: float, radius: float) -> Vector2:
	var way := deg_to_rad(deg)
	return _middle + Vector2(cos(way), -sin(way)) * radius * _half_px


# `placed` is the number of stars already laid.
func _free(spot: Vector2, placed: int) -> bool:
	for hand in hands:
		var clear := hand.z + _star_px + HAND_GAP * _half_px
		if spot.distance_squared_to(Vector2(hand.x, hand.y)) < clear * clear:
			return false
	for i in placed:
		if spot.distance_to(at[i]) < APART * _half_px:
			return false
	var room := Rect2(spot - Vector2.ONE * _room_px, Vector2.ONE * _room_px * 2.0)
	return Rect2(Vector2.ZERO, screen).encloses(room) and not (keep_off.has_area() and room.intersects(keep_off))
