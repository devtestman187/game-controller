## The own new floor coming into the house on a phone, with the big screen's times: the roof lifts, then the floor of N
## stars comes in from above and from toward the camera, at its group's time: fewer stars first. Only poses what stands:
## it holds its own time, and the house, the toy and the floors are given to it each time.
extends RefCounted

const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const Toy := preload("res://scripts/town/town_toy.gd")

## The roof with the toy lifts off the old floors before any floor comes.
const LIFT_S := 0.6
## Each number of stars has its turn: all of 1 star, then 2, then 3.
const GROUP_S := 1.0
## A floor travels in the first part of its turn and then rests.
const TRAVEL_SHARE := 0.7
## It starts this share of the way to the eye, and this many of its own heights up: low enough to fly under the toy's
## face, which looks up at it.
const TO_EYE_SHARE := 0.25
const UP_SHARE := 0.25
## The "+" comes when its floor has landed, and takes this long to grow.
const SIGN_GROW_S := 0.25
## A floor of this many stars makes the toy hop twice after it lands, this high (in house units) for this long.
const HOP_STARS := 3
const HOP_S := 1.2
const HOP_HIGH := 0.6
const HOPS := 2
## While the floor is coming the toy looks up, head and body tipped back this far.
const LEAN_DEG := 12.0
## How long the arms take to go up, and the lean to go, once the floor has landed.
const CHEER_S := 0.2
## Under this name a toy keeps the body it was built with while it wears the calm one.
const BUILT_BODY := &"built_body"
## The "+": gold with a dark edge, this share of the picture's height high, the edge this share of that, and this share
## of the width away from the house.
const SIGN_GOLD := Color(1.0, 0.82, 0.22)
const SIGN_EDGE_COLOR := Color(0.14, 0.09, 0.02)
const SIGN_TEXT := 0.16
const SIGN_TEXT_TWO := 0.11
const SIGN_EDGE := 0.22
const SIGN_GAP := 0.012

var time_s := 0.0
## Where the page's buttons are: a "+" that reaches into their columns stays above them.
var buttons := Rect2()
## For a toy built cheering: the smiling body it wears until the floor has landed; null for one built at rest.
var calm_body: Mesh
var _stars := 1
var _double := false
var _group := 0
## The newest floor's node, from the last pose.
var _newest: Node3D


## `group` is the floor's turn among the big screen's groups of stars (house_moment.gd), from 0.
func _init(stars := 1, double := false, group := 0) -> void:
	_stars = stars
	_double = double
	_group = group


## When this house's first new floor starts.
func start_s() -> float:
	return LIFT_S + _group * GROUP_S


## How long until everything rests.
func length_s() -> float:
	var out := maxf(start_s() + GROUP_S, _landed_s() + SIGN_GROW_S)
	if _stars >= HOP_STARS:
		out = maxf(out, _landed_s() + HOP_S)
	return out


## Whether the newest floor has arrived: what celebrates it waits for this.
func landed() -> bool:
	return time_s >= _landed_s()


func advance(delta_s: float) -> void:
	time_s = minf(time_s + delta_s, length_s())


func finish() -> void:
	time_s = length_s()


func over() -> bool:
	return time_s >= length_s()


func text() -> String:
	return "+%d" % _stars


## How large a "+" is now, 0 (not there) to 1: `below` 0 is the newest floor's, 1 that of a double entry's lower floor.
## Each comes with its own floor's time.
func sign_size(below := 0) -> float:
	if below > 0 and not _double:
		return 0.0
	return clampf((time_s - _from_s(below) - TRAVEL_SHARE * _turn_s()) / SIGN_GROW_S, 0.0, 1.0)


## Puts the house, which stands with its newest floor apart, and its toy where they are now. `eye` is the camera's
## place in the house's own space.
func pose(house: House, toy: Node3D, floors: Array[HouseFloor], eye: Vector3) -> void:
	var newest := house.get_node("Newest") as Node3D
	_newest = newest
	var under := house.get_node_or_null("Under") as MeshInstance3D
	var pair := _double and under != null and under.mesh != null and floors.size() >= 2
	var moving: Array[Node3D] = []
	if pair:
		moving.append(under)
	moving.append(newest)
	var lifted := 0.0
	var foot := Sizes.BASE_HIGH + Sizes.PART * HouseFloor.parts_of(floors.slice(0, floors.size() - moving.size()))
	var turn := _turn_s()
	for i in moving.size():
		var high := Sizes.PART * floors[floors.size() - moving.size() + i].parts()
		var from_s := _from_s(moving.size() - 1 - i)
		var rest := Vector3(0, foot, 0)
		var far := rest + (eye - rest) * TO_EYE_SHARE + Vector3(0, UP_SHARE * high, 0)
		moving[i].visible = time_s >= from_s
		moving[i].position = far.lerp(rest, smoothstep(0.0, 1.0, (time_s - from_s) / (TRAVEL_SHARE * turn)))
		foot += high
		lifted += high
	# The roof stays on the old floors until just before the first floor comes.
	var roof_low := lifted * (1.0 - smoothstep(0.0, 1.0, (time_s - start_s() + LIFT_S) / LIFT_S))
	(house.get_node("Roof") as Node3D).position = Vector3(0, foot - roof_low, 0)
	toy.position = house.toy_spot() + Vector3(0, _hop() - roof_low, 0)
	_mood(toy)


# Looking up and smiling while the floor comes; then upright, and a cheering toy throws its arms up.
func _mood(toy: Node3D) -> void:
	var up := clampf((time_s - _landed_s()) / CHEER_S, 0.0, 1.0)
	toy.rotation.x = -deg_to_rad(LEAN_DEG) * (1.0 - up)
	if calm_body == null:
		return
	var body := toy.get_node("Body") as MeshInstance3D
	if not toy.has_meta(BUILT_BODY):
		toy.set_meta(BUILT_BODY, body.mesh)
	var built: Mesh = toy.get_meta(BUILT_BODY)
	body.mesh = built if landed() else calm_body
	for side in 2:
		(toy.get_node("ArmRight" if side == 0 else "ArmLeft") as Node3D).transform = Toy.arm_at(side, up, true)


## The "+" before it has a floor to stand beside.
static func new_sign() -> Label:
	var out := Label.new()
	out.name = "PlusSign"
	out.visible = false
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_theme_color_override("font_color", SIGN_GOLD)
	out.add_theme_color_override("font_outline_color", SIGN_EDGE_COLOR)
	return out


## The "+" beside the floor `below` the newest (see sign_size) as `camera` sees it: right of the house, or left of it
## where `area` has no room there, so that it covers neither the prize nor the toy.
func place_sign(plus: Label, camera: Camera3D, floors: Array[HouseFloor], area: Rect2, below := 0) -> void:
	var grown := sign_size(below)
	plus.visible = grown > 0.0 and floors.size() > below
	if not plus.visible:
		return
	var view := camera.get_viewport().get_visible_rect().size
	# Two signs, one above the other, are a little smaller.
	var high := int(view.y * (SIGN_TEXT_TWO if _double else SIGN_TEXT))
	plus.text = text()
	plus.add_theme_font_size_override("font_size", high)
	plus.add_theme_constant_override("outline_size", int(high * SIGN_EDGE))
	plus.reset_size()
	# The floor's middle, at the front of the house, and the sides of all that the newest floor shows, at rest.
	var upto: Array[HouseFloor] = floors.slice(0, floors.size() - below)
	var middle := Sizes.BASE_HIGH + Sizes.PART * (HouseFloor.parts_of(upto) - upto[-1].parts() * 0.5)
	var front := (Sizes.DEEP + Sizes.ROOF_MORE) * 0.5
	var sides := _sides(camera, middle - Sizes.PART * upto[-1].parts() * 0.5)
	var gap := view.x * SIGN_GAP
	var x := sides.y + gap
	if x + plus.size.x + plus.get_theme_constant("outline_size") * 0.5 > area.end.x:
		# Closer on this side: the buttons are just beyond.
		x = sides.x - gap * 0.25 - plus.size.x
	var y := camera.unproject_position(Vector3(0, middle, front)).y - plus.size.y * 0.5
	if below > 0:
		# Low floors are closer together than two signs are high: the lower one then stands under the upper.
		var above := Sizes.BASE_HIGH + Sizes.PART * (HouseFloor.parts_of(floors) - floors[-1].parts() * 0.5)
		y = maxf(y, camera.unproject_position(Vector3(0, above, front)).y + plus.size.y * 0.5)
	var bottom := area.end.y
	if buttons.has_area() and x < buttons.end.x and x + plus.size.x > buttons.position.x:
		bottom = minf(bottom, buttons.position.y)
	# The upper of two keeps the lower one's room over the buttons.
	var held := 2.0 if _double and below == 0 else 1.0
	# Whole inside the area, its dark edge too.
	var edge := float(plus.get_theme_constant("outline_size")) * 0.5
	x = clampf(x, area.position.x + edge, area.end.x - plus.size.x - edge)
	plus.position = Vector2(x, maxf(area.position.y, minf(y, bottom - plus.size.y * held)))
	plus.pivot_offset = plus.size * 0.5
	plus.scale = Vector2.ONE * grown


# The leftmost and rightmost place on the screen of the newest floor's meshes, its foot put at height `foot`.
func _sides(camera: Camera3D, foot: float) -> Vector2:
	var out := Vector2(INF, -INF)
	var meshes := _newest.find_children("*", "MeshInstance3D", true, false)
	if _newest is MeshInstance3D:
		meshes.append(_newest)
	var back := _newest.global_transform.affine_inverse()
	for found: Node in meshes:
		var mesh := found as MeshInstance3D
		if mesh.mesh == null:
			continue
		var bounds := mesh.get_aabb()
		for i in 8:
			var local := back * mesh.global_transform * bounds.get_endpoint(i)
			var x := camera.unproject_position(local + Vector3(0, foot, 0)).x
			out = Vector2(minf(out.x, x), maxf(out.y, x))
	return out


# How long one floor's turn is: a double entry's two floors share it.
func _turn_s() -> float:
	return GROUP_S * (0.5 if _double else 1.0)


# When the floor `below` the newest starts: a double entry's lower floor first, even where it stands in the body.
func _from_s(below: int) -> float:
	return start_s() + (_turn_s() if _double and below == 0 else 0.0)


# When the newest floor has arrived.
func _landed_s() -> float:
	return _from_s(0) + TRAVEL_SHARE * _turn_s()


func _hop() -> float:
	var share := (time_s - _landed_s()) / HOP_S
	if _stars < HOP_STARS or share <= 0.0 or share >= 1.0:
		return 0.0
	return HOP_HIGH * absf(sin(share * PI * HOPS))
