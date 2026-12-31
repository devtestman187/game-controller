## The prizes that stand in the trophy house's floors (plan section 1): Rally's gold or silver cup with the player's
## car beside it, or the car alone (house_cups.gd), and Shape Race's statue (house_statue.gd), at most 500 triangles
## each. A raw prize is made once, its foot at 0 and centered; a floor takes it scaled and moved so that the camera
## sees all of it at any turn (house_sight.gd, house_turn.gd), into the house's one mesh.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HouseSight := preload("res://scripts/house/house_sight.gd")
const HouseMotion := preload("res://scripts/house/house_motion.gd")
const HouseTurn := preload("res://scripts/house/house_turn.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Stand := preload("res://scripts/town/town_stand.gd")

## How much of its room's width and depth a prize takes at most.
const FILL_WIDE := 0.93
const FILL_DEEP := 0.93
## The least a prize's foot is lifted over its ledge, so that the stars in front hide little of it.
const LIFT := 0.085
## How far a prize's front, at any turn, stays behind the room's front: as near to the edges as it gets, to be hidden
## least.
const BEHIND_FRONT := 0.01
## The depth of the golden floor's room before its frame: more than any pressed prize takes.
const BEFORE_DEEP := 1.6
## The corners HouseTurn measures in one step (about 1 ms on a PC), and the most a prize has: a cup and a car of 500
## triangles each, or a statue or car alone. A prize with more is finished by the fit.
const MEASURED_A_STEP := 800
const CUP_CORNERS_MOST := 3000
const CORNERS_MOST := 1500

static var _raw: Dictionary[String, Array] = {}
static var _boxes: Dictionary[String, AABB] = {}
static var _turns: Dictionary[String, HouseTurn] = {}
## Where a raw prize goes, by the prize, its room and the camera's sight into it.
static var _places: Dictionary[String, Transform3D] = {}
static var _lefts: Dictionary[String, Vector2] = {}


## The prize as mesh arrays (vertex, normal, color; three corners a triangle), built once for a color set; the caller
## must not change it. `tall` is for the last game's tall floor, whose cup has its car small at its foot.
static func raw(puzzle: String, stars: int, look: PlayerLook, tall := false) -> Array:
	var key := _key(puzzle, stars, look, tall)
	if not _raw.has(key):
		var source := HouseCups.of(stars, look, tall).arrays if puzzle == "" else _statue(puzzle, look)
		# The tall floor's car stands before its cup: turned about two axes they would pass through each other.
		_keep(key, source, 0 if tall else _cup_corners(puzzle, stars, look))
	return _raw[key]


## Where the prize of a floor standing at `foot` goes. A plain floor's is inside its frame. The golden floor's stands
## before it, over the stars, as wide as the roof and as high as the floor, so that it is the one big prize.
static func prize_room(each: HouseFloor, houses: int, foot: float) -> AABB:
	if not each.golden:
		return HouseMesh.inside(each, houses, foot)
	var half := (Sizes.width(houses) + Sizes.ROOF_MORE) * 0.5
	var low := foot + HouseMesh.star_top(each, houses)
	var high := HouseMesh.floor_top(each, foot) - low
	return AABB(Vector3(-half, low, HouseSight.STAR_Z), Vector3(half * 2.0, high, BEFORE_DEEP))


## What makes `each`'s raw prize ahead, each a step of its own; none once it is made and measured.
static func ready_steps(each: HouseFloor, look: PlayerLook) -> Array[Step]:
	var out: Array[Step] = []
	var key := _key(each.puzzle, each.stars, look, each.golden)
	if _raw.has(key) and _turns[key].is_measured():
		return out
	if not _raw.has(key):
		if each.puzzle != "":
			out.append(Step.new("model", HouseStatue.read.bind(each.puzzle)))
			out.append(Step.new("statue", HouseStatue.ahead.bind(each.puzzle, look.ink())))
		else:
			out.append(Step.new("car", HouseCups.car.bind(look)))
			if each.stars > HouseFloor.STARS_LEAST:
				var cup := HouseCups.gold if each.stars == HouseFloor.STARS_MOST else HouseCups.silver
				out.append(Step.new("cup", cup.bind(look.ink())))
				out.append(Step.new("pair", HouseCups.of.bind(each.stars, look, each.golden)))
		out.append(Step.new("prize", raw.bind(each.puzzle, each.stars, look, each.golden)))
	var most := CUP_CORNERS_MOST if each.puzzle == "" and each.stars > HouseFloor.STARS_LEAST else CORNERS_MOST
	for i in ceili(float(most) / MEASURED_A_STEP):
		out.append(Step.new("measure", _measure.bind(key)))
	return out


static func _measure(key: String) -> void:
	if _raw.has(key):
		_turns[key].measure(_raw[key][Mesh.ARRAY_VERTEX], MEASURED_A_STEP)


## Works out ahead where floor_with_prize will put the prize of `each`'s floor, for a step of its own.
static func fit_ahead(each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> void:
	raw(each.puzzle, each.stars, look, each.golden)
	_fitted(_key(each.puzzle, each.stars, look, each.golden), prize_room(each, houses,0.0),
		HouseSight.slopes(each, houses, foot))


## And how far that prize can sway and hop there, after fit_ahead() and in a step of its own.
static func sway_ahead(each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> void:
	raw(each.puzzle, each.stars, look, each.golden)
	_left(_key(each.puzzle, each.stars, look, each.golden), prize_room(each, houses,0.0),
		HouseSight.slopes(each, houses, foot))


static func _fitted(key: String, room: AABB, sight: Vector3) -> Transform3D:
	var at := "%s %s %s" % [key, room, sight]
	if not _places.has(at):
		var before := room.position.z >= HouseSight.STAR_Z
		_places[at] = _place_before(key, room, sight) if before else _place(key, room, sight)
	return _places[at]


# HouseTurn.left() for the prize where _fitted() puts it.
static func _left(key: String, room: AABB, sight: Vector3) -> Vector2:
	var at := "%s %s %s" % [key, room, sight]
	if not _lefts.has(at):
		# Nothing hides a prize before the frame from the side, and nothing is behind it.
		var hides := Vector3.ZERO if room.position.z >= HouseSight.STAR_Z else sight
		_lefts[at] = _turns[key].left(_raw[key][Mesh.ARRAY_VERTEX], _fitted(key, room, sight), room, hides)
	return _lefts[at]


## Puts the floor's prize into a house's mesh; `foot` is the floor's, as for HouseMesh.add_floor.
static func add_to(made: HouseMesh, each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> void:
	_put(made, each, look, prize_room(each, houses,foot), Vector2(houses, foot))


## One floor with its prize as a mesh of its own, its foot at 0; `foot` is where it will stand in its house, which
## says how the camera sees into it.
static func floor_with_prize(each: HouseFloor, look: PlayerLook, houses: int, paint: Material,
		foot := Sizes.BASE_HIGH) -> ArrayMesh:
	return made_floor(each, look, houses, foot).mesh(paint)


## The same, as the mesher it is made in.
static func made_floor(each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> HouseMesh:
	var made := HouseMesh.new()
	made.add_floor(each, look, houses, 0.0)
	_put(made, each, look, prize_room(each, houses,0.0), Vector2(houses, foot))
	return made


# `room` is where the prize goes in the mesh being made; `stands` is (houses in the row, the foot its floor will have
# in its house), which says how the camera sees into it and names the prize for the paint.
static func _put(made: HouseMesh, each: HouseFloor, look: PlayerLook, into: AABB, stands: Vector2) -> void:
	var sight := HouseSight.slopes(each, int(stands.x), stands.y)
	var id := HouseMotion.prize_id(look.color, stands.y)
	var corners := raw(each.puzzle, each.stars, look, each.golden)
	var key := _key(each.puzzle, each.stars, look, each.golden)
	var place := _fitted(key, into, sight)
	var points: PackedVector3Array = corners[Mesh.ARRAY_VERTEX]
	var left := _left(key, into, sight)
	var marks := _marks(place * points, place.origin.y, left.x, id, _cup_corners(each.puzzle, each.stars, look))
	made.add_corners(corners, place, marks, _turns[key].spins(place, left.y))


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


# Rally's cup stands before the car in the prize's corners (house_cups.gd); nothing else is a cup.
static func _cup_corners(puzzle: String, stars: int, look: PlayerLook) -> int:
	if puzzle != "" or stars <= HouseFloor.STARS_LEAST:
		return 0
	var cup := HouseCups.gold if stars == HouseFloor.STARS_MOST else HouseCups.silver
	var made: HouseStatue = cup.call(look.ink())
	var points: PackedVector3Array = made.arrays[Mesh.ARRAY_VERTEX]
	return points.size()


# Where a raw prize goes in this room: as large as it can be with every corner in the camera's sight at any turn, its
# front at the room's front. `sight` is HouseSight's slopes. What is `deep` behind the front is hidden from below by
# sight.y * deep.
static func _place(key: String, room: AABB, sight: Vector3) -> Transform3D:
	var box := _boxes[key]
	var points: PackedVector3Array = _raw[key][Mesh.ARRAY_VERTEX]
	var need := _turns[key].reach(points, sight)
	var front := room.end.z - BEHIND_FRONT
	var gap := HouseSight.EDGE_Z - front
	var high := room.size.y - HouseTurn.CLEAR
	var size := minf((high - LIFT - sight.x * gap) / need.x,
		(high - (sight.x + sight.y) * gap) / (need.x + sight.y * need.z))
	size = minf(size, (room.size.x * 0.5 - HouseTurn.CLEAR - sight.z * gap) / need.y)
	size = minf(size, minf(room.size.x * FILL_WIDE / box.size.x, room.size.z * FILL_DEEP / need.z))
	var lift := maxf(LIFT, sight.y * (gap + need.z * size))
	var at := Vector3(room.get_center().x, room.position.y + lift, front)
	return Transform3D(Basis.from_scale(Vector3.ONE * size), at)


# Where a raw prize goes before the golden floor's frame: its back just before the stars' faces, as large as the roof's
# width and the floor's height allow, its foot so high that no camera sees it over a star, its top under the floor's.
static func _place_before(key: String, room: AABB, sight: Vector3) -> Transform3D:
	var box := _boxes[key]
	var points: PackedVector3Array = _raw[key][Mesh.ARRAY_VERTEX]
	var need := _turns[key].reach(points, Vector3.ZERO)
	var back := room.position.z + BEHIND_FRONT
	var drop := sight.x * (back - HouseSight.STAR_Z)
	var rise := sight.y * (back - HouseSight.EDGE_Z)
	var high := room.size.y - HouseTurn.CLEAR - LIFT - drop - rise
	var size := high / (need.x + (sight.x + sight.y) * need.z)
	size = minf(size, (room.size.x * FILL_WIDE * 0.5 - HouseTurn.CLEAR) / need.y)
	size = minf(size, room.size.x * FILL_WIDE / box.size.x)
	var front := back + need.z * size
	var lift := LIFT + maxf(0.0, sight.x * (front - HouseSight.STAR_Z))
	var at := Vector3(room.get_center().x, room.position.y + lift, front)
	return Transform3D(Basis.from_scale(Vector3.ONE * size), at)


# A statue looks the same for every number of stars, only larger, and wears no hat.
static func _key(puzzle: String, stars: int, look: PlayerLook, tall := false) -> String:
	if puzzle == "":
		return "rally %d %s %s %s" % [stars, look.paint_key(), look.hat, tall and stars > HouseFloor.STARS_LEAST]
	return "statue %s %s" % [puzzle, look.paint_key()]


# Presses the corners flat, moves them so that the foot is at 0 and the middle over the origin, then sets each piece
# back so far that it can turn (HouseTurn), and files them. The source is shared by others, so it is copied.
static func _keep(key: String, source: Array, cup: int) -> void:
	var corners := source.duplicate()
	var press := Basis.from_scale(Vector3(1.0, 1.0, HouseMotion.DEPTH_KEPT))
	var points: PackedVector3Array = corners[Mesh.ARRAY_VERTEX]
	points = Transform3D(press, Vector3.ZERO) * points
	var box := _box(points)
	var middle := box.get_center()
	var shift := Vector3(-middle.x, -box.position.y, -middle.z)
	points = Transform3D(Basis.IDENTITY, shift) * points
	_turns[key] = HouseTurn.of(points, cup)
	corners[Mesh.ARRAY_VERTEX] = _turns[key].stood(points)
	# A pressed face's normal turns toward the front.
	var light := Basis.from_scale(Vector3(1.0, 1.0, HouseMotion.LIGHT_DEPTH))
	var normals: PackedVector3Array = corners[Mesh.ARRAY_NORMAL]
	for i in normals.size():
		normals[i] = (light.inverse() * normals[i]).normalized()
	corners[Mesh.ARRAY_NORMAL] = normals
	_raw[key] = corners
	_boxes[key] = AABB(box.position + shift, box.size)


static func _box(points: PackedVector3Array) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box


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
