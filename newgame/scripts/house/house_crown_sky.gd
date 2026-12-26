## Hangs the big crown in the middle of the picture for a page that leaves it no room over the houses: a card is there
## (the lobby's join card, the board's title). It hangs under the card, down in the gap between the two middle toys or
## over that gap above the toys' heads, whichever lets it be larger, and over no toy. With an odd number of places it
## takes the gap beside the middle one. Where that would leave it too small, the camera makes the room (roomy).
extends RefCounted

const Crown := preload("res://scripts/town/town_crown.gd")
const Surround := preload("res://scripts/house/house_sky.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const HouseRoof := preload("res://scripts/house/house_roof.gd")

## The golden crown is at least this high, as a share of the screen's height; a little more is aimed for, as the
## projected gold is not quite as high as the sum below.
const LEAST_SHARE := 0.09
const LEAST_SPARE := 1.1
## The camera steps back by this share of the least crown at a time, at most this often.
const ROOM_STEP := 0.1
const ROOM_STEPS := 20
## A crown this much higher has grown, px at SCREEN_HIGH_PX lines; less is not worth the towers' height.
const GROWN_PX := 0.5
## A node is never scaled to nothing, which has no inverse.
const SHRUNK_LEAST := 0.001
## Kept free around the rays, px at SCREEN_HIGH_PX lines.
const AIR_PX := 6.0
## The room is at least this much larger than the golden crown, so that its rays still show around it.
const RAYS_LEAST := 1.15
## What the golden crown takes as seen, in town units: as wide as the band's upper edge (the points stand inside it),
## and from its foot to its tips plus the ring's depth as the camera looks down on it.
const GOLD := Vector2(2.0 * Crown.RIM_RADIUS, Crown.TIP + Crown.TIP_BALL - Crown.FOOT + 0.2) \
	* Surround.CROWN_SCALE


## The camera for a row under a card whose foot is at `under` (screen px; 0: the crown is not hung there). `fit` says
## where the row's camera stands with the given px more kept free at the top; `places` and `roof` as for hang().
## The towers give up height only where the crown would be smaller than its least, and only as far as it grows by it.
static func roomy(fit: Callable, under: float, places: Array[Vector3], roof: float, view: Vector2) -> Transform3D:
	var eye: Transform3D = fit.call(0.0)
	if under <= 0.0:
		return eye
	var roofs := _raised(places, roof)
	var least := LEAST_SHARE * LEAST_SPARE * view.y
	var high := _gold_high(eye, view, under, roofs)
	# In small steps, so that no more room is taken than the crown needs.
	for step in range(1, ROOM_STEPS + 1):
		if high >= least:
			break
		var next: Transform3D = fit.call(step * least * ROOM_STEP)
		var next_high := _gold_high(next, view, under, roofs)
		# The gap beside an odd row's middle toy gets narrower as the camera steps back: then nothing is gained.
		if next_high > high + GROWN_PX * view.y / Layout.SCREEN_HIGH_PX:
			eye = next
			high = next_high
	return eye


## `under` is the foot of what hangs over the town (screen px), `places` the houses' feet and `roof` how high the
## toys stand on them.
static func hang(holder: Node3D, camera: Camera3D, under: float, places: Array[Vector3], roof: float) -> void:
	var view := camera.get_viewport().get_visible_rect().size
	_place(holder, camera.transform, view, _room(camera.transform, view, under, _raised(places, roof)))


static func _raised(places: Array[Vector3], roof: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for foot in places:
		out.append(foot + Vector3(0, roof, 0))
	return out


# Where the crown hangs as seen from `eye`.
static func _room(eye: Transform3D, view: Vector2, under: float, roofs: Array[Vector3]) -> Rect2:
	var air := AIR_PX * view.y / Layout.SCREEN_HIGH_PX
	var left := roofs[maxi(roofs.size() / 2 - 1, 0)] + Vector3(Layout.TOY_STANDING_HALF, 0, 0)
	var right := roofs[roofs.size() / 2] + Vector3(-Layout.TOY_STANDING_HALF, 0, 0)
	var top := under + air
	var from := _seen(eye, view, left)
	# A roof's flag flies into the gap, so the crown hangs over the flags' tops there.
	var flags := _seen(eye, view, left + Vector3(0, HouseRoof.POLE + HouseRoof.KNOB, 0)).y
	var gap := Rect2(from.x + air, top, _seen(eye, view, right).x - from.x - 2.0 * air, flags - top - air)
	# Over the heads it may reach past the gap: with an even number of places as far as it likes, as the gap is the
	# picture's middle; with an odd one no further than a place wide, or it would hang over the middle toy.
	var wide := view.x
	if roofs.size() % 2 == 1:
		wide = 2.0 * (_seen(eye, view, roofs[roofs.size() / 2]).x - gap.get_center().x)
	var heads := _seen(eye, view, left + Vector3(0, Layout.TOY_STANDING_HIGH, 0)).y
	var over := Rect2(gap.get_center().x - wide * 0.5, top, wide, heads - top - air)
	return over if _size(eye, view, over) > _size(eye, view, gap) else gap


static func _focal(view: Vector2) -> float:
	return view.y * 0.5 / tan(deg_to_rad(Layout.FOV_DEG) * 0.5)


# Where a point of the town is in the picture.
static func _seen(eye: Transform3D, view: Vector2, point: Vector3) -> Vector2:
	var at := eye.affine_inverse() * point
	return view * 0.5 + Vector2(at.x, -at.y) * _focal(view) / -at.z


# The holder's scale at which the golden crown fits `room`: never larger than it is made, unless the towers are so tall
# and the camera so far that it would be under its least.
static func _size(eye: Transform3D, view: Vector2, room: Rect2) -> float:
	var ppu := _px_per_unit(eye, view, room.get_center())
	var fits := room.size / (GOLD * RAYS_LEAST * ppu)
	return clampf(minf(fits.x, fits.y), 0.0, maxf(1.0, LEAST_SHARE * LEAST_SPARE * view.y / (GOLD.y * ppu)))


# How high the golden crown is seen from `eye`, px.
static func _gold_high(eye: Transform3D, view: Vector2, under: float, roofs: Array[Vector3]) -> float:
	var room := _room(eye, view, under, roofs)
	return GOLD.y * _size(eye, view, room) * _px_per_unit(eye, view, room.get_center())


# The way from the camera through a place of the picture, one unit deep.
static func _way(eye: Transform3D, view: Vector2, at: Vector2) -> Vector3:
	var from_middle := at - view * 0.5
	return eye.basis * Vector3(from_middle.x / _focal(view), -from_middle.y / _focal(view), -1.0)


# Px a town unit takes in the plane of the houses' middle, seen at `at`.
static func _px_per_unit(eye: Transform3D, view: Vector2, at: Vector2) -> float:
	return _focal(view) / (-eye.origin.z / _way(eye, view, at).z)


# The crown hangs at the room's top; rays that would reach past the room are drawn in.
static func _place(holder: Node3D, eye: Transform3D, view: Vector2, room: Rect2) -> void:
	var size := _size(eye, view, room)
	var rays := 2.0 * Surround.LIGHT_RADIUS * size * _px_per_unit(eye, view, room.get_center())
	var drawn := Vector2.ONE if rays <= 0.0 else (room.size / rays).clamp(Vector2.ZERO, Vector2.ONE)
	var at := Vector2(room.get_center().x, room.position.y + minf(rays, room.size.y) * 0.5)
	var way := _way(eye, view, at)
	var middle := Vector3(0, (Crown.FOOT + Crown.TIP) * 0.5 * Surround.CROWN_SCALE, 0)
	holder.scale = Vector3.ONE * size
	holder.position = eye.origin - way * (eye.origin.z / way.z) - middle * size
	var light := holder.get_node("Light") as Node3D
	light.scale = Vector3(drawn.x, drawn.y, 1)
	light.position = middle * (1.0 - drawn.y)


## The hung crown shrunk about its own middle to `share` of its size, gone at 0: `hung` is how it was hung.
static func shrink(holder: Node3D, hung: Transform3D, share: float) -> void:
	var middle := Vector3(0, (Crown.FOOT + Crown.TIP) * 0.5 * Surround.CROWN_SCALE, 0)
	var size := maxf(share, SHRUNK_LEAST)
	holder.transform = Transform3D(hung.basis.scaled(Vector3.ONE * size), hung.origin + hung.basis * middle * (1.0 - size))
	holder.visible = share > 0.0
