## The prizes that stand in the trophy house's floors (plan section 1): Rally's gold or silver cup with the player's
## car beside it, or the car alone (house_cups.gd), and Shape Race's statue (house_statue.gd), at most 500 triangles
## each. A raw prize is made once, its foot at 0 and centered; a floor takes it scaled and moved so that the camera
## sees all of it (house_sight.gd), into the house's one mesh.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HouseSight := preload("res://scripts/house/house_sight.gd")
const HouseMotion := preload("res://scripts/house/house_motion.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Stand := preload("res://scripts/town/town_stand.gd")

## How much of its room's width and depth a prize takes at most.
const FILL_WIDE := 0.93
const FILL_DEEP := 0.93
## A prize is pressed to this share of its depth. Seen from the front it looks the same, and the less deep it is, the
## less the edges around it hide, so the taller it can be.
const DEPTH_KEPT := 0.4
## The least a prize's foot is lifted over its ledge, so that the stars in front hide little of it.
const LIFT := 0.085
## What stays free over a prize's highest corner and beside its widest, as seen by the camera.
const CLEAR := 0.01
## How far a prize's front stays behind the room's front: as near to the edges as it gets, to be hidden least.
const BEHIND_FRONT := 0.01
## What stays free beside a swaying corner: half of CLEAR, which is all a prize fitted to the width has to give.
const SIDE_CLEAR := 0.005

static var _raw: Dictionary[String, Array] = {}
static var _boxes: Dictionary[String, AABB] = {}


## The prize as mesh arrays (vertex, normal, color; three corners a triangle), built once for a color set; the caller
## must not change it.
static func raw(puzzle: String, stars: int, look: PlayerLook) -> Array:
	var key := _key(puzzle, stars, look)
	if not _raw.has(key):
		_keep(key, _rally(stars, look) if puzzle == "" else _statue(puzzle, look))
	return _raw[key]


## What makes `each`'s raw prize ahead, each a step of its own; none once it is made.
static func ready_steps(each: HouseFloor, look: PlayerLook) -> Array[Step]:
	var out: Array[Step] = []
	if _raw.has(_key(each.puzzle, each.stars, look)):
		return out
	if each.puzzle != "":
		out.append(Step.new("model", HouseStatue.of.bind(each.puzzle, look.ink())))
	else:
		out.append(Step.new("car", HouseCups.car.bind(look)))
		if each.stars > HouseFloor.STARS_LEAST:
			var cup := HouseCups.gold if each.stars == HouseFloor.STARS_MOST else HouseCups.silver
			out.append(Step.new("cup", cup.bind(look.ink())))
	out.append(Step.new("prize", raw.bind(each.puzzle, each.stars, look)))
	return out


## Puts the floor's prize into a house's mesh; `foot` is the floor's, as for HouseMesh.add_floor.
static func add_to(made: HouseMesh, each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> void:
	_put(made, each, look, HouseMesh.inside(each, houses, foot), Vector2(houses, foot))


## One floor with its prize as a mesh of its own, its foot at 0; `foot` is where it will stand in its house, which
## says how the camera sees into it.
static func floor_with_prize(each: HouseFloor, look: PlayerLook, houses: int, paint: Material,
		foot := Sizes.BASE_HIGH) -> ArrayMesh:
	var made := HouseMesh.new()
	made.add_floor(each, look, houses, 0.0)
	_put(made, each, look, HouseMesh.inside(each, houses, 0.0), Vector2(houses, foot))
	return made.mesh(paint)


# `room` is where the prize goes in the mesh being made; `stands` is (houses in the row, the foot its floor will have
# in its house), which says how the camera sees into it and names the prize for the paint.
static func _put(made: HouseMesh, each: HouseFloor, look: PlayerLook, room: AABB, stands: Vector2) -> void:
	var sight := HouseSight.slopes(each, int(stands.x), stands.y)
	var id := HouseMotion.prize_id(look.color, stands.y)
	var corners := raw(each.puzzle, each.stars, look)
	var place := _place(_key(each.puzzle, each.stars, look), room, sight)
	var points: PackedVector3Array = corners[Mesh.ARRAY_VERTEX]
	points = place * points
	made.add_corners(corners, place, _marks(points, place.origin.y, _sway_share(points, place.origin.y, room, sight),
		id, _cup_corners(each, look)))


# How each placed corner of a prize moves: all of it sways or all of it bobs, by its height over `foot`. The first
# `cup` corners are a cup's and gleam too.
static func _marks(points: PackedVector3Array, foot: float, share: float, id: int, cup: int) -> PackedVector2Array:
	var kind := HouseMotion.Kind.SWAY
	# By turns up the house, and from house to house, unless the room is too narrow to sway in.
	if share < HouseMotion.SWAY_LEAST_SHARE or (id / HouseMotion.ID_COLOR + id % HouseMotion.ID_COLOR) % 2 == 1:
		kind = HouseMotion.Kind.BOB
	var plain := HouseMotion.code(kind, id, share)
	var shiny := HouseMotion.code(kind, id, share, true)
	var out := PackedVector2Array()
	out.resize(points.size())
	for i in points.size():
		out[i] = Vector2(maxf(0.0, points[i].y - foot), shiny if i < cup else plain)
	return out


# How much of the sway fits, 0 to 1: no corner may come nearer than SIDE_CLEAR to what hides it from the side.
static func _sway_share(points: PackedVector3Array, foot: float, room: AABB, sight: Vector3) -> float:
	var front := room.end.z - BEHIND_FRONT
	var gap := HouseSight.EDGE_Z - front
	var most := HouseMotion.SWAY_SLOPE
	for point in points:
		var high := point.y - foot
		if high > 0.001:
			var free := room.size.x * 0.5 - SIDE_CLEAR - sight.z * (gap + front - point.z) - absf(point.x)
			most = minf(most, free / high)
	return maxf(0.0, most) / HouseMotion.SWAY_SLOPE


# Rally's cup stands before the car in the prize's corners (house_cups.gd); nothing else is a cup.
static func _cup_corners(each: HouseFloor, look: PlayerLook) -> int:
	if each.puzzle != "" or each.stars <= HouseFloor.STARS_LEAST:
		return 0
	var cup := HouseCups.gold if each.stars == HouseFloor.STARS_MOST else HouseCups.silver
	var made: HouseStatue = cup.call(look.ink())
	var points: PackedVector3Array = made.arrays[Mesh.ARRAY_VERTEX]
	return points.size()




# Where a raw prize goes in this room: as large as it can be with every corner in the camera's sight, its front at the
# room's front. `sight` is HouseSight's slopes. A corner `back` behind the prize's front is seen lower by sight.x *
# back, hidden from below by sight.y * back, and from the side by sight.z * back.
static func _place(key: String, room: AABB, sight: Vector3) -> Transform3D:
	var box := _boxes[key]
	var points: PackedVector3Array = _raw[key][Mesh.ARRAY_VERTEX]
	var reach := 0.0
	var aside := 0.0
	for point in points:
		var back := box.end.z - point.z
		reach = maxf(reach, point.y + sight.x * back)
		aside = maxf(aside, absf(point.x) + sight.z * back)
	var front := room.end.z - BEHIND_FRONT
	var gap := HouseSight.EDGE_Z - front
	var high := room.size.y - CLEAR
	var size := minf((high - LIFT - sight.x * gap) / reach,
		(high - (sight.x + sight.y) * gap) / (reach + sight.y * box.size.z))
	size = minf(size, (room.size.x * 0.5 - CLEAR - sight.z * gap) / aside)
	size = minf(size, minf(room.size.x * FILL_WIDE / box.size.x, room.size.z * FILL_DEEP / box.size.z))
	var lift := maxf(LIFT, sight.y * (gap + box.size.z * size))
	var at := Vector3(room.get_center().x, room.position.y + lift, front - box.end.z * size)
	return Transform3D(Basis.from_scale(Vector3.ONE * size), at)


# A statue looks the same for every number of stars, only larger, and wears no hat.
static func _key(puzzle: String, stars: int, look: PlayerLook) -> String:
	if puzzle == "":
		return "rally %d %s %s" % [stars, look.paint_key(), look.hat]
	return "statue %s %s" % [puzzle, look.paint_key()]


# Presses the corners flat, moves them so that the foot is at 0 and the middle over the origin, and files them. The
# source is shared by others, so it is copied.
static func _keep(key: String, source: Array) -> void:
	var corners := source.duplicate()
	var press := Basis.from_scale(Vector3(1.0, 1.0, DEPTH_KEPT))
	var points: PackedVector3Array = corners[Mesh.ARRAY_VERTEX]
	points = Transform3D(press, Vector3.ZERO) * points
	var box := _box(points)
	var middle := box.get_center()
	var shift := Vector3(-middle.x, -box.position.y, -middle.z)
	corners[Mesh.ARRAY_VERTEX] = Transform3D(Basis.IDENTITY, shift) * points
	# A pressed face's normal turns toward the front.
	var normals: PackedVector3Array = corners[Mesh.ARRAY_NORMAL]
	for i in normals.size():
		normals[i] = (press.inverse() * normals[i]).normalized()
	corners[Mesh.ARRAY_NORMAL] = normals
	_raw[key] = corners
	_boxes[key] = AABB(box.position + shift, box.size)


static func _box(points: PackedVector3Array) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box


static func _rally(stars: int, look: PlayerLook) -> Array:
	return HouseCups.of(stars, look).arrays


static func _statue(puzzle: String, look: PlayerLook) -> Array:
	var statue := HouseStatue.of(puzzle, look.ink())
	return _gift(look) if statue == null else statue.arrays


# For a puzzle this build has no model of: a wrapped present on a stand.
static func _gift(look: PlayerLook) -> Array:
	var m := Models.Mesher.new()
	var gold := HouseCups.GOLD[HouseCups.Tone.BODY]
	Stand.add(m, look.ink(), Stand.GRASS)
	m.box(Vector3(0, 17.0, 0), Vector3(24.0, 24.0, 24.0), gold)
	m.box(Vector3(0, 17.0, 0), Vector3(25.0, 25.0, 6.0), look.ink())
	m.box(Vector3(0, 17.0, 0), Vector3(6.0, 25.0, 25.0), look.ink())
	for side: float in [-1.0, 1.0]:
		m.ball(Vector3(side * 5.0, 32.0, 0), Vector3(5.5, 3.5, 4.0), look.ink(), Vector2i(8, 4))
	var from := m.mesh(null).surface_get_arrays(0)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
		out[slot] = from[slot]
	return out
