## The own new floor coming into the house on a phone, with the big screen's times: the roof lifts, then the floor of N
## stars comes in from above and from toward the camera, those of fewer stars first. Only poses what stands: it holds
## its own time, and the house, the toy and the floors are given to it each time.
extends RefCounted

const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")

## The roof with the toy lifts off the old floors before any floor comes.
const LIFT_S := 0.6
## Each number of stars has its turn: all of 1 star, then 2, then 3.
const GROUP_S := 1.0
## A floor travels in the first part of its turn and then rests.
const TRAVEL_SHARE := 0.7
## It starts this share of the way to the eye, and this many of its own heights up.
const TO_EYE_SHARE := 0.25
const UP_SHARE := 0.6
## The "+" comes this far into the turn, and takes this long to grow.
const SIGN_SHARE := 0.4
const SIGN_GROW_S := 0.25
## A floor of this many stars makes the toy hop twice after it lands, this high (in house units) for this long.
const HOP_STARS := 3
const HOP_S := 1.2
const HOP_HIGH := 0.6
const HOPS := 2
## The "+": gold with a dark edge, this share of the picture's height high, the edge this share of that, and this share
## of the width away from the house.
const SIGN_GOLD := Color(1.0, 0.82, 0.22)
const SIGN_EDGE_COLOR := Color(0.14, 0.09, 0.02)
const SIGN_TEXT := 0.16
const SIGN_EDGE := 0.22
const SIGN_GAP := 0.012

var time_s := 0.0
var _stars := 1
var _double := false


func _init(stars := 1, double := false) -> void:
	_stars = stars
	_double = double


## When the first floor of this many stars starts.
func start_s() -> float:
	return LIFT_S + (_stars - 1) * GROUP_S


## How long until everything rests.
func length_s() -> float:
	var out := start_s() + GROUP_S
	if _stars >= HOP_STARS:
		out = maxf(out, _landed_s() + HOP_S)
	return out


func advance(delta_s: float) -> void:
	time_s = minf(time_s + delta_s, length_s())


func finish() -> void:
	time_s = length_s()


func over() -> bool:
	return time_s >= length_s()


func text() -> String:
	return "+%d" % _stars


## How large the "+" is now, 0 (not there) to 1.
func sign_size() -> float:
	return clampf((time_s - start_s() - SIGN_SHARE * GROUP_S) / SIGN_GROW_S, 0.0, 1.0)


## Puts the house, which stands with its newest floor apart, and its toy where they are now. `eye` is the camera's
## place in the house's own space.
func pose(house: House, toy: Node3D, floors: Array[HouseFloor], eye: Vector3) -> void:
	var newest := house.get_node("Newest") as Node3D
	var under := house.get_node_or_null("Under") as MeshInstance3D
	var pair := _double and under != null and under.mesh != null and floors.size() >= 2
	var moving: Array[Node3D] = []
	if pair:
		moving.append(under)
	moving.append(newest)
	var lifted := 0.0
	var foot := Sizes.BASE_HIGH + Sizes.PART * HouseFloor.parts_of(floors.slice(0, floors.size() - moving.size()))
	# A double entry's two floors share the turn, the lower one first even where it stands in the body already.
	var turn := GROUP_S * (0.5 if _double else 1.0)
	for i in moving.size():
		var high := Sizes.PART * floors[floors.size() - moving.size() + i].parts()
		var from_s := start_s() + turn * (i + (1 if _double and not pair else 0))
		var rest := Vector3(0, foot, 0)
		var far := rest + (eye - rest) * TO_EYE_SHARE + Vector3(0, UP_SHARE * high, 0)
		moving[i].visible = time_s >= from_s
		moving[i].position = far.lerp(rest, smoothstep(0.0, 1.0, (time_s - from_s) / (TRAVEL_SHARE * turn)))
		foot += high
		lifted += high
	var roof_low := lifted * (1.0 - smoothstep(0.0, 1.0, time_s / LIFT_S))
	(house.get_node("Roof") as Node3D).position = Vector3(0, foot - roof_low, 0)
	toy.position = house.toy_spot() + Vector3(0, _hop() - roof_low, 0)


## The "+" before it has a floor to stand beside.
static func new_sign() -> Label:
	var out := Label.new()
	out.name = "PlusSign"
	out.visible = false
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_theme_color_override("font_color", SIGN_GOLD)
	out.add_theme_color_override("font_outline_color", SIGN_EDGE_COLOR)
	return out


## The "+" beside the newest floor as `camera` sees it: right of the house, or left of it where `area` has no room
## there, so that it covers neither the prize nor the toy.
func place_sign(plus: Label, camera: Camera3D, floors: Array[HouseFloor], area: Rect2) -> void:
	var grown := sign_size()
	plus.visible = grown > 0.0
	if not plus.visible:
		return
	var view := camera.get_viewport().get_visible_rect().size
	var high := int(view.y * SIGN_TEXT)
	plus.text = text()
	plus.add_theme_font_size_override("font_size", high)
	plus.add_theme_constant_override("outline_size", int(high * SIGN_EDGE))
	plus.reset_size()
	# The newest floor's middle, at the front of the house, and the roof's edges, the widest of it.
	var middle := Sizes.BASE_HIGH + Sizes.PART * (HouseFloor.parts_of(floors) - floors[-1].parts() * 0.5)
	var half := (Sizes.width(1) + Sizes.ROOF_MORE) * 0.5
	var front := (Sizes.DEEP + Sizes.ROOF_MORE) * 0.5
	var gap := view.x * SIGN_GAP
	var x := camera.unproject_position(Vector3(half, middle, front)).x + gap
	if x + plus.size.x > area.end.x:
		x = camera.unproject_position(Vector3(-half, middle, front)).x - gap - plus.size.x
	var y := camera.unproject_position(Vector3(0, middle, front)).y - plus.size.y * 0.5
	plus.position = Vector2(x, minf(y, area.end.y - plus.size.y))
	plus.pivot_offset = plus.size * 0.5
	plus.scale = Vector2.ONE * grown


# When the newest floor has arrived.
func _landed_s() -> float:
	var turn := GROUP_S * (0.5 if _double else 1.0)
	return start_s() + (turn if _double else 0.0) + TRAVEL_SHARE * turn


func _hop() -> float:
	var share := (time_s - _landed_s()) / HOP_S
	if _stars < HOP_STARS or share <= 0.0 or share >= 1.0:
		return 0.0
	return HOP_HIGH * absf(sin(share * PI * HOPS))
