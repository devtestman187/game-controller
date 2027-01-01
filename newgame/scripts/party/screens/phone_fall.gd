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
## The newest floor's sides on the screen, and the camera's place and view they were taken with; no view: not taken.
var _seen_sides := Vector2.ZERO
var _seen_from := Transform3D.IDENTITY
var _seen_view := Vector2.ZERO
## How often the sides were taken.
var measures := 0


## `group` is the floor's turn among the big screen's groups of stars (house_moment.gd), from 0.
func _init(stars := 1, double := false, group := 0) -> void:
	_stars = stars
	_double = double
	_group = group


## When this house's new floor starts.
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


## What the floor counts: the last game's golden one counts its stars twice.
func text() -> String:
	return "+%d" % (_stars * (HouseFloor.GOLDEN_COUNTS if _double else 1))


## How large the "+" is now, 0 (not there) to 1.
func sign_size() -> float:
	return clampf((time_s - _landed_s()) / SIGN_GROW_S, 0.0, 1.0)


## Puts the house, which stands with its newest floor apart, and its toy where they are now. `eye` is the camera's
## place in the house's own space.
func pose(house: House, toy: Node3D, floors: Array[HouseFloor], eye: Vector3) -> void:
	var newest := house.get_node("Newest") as Node3D
	_newest = newest
	var high := Sizes.PART * floors[-1].parts()
	var foot := Sizes.BASE_HIGH + Sizes.PART * HouseFloor.parts_of(floors.slice(0, floors.size() - 1))
	var rest := Vector3(0, foot, 0)
	# The tall floor starts as much nearer and higher as half of it would: larger, it would fly over the toy's face.
	var reach := 1.0 / floors[-1].counts()
	var far := rest + ((eye - rest) * TO_EYE_SHARE + Vector3(0, UP_SHARE * high, 0)) * reach
	newest.visible = time_s >= start_s()
	newest.position = far.lerp(rest, smoothstep(0.0, 1.0, (time_s - start_s()) / (TRAVEL_SHARE * GROUP_S)))
	# The roof stays on the old floors until just before the floor comes.
	var roof_low := high * (1.0 - smoothstep(0.0, 1.0, (time_s - start_s() + LIFT_S) / LIFT_S))
	(house.get_node("Roof") as Node3D).position = Vector3(0, foot + high - roof_low, 0)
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


## The "+" beside the newest floor as `camera` sees it: right of the house, or left of it where `area` has no room
## there, so that it covers neither the prize nor the toy.
func place_sign(plus: Label, camera: Camera3D, floors: Array[HouseFloor], area: Rect2) -> void:
	var grown := sign_size()
	plus.visible = grown > 0.0 and not floors.is_empty()
	if not plus.visible:
		return
	var view := camera.get_viewport().get_visible_rect().size
	var high := int(view.y * SIGN_TEXT)
	plus.text = text()
	plus.add_theme_font_size_override("font_size", high)
	plus.add_theme_constant_override("outline_size", int(high * SIGN_EDGE))
	plus.reset_size()
	# The floor's middle, at the front of the house, and the sides of all that the newest floor shows, at rest.
	var middle := Sizes.BASE_HIGH + Sizes.PART * (HouseFloor.parts_of(floors) - floors[-1].parts() * 0.5)
	var front := (Sizes.DEEP + Sizes.ROOF_MORE) * 0.5
	var sides := _sides(camera, middle - Sizes.PART * floors[-1].parts() * 0.5)
	var gap := view.x * SIGN_GAP
	var x := sides.y + gap
	if x + plus.size.x + plus.get_theme_constant("outline_size") * 0.5 > area.end.x:
		# Closer on this side: the buttons are just beyond.
		x = sides.x - gap * 0.25 - plus.size.x
	var y := camera.unproject_position(Vector3(0, middle, front)).y - plus.size.y * 0.5
	var bottom := area.end.y
	if buttons.has_area() and x < buttons.end.x and x + plus.size.x > buttons.position.x:
		bottom = minf(bottom, buttons.position.y)
	# Whole inside the area, its dark edge too.
	var edge := float(plus.get_theme_constant("outline_size")) * 0.5
	x = clampf(x, area.position.x + edge, area.end.x - plus.size.x - edge)
	plus.position = Vector2(x, maxf(area.position.y, minf(y, bottom - plus.size.y)))
	plus.pivot_offset = plus.size * 0.5
	plus.scale = Vector2.ONE * grown


## The house was built anew: what was measured of it no longer counts.
func measure_anew() -> void:
	_seen_view = Vector2.ZERO


# The leftmost and rightmost place on the screen of the newest floor's meshes, its foot put at height `foot`. The floor
# rests and the camera stands while the "+" shows, so they are taken once.
func _sides(camera: Camera3D, foot: float) -> Vector2:
	var view := camera.get_viewport().get_visible_rect().size
	if view != _seen_view or camera.global_transform != _seen_from:
		_seen_view = view
		_seen_from = camera.global_transform
		_seen_sides = _take_sides(camera, foot)
		measures += 1
	return _seen_sides


func _take_sides(camera: Camera3D, foot: float) -> Vector2:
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


# When the newest floor has arrived.
func _landed_s() -> float:
	return start_s() + TRAVEL_SHARE * GROUP_S


func _hop() -> float:
	var share := (time_s - _landed_s()) / HOP_S
	if _stars < HOP_STARS or share <= 0.0 or share >= 1.0:
		return 0.0
	return HOP_HIGH * absf(sin(share * PI * HOPS))
