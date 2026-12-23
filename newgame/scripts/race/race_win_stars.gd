## Where a winner's stars stand on the screen: in an arc over and beside the head. The hands are raised into that arc
## and turn with the car, so a star whose place a hand, another star, the screen's edge or the ranking takes slides
## along the arc to the nearest free one, and stays there while that is free, so that it does not hop as the car turns.
## The arc is wider than the head, so no star comes before the face.
extends RefCounted

## The arc's radius and, where the first is full, a second one; from the head's middle in head half widths.
const RADII: Array[float] = [1.9, 2.18]
## The arc runs from a little under the level of the head's middle on the right, over the top, to the same on the left.
const ARC_FROM_DEG := -30.0
const ARC_TO_DEG := 210.0
## How finely a free place is looked for.
const STEP_DEG := 8.0
## Both ways from a place, one way first. Kept, so that a search makes no list at each step.
const WAYS: Array[float] = [1.0, -1.0]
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
# Where each star was last found free: its way round the head and its arc. Full floats, so that a place just clear of
# a hand is still clear when asked again.
var _deg := PackedFloat64Array()
var _radius := PackedFloat64Array()
# The head's middle and half width on the screen, a star's rim and its whole room, all in pixels.
var _middle := Vector2.ZERO
var _half_px := 0.0
var _star_px := 0.0
var _room_px := 0.0
# Worked out once a lay, as a search asks about many places: the squares of how far a star's middle keeps from each
# hand and from another star, where a middle may be on the screen, and where it would reach the ranking.
var _hand_at := PackedVector2Array()
var _clear_sq := PackedFloat64Array()
var _apart_sq := 0.0
var _inside_from := Vector2.ZERO
var _inside_to := Vector2.ZERO
var _off_from := Vector2.ZERO
var _off_to := Vector2.ZERO


## `homes` are the stars' places with nothing in the way, from the head's middle, y up.
func _init(homes: Array[Vector2], hand_count: int) -> void:
	for home in homes:
		_homes_deg.append(rad_to_deg(home.angle()))
	at.resize(homes.size())
	hands.resize(hand_count)
	_hand_at.resize(hand_count)
	_clear_sq.resize(hand_count)
	_deg.resize(homes.size())
	_radius.resize(homes.size())
	forget()


## Every star looks from its home again, as a new win starts.
func forget() -> void:
	for i in _homes_deg.size():
		_deg[i] = _homes_deg[i]
		_radius[i] = RADII[0]


## `sizes` in pixels: the head's half width, a star's radius at its largest, and the room it takes from an edge.
func lay(middle: Vector2, sizes: Vector3) -> void:
	_middle = middle
	_half_px = sizes.x
	_star_px = sizes.y
	_room_px = sizes.z
	_measure()
	for i in at.size():
		if not _find(i):
			at[i] = _spot(_homes_deg[i], RADII[0])


func _measure() -> void:
	for i in hands.size():
		_hand_at[i] = Vector2(hands[i].x, hands[i].y)
		var clear := hands[i].z + _star_px + HAND_GAP * _half_px
		_clear_sq[i] = clear * clear
	var apart := APART * _half_px
	_apart_sq = apart * apart
	var room := Vector2.ONE * _room_px
	_inside_from = room
	_inside_to = screen - room
	# An empty corner keeps nothing off: from and to stay equal, and nothing is between them.
	_off_from = keep_off.position - room if keep_off.has_area() else Vector2.ZERO
	_off_to = keep_off.end + room if keep_off.has_area() else Vector2.ZERO


# The star's last place while that is free; else the free place nearest it, on the inner arc before the outer.
func _find(star: int) -> bool:
	var last := _spot(_deg[star], _radius[star])
	if _free(last, star):
		at[star] = last
		return true
	for radius in RADII:
		for step in int(180.0 / STEP_DEG) + 1:
			for way in WAYS:
				var deg := wrapf(_deg[star] + way * step * STEP_DEG, -90.0, 270.0)
				if deg < ARC_FROM_DEG or deg > ARC_TO_DEG:
					continue
				var spot := _spot(deg, radius)
				if _free(spot, star):
					at[star] = spot
					_deg[star] = deg
					_radius[star] = radius
					return true
	return false


func _spot(deg: float, radius: float) -> Vector2:
	var way := deg_to_rad(deg)
	return _middle + Vector2(cos(way), -sin(way)) * radius * _half_px


# `placed` is the number of stars already laid.
func _free(spot: Vector2, placed: int) -> bool:
	# The screen's edges first: at an edge they rule out most of the arc.
	if spot.x < _inside_from.x or spot.y < _inside_from.y or spot.x > _inside_to.x or spot.y > _inside_to.y:
		return false
	if spot.x > _off_from.x and spot.x < _off_to.x and spot.y > _off_from.y and spot.y < _off_to.y:
		return false
	for i in _hand_at.size():
		if spot.distance_squared_to(_hand_at[i]) < _clear_sq[i]:
			return false
	for i in placed:
		if spot.distance_squared_to(at[i]) < _apart_sq:
			return false
	return true
