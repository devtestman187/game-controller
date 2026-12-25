## The prizes that stand in the trophy house's floors (plan section 1): Rally's gold or silver cup with the player's
## car beside it, or the car alone, and Shape Race's statue. A raw prize is made once, painted at its corners as the
## town is, its foot at 0 and centered; a floor takes it scaled to its own room, into the house's one mesh.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Cup := preload("res://scripts/town/town_cup.gd")
const Stand := preload("res://scripts/town/town_stand.gd")
const TownFit := preload("res://scripts/town/town_fit.gd")
const TownReward := preload("res://scripts/town/town_reward.gd")
## How much of its room's height, width and depth a prize takes at most; the first of the first two to be reached
## sets its size.
const FILL_HIGH := 0.9
const FILL_WIDE := 0.93
const FILL_DEEP := 0.93
## A prize's lowest corner over the ledge, and its middle's depth: toward the back, where the camera's downward look
## and this lift take it over the stars that stick up from the ledge.
const LIFT := 0.1
const MIDDLE_Z := -0.45
## How far a prize's back stays from the wall.
const WALL_GAP := 0.02
## The car's size against the cup's units, the free strip between the two, and how far the car stands forward.
const CAR_SIZE := 7.2
const CAR_APART := 1.0
const CAR_FORWARD := 8.0
## The silver cup's three shades for the gold cup's three: the same cup, darker by clearly more than a color-blind
## player needs.
const SILVER: Array[Color] = [Color("#8a95ac"), Color("#a9b4c9"), Color("#6a758d")]
const GOLD: Array[Color] = [Cup.GOLD, Cup.LIGHT_GOLD, Cup.DEEP_GOLD]
## How far apart two colors may be and still be the same after a mesh has kept them in bytes.
const SAME_COLOR := 0.012
## The toy shader lights a window from inside by this share of its paint.
const WINDOW_SHINE := 0.35

static var _raw: Dictionary[String, Array] = {}
static var _boxes: Dictionary[String, AABB] = {}
static var _cup: Cup


## The prize as mesh arrays (vertex, normal, color; three corners a triangle), built once for a color set; the caller
## must not change it. This is the one place a prize's mesh comes from: the small sizes of at most 500 triangles
## (statues, house_cups.gd) replace what it builds, and nothing else.
static func raw(puzzle: String, stars: int, look: PlayerLook) -> Array:
	var key := _key(puzzle, stars, look)
	if not _raw.has(key):
		var corners := _rally(stars, look) if puzzle == "" else _statue(puzzle, look)
		_keep(key, corners)
	return _raw[key]


## What makes `each`'s raw prize ahead, each a step of its own; none once it is made.
static func ready_steps(each: HouseFloor, look: PlayerLook) -> Array[Step]:
	var out: Array[Step] = []
	if _raw.has(_key(each.puzzle, each.stars, look)):
		return out
	if each.puzzle == "":
		out.append_array(_cups().car_steps(look))
	else:
		out.append(Step.new("model", TownReward.load_model.bind(each.puzzle)))
	out.append(Step.new("prize", raw.bind(each.puzzle, each.stars, look)))
	return out


## Puts the floor's prize into a house's mesh; `foot` is the floor's, as for HouseMesh.add_floor.
static func add_to(made: HouseMesh, each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> void:
	var corners := raw(each.puzzle, each.stars, look)
	var box := _boxes[_key(each.puzzle, each.stars, look)]
	made.add_corners(corners, _place(box, HouseMesh.inside(each, houses, foot)))


## One floor with its prize as a mesh of its own, its foot at 0: the newest floor, which falls in.
static func floor_with_prize(each: HouseFloor, look: PlayerLook, houses: int, paint: Material) -> ArrayMesh:
	var made := HouseMesh.new()
	made.add_floor(each, look, houses, 0.0)
	add_to(made, each, look, houses, 0.0)
	return made.mesh(paint)


# Where a raw prize with this box goes in this room.
static func _place(box: AABB, room: AABB) -> Transform3D:
	var size := minf(room.size.y * FILL_HIGH / box.size.y, room.size.x * FILL_WIDE / box.size.x)
	size = minf(size, room.size.z * FILL_DEEP / box.size.z)
	var deep := maxf(MIDDLE_Z, room.position.z + box.size.z * size * 0.5 + WALL_GAP)
	var at := Vector3(room.get_center().x, room.position.y + LIFT, deep)
	return Transform3D(Basis.from_scale(Vector3.ONE * size), at)


# A statue looks the same for every number of stars, only larger, and wears no hat.
static func _key(puzzle: String, stars: int, look: PlayerLook) -> String:
	if puzzle == "":
		return "rally %d %s %s" % [stars, look.paint_key(), look.hat]
	return "statue %s %s" % [puzzle, look.paint_key()]


# Moves the corners so that the foot is at 0 and the middle over the origin, and files them.
static func _keep(key: String, corners: Array) -> void:
	var points: PackedVector3Array = corners[Mesh.ARRAY_VERTEX]
	var box := _box(points)
	var middle := box.get_center()
	var shift := Vector3(-middle.x, -box.position.y, -middle.z)
	corners[Mesh.ARRAY_VERTEX] = Transform3D(Basis.IDENTITY, shift) * points
	_raw[key] = corners
	_boxes[key] = AABB(box.position + shift, box.size)


static func _box(points: PackedVector3Array) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box


static func _cups() -> Cup:
	if _cup == null:
		_cup = Cup.new(Kit.new())
	return _cup


static func _empty() -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	out[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	out[Mesh.ARRAY_COLOR] = PackedColorArray()
	return out


# Appends a mesh's surface corner by corner (indexed or not), moved and turned by `place`.
static func _append(to: Array, mesh: ArrayMesh, place: Transform3D) -> void:
	var from := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = from[Mesh.ARRAY_COLOR]
	var order := _order(from)
	var out_points: PackedVector3Array = to[Mesh.ARRAY_VERTEX]
	var out_normals: PackedVector3Array = to[Mesh.ARRAY_NORMAL]
	var out_colors: PackedColorArray = to[Mesh.ARRAY_COLOR]
	var turn := place.basis.orthonormalized()
	for i in order:
		out_points.append(place * points[i])
		out_normals.append(turn * normals[i])
		out_colors.append(colors[i])
	to[Mesh.ARRAY_VERTEX] = out_points
	to[Mesh.ARRAY_NORMAL] = out_normals
	to[Mesh.ARRAY_COLOR] = out_colors


static func _order(arrays: Array) -> PackedInt32Array:
	if arrays[Mesh.ARRAY_INDEX] != null:
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if not indices.is_empty():
			return indices
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	return PackedInt32Array(range(points.size()))


# The car alone for 1 star; a cup on the left and the car on the right for 2 (silver) and 3 (gold).
static func _rally(stars: int, look: PlayerLook) -> Array:
	var out := _empty()
	var car := _cups().car(look)
	var turned := Transform3D(Basis(Vector3.UP, deg_to_rad(Cup.CAR_TURN_DEG)).scaled(Vector3.ONE * CAR_SIZE),
		Vector3.ZERO)
	if stars < 2:
		_append(out, car, turned)
		return out
	_append(out, _cups().plain(look.ink()), Transform3D.IDENTITY)
	if stars < HouseFloor.STARS_MOST:
		_to_silver(out)
	var cup_box := _box(out[Mesh.ARRAY_VERTEX])
	var car_box := turned * car.get_aabb()
	turned.origin = Vector3(cup_box.end.x + CAR_APART - car_box.position.x, -car_box.position.y, CAR_FORWARD)
	_append(out, car, turned)
	return out


static func _to_silver(corners: Array) -> void:
	var colors: PackedColorArray = corners[Mesh.ARRAY_COLOR]
	for i in colors.size():
		for shade in GOLD.size():
			var off := colors[i] - GOLD[shade]
			if absf(off.r) + absf(off.g) + absf(off.b) < SAME_COLOR:
				colors[i] = SILVER[shade]
	corners[Mesh.ARRAY_COLOR] = colors


# The finished model in today's light size, painted as its own shader paints a winner's trophy (toy.gdshader): the
# accents in the winner's color, the soft shade from the color's alpha, lit windows, sails as a cross.
static func _statue(puzzle: String, look: PlayerLook) -> Array:
	var data := TownReward.load_model(puzzle)
	if data == null:
		return _gift(look)
	var from := data.light_arrays
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
	var marks: PackedVector2Array = from[Mesh.ARRAY_TEX_UV]
	var turn := Basis(Vector3.UP, deg_to_rad(TownReward.TURN_DEG))
	var axle := data.axle.normalized()
	var colors := _painted(from, look.ink())
	var out_points := PackedVector3Array()
	var out_normals := PackedVector3Array()
	var out_colors := PackedColorArray()
	for i in _order(from):
		var at := points[i]
		var normal := normals[i]
		if (data.spin_parts >> int(marks[i].x + 0.5)) & 1 == 1:
			at = data.hub + (at - data.hub).rotated(axle, -TownFit.SAILS)
			normal = normal.rotated(axle, -TownFit.SAILS)
		out_points.append(turn * at)
		out_normals.append(turn * normal)
		out_colors.append(colors[i])
	var out := _empty()
	out[Mesh.ARRAY_VERTEX] = out_points
	out[Mesh.ARRAY_NORMAL] = out_normals
	out[Mesh.ARRAY_COLOR] = out_colors
	return out


static func _painted(arrays: Array, winner: Color) -> PackedColorArray:
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var accents: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var glows: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var out := PackedColorArray()
	out.resize(colors.size())
	for i in colors.size():
		var paint := colors[i]
		var accent := accents[i].y
		if accent > 1.0:
			paint = winner.lerp(Color.WHITE, accent - 1.0)
		elif accent > 0.0:
			paint = winner * accent
		var light := colors[i].a + (WINDOW_SHINE if glows[i].y > 0.9 else 0.0)
		out[i] = Color(minf(paint.r * light, 1.0), minf(paint.g * light, 1.0), minf(paint.b * light, 1.0))
	return out


# For a puzzle this build has no model of: a wrapped present on a stand.
static func _gift(look: PlayerLook) -> Array:
	var m := Models.Mesher.new()
	Stand.add(m, look.ink(), Stand.GRASS)
	m.box(Vector3(0, 17.0, 0), Vector3(24.0, 24.0, 24.0), Cup.GOLD)
	m.box(Vector3(0, 17.0, 0), Vector3(25.0, 25.0, 6.0), look.ink())
	m.box(Vector3(0, 17.0, 0), Vector3(6.0, 25.0, 25.0), look.ink())
	for side: float in [-1.0, 1.0]:
		m.ball(Vector3(side * 5.0, 32.0, 0), Vector3(5.5, 3.5, 4.0), look.ink(), Vector2i(8, 4))
	var out := _empty()
	_append(out, m.mesh(null), Transform3D.IDENTITY)
	return out
