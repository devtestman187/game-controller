## Hangs the big crown in the middle of the picture for a page that leaves it no room over the houses: the lobby's
## join card is there. It hangs under the card, down in the gap between the two middle toys or over that gap above the
## toys' heads, whichever lets it be larger, and over no toy. With an odd number of places it takes the gap beside the
## middle one.
extends RefCounted

const Crown := preload("res://scripts/town/town_crown.gd")
const Surround := preload("res://scripts/house/house_sky.gd")
const Layout := preload("res://scripts/house/house_layout.gd")

## Kept free around the rays, px at SCREEN_HIGH_PX lines.
const AIR_PX := 6.0
## The room is at least this much larger than the golden crown, so that its rays still show around it.
const RAYS_LEAST := 1.15
## What the golden crown takes as seen, in town units: as wide as the band's upper edge (the points stand inside it),
## and from its foot to its tips plus the ring's depth as the camera looks down on it.
const GOLD := Vector2(2.0 * Crown.RIM_RADIUS, Crown.TIP + Crown.TIP_BALL - Crown.FOOT + 0.2) \
	* Surround.CROWN_SCALE


## `under` is the foot of what hangs over the town (screen px), `places` the houses' feet and `roof` how high the
## toys stand on them.
static func hang(holder: Node3D, camera: Camera3D, under: float, places: Array[Vector3], roof: float) -> void:
	var view := camera.get_viewport().get_visible_rect().size
	var air := AIR_PX * view.y / Layout.SCREEN_HIGH_PX
	var left := places[maxi(places.size() / 2 - 1, 0)] + Vector3(Layout.TOY_STANDING_HALF, roof, 0)
	var right := places[places.size() / 2] + Vector3(-Layout.TOY_STANDING_HALF, roof, 0)
	var top := under + air
	var from := camera.unproject_position(left)
	var gap := Rect2(from.x + air, top, camera.unproject_position(right).x - from.x - 2.0 * air, from.y - top - air)
	# Over the heads it may reach past the gap: with an even number of places as far as it likes, as the gap is the
	# picture's middle; with an odd one no further than a place wide, or it would hang over the middle toy.
	var wide := view.x
	if places.size() % 2 == 1:
		wide = 2.0 * (camera.unproject_position(places[places.size() / 2]).x - gap.get_center().x)
	var heads := camera.unproject_position(left + Vector3(0, Layout.TOY_STANDING_HIGH, 0)).y
	var over := Rect2(gap.get_center().x - wide * 0.5, top, wide, heads - top - air)
	_place(holder, camera, over if _size(camera, over) > _size(camera, gap) else gap)


# The holder's scale at which the golden crown fits `room`, never larger than it is made.
static func _size(camera: Camera3D, room: Rect2) -> float:
	var fits := room.size / (GOLD * RAYS_LEAST * _px_per_unit(camera, room.get_center()))
	return clampf(minf(fits.x, fits.y), 0.0, 1.0)


# The way from the camera through a place of the picture, one unit deep.
static func _way(camera: Camera3D, at: Vector2) -> Vector3:
	var view := camera.get_viewport().get_visible_rect().size
	var focal := view.y * 0.5 / tan(deg_to_rad(Layout.FOV_DEG) * 0.5)
	var from_middle := at - view * 0.5
	return camera.transform.basis * Vector3(from_middle.x / focal, -from_middle.y / focal, -1.0)


# Px a town unit takes in the plane of the houses' middle, seen at `at`.
static func _px_per_unit(camera: Camera3D, at: Vector2) -> float:
	var focal := camera.get_viewport().get_visible_rect().size.y * 0.5 / tan(deg_to_rad(Layout.FOV_DEG) * 0.5)
	return focal / (-camera.transform.origin.z / _way(camera, at).z)


# The crown hangs at the room's top; rays that would reach past the room are drawn in.
static func _place(holder: Node3D, camera: Camera3D, room: Rect2) -> void:
	var size := _size(camera, room)
	var rays := 2.0 * Surround.LIGHT_RADIUS * size * _px_per_unit(camera, room.get_center())
	var drawn := Vector2.ONE if rays <= 0.0 else (room.size / rays).clamp(Vector2.ZERO, Vector2.ONE)
	var at := Vector2(room.get_center().x, room.position.y + minf(rays, room.size.y) * 0.5)
	var way := _way(camera, at)
	var middle := Vector3(0, (Crown.FOOT + Crown.TIP) * 0.5 * Surround.CROWN_SCALE, 0)
	holder.scale = Vector3.ONE * size
	holder.position = camera.transform.origin - way * (camera.transform.origin.z / way.z) - middle * size
	var light := holder.get_node("Light") as Node3D
	light.scale = Vector3(drawn.x, drawn.y, 1)
	light.position = middle * (1.0 - drawn.y)
