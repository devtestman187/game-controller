## Hangs the big crown in a free piece of sky that a page names, in place of over the houses: the lobby's join card
## leaves no room there. The crown and its rays are scaled to fit, over no toy.
extends RefCounted

const Crown := preload("res://scripts/town/town_crown.gd")
const Surround := preload("res://scripts/house/house_sky.gd")
const Layout := preload("res://scripts/house/house_layout.gd")

## The first piece is taken while the crown with its rays gets at least this across, px at SCREEN_HIGH_PX lines.
const FIRST_LEAST_PX := 220.0
## Kept free around the rays, px at SCREEN_HIGH_PX lines.
const AIR_PX := 6.0


## Of `rooms` (screen px, the best one first), each cut off above the `toys`, or beside them down to their feet: the
## first when the crown has room there, else the one with the most.
static func spot(rooms: Array[Rect2], toys: Rect2, view: Vector2) -> Rect2:
	var s := view.y / Layout.SCREEN_HIGH_PX
	var clear: Array[Rect2] = [Rect2(0, 0, view.x, toys.position.y), Rect2(0, 0, toys.position.x, toys.end.y),
		Rect2(toys.end.x, 0, view.x - toys.end.x, toys.end.y)]
	var best := Rect2()
	for i in rooms.size():
		for part in clear:
			var cut := rooms[i].intersection(part).grow(-AIR_PX * s)
			var across := minf(cut.size.x, cut.size.y)
			if i == 0 and across >= FIRST_LEAST_PX * s:
				return cut
			if across > minf(best.size.x, best.size.y):
				best = cut
	return best


## Puts the crown's holder in the middle of `room` as the camera at `eye` sees it, in the plane of the houses' middle.
static func place(holder: Node3D, eye: Transform3D, view: Vector2, room: Rect2) -> void:
	var focal := view.y * 0.5 / tan(deg_to_rad(Layout.FOV_DEG) * 0.5)
	var from_middle := room.get_center() - view * 0.5
	var way := eye.basis * Vector3(from_middle.x / focal, -from_middle.y / focal, -1.0)
	# `way` is one unit deep, so how far along it is also the depth the sizes shrink by.
	var deep := -eye.origin.z / way.z
	var across := 2.0 * Surround.LIGHT_RADIUS * focal / deep
	var size := clampf(minf(room.size.x, room.size.y) / across, 0.0, 1.0)
	var middle := Vector3(0, (Crown.FOOT + Crown.TIP) * 0.5 * Surround.CROWN_SCALE, 0)
	holder.scale = Vector3.ONE * size
	holder.position = eye.origin + way * deep - middle * size
