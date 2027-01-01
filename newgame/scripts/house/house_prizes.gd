## The prizes that stand in the trophy house's floors (plan section 1): Rally's gold or silver cup with the player's
## car beside it, or the car alone (house_cups.gd), and Shape Race's statue (house_statue.gd), at most 500 triangles
## each. A raw prize is made once, its foot at 0 and centered; a floor takes it scaled and moved so that the camera
## sees all of it at any turn (house_sight.gd, house_turn.gd), into the house's one mesh.
extends RefCounted

const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HousePrize := preload("res://scripts/house/house_prize.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HouseSight := preload("res://scripts/house/house_sight.gd")
const HouseMotion := preload("res://scripts/house/house_motion.gd")
const HouseTurn := preload("res://scripts/house/house_turn.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Step := preload("res://scripts/town/town_step.gd")
const KeptFew := preload("res://scripts/kept_few.gd")
const GIFT := "res://scripts/house/house_gift.gd"

## How much of its room's width and depth a prize takes at most.
const FILL_WIDE := 0.93
const FILL_DEEP := 0.93
## The least a prize's foot is lifted over its ledge, so that the stars in front hide little of it.
const LIFT := 0.085
## How far a prize's front, at any turn, stays behind the room's front: as near to the edges as it gets, to be hidden
## least.
const BEHIND_FRONT := 0.01
## More than any pressed prize is deep.
const BEFORE_DEEP := 1.6
## The corners HouseTurn measures in one step (about 1 ms on a PC), and the most a prize has: a cup and a car of 500
## triangles each, or a statue or car alone. A prize with more is finished by the fit.
const MEASURED_A_STEP := 800
const CUP_CORNERS_MOST := 3000
const CORNERS_MOST := 1500

## What the raw prizes may take, in bytes: those of eight players' full houses (6.5 MB) stay. A house keeps its own
## floors, so a dropped prize is only made again for a new one.
const RAW_BYTES := 7500000
## How many prizes' places are kept: more than eight full houses have floors, in two widths of the street.
const PLACES_MOST := 200

## HousePrize, by _key().
static var _raw := KeptFew.new(RAW_BYTES)
## Where a raw prize goes and what it has left there (Transform3D, Vector2), by the prize, its room and the camera's
## sight into it. Each costs 1.
static var _places := KeptFew.new(PLACES_MOST)
static var _lefts := KeptFew.new(PLACES_MOST)


## The prize as mesh arrays (vertex, normal, color; three corners a triangle), built once for a color set; the caller
## must not change it. `tall` is for the last game's tall floor.
static func raw(puzzle: String, stars: int, look: PlayerLook, tall := false) -> Array:
	return _prize(puzzle, stars, look, tall).arrays


static func _prize(puzzle: String, stars: int, look: PlayerLook, tall: bool) -> HousePrize:
	var key := _key(puzzle, stars, look, tall)
	if not _raw.has(key):
		var source := HouseCups.of(stars, look, tall).arrays if puzzle == "" else _statue(puzzle, look)
		# One axis for the tall floor's cup and car: about two they would pass through each other.
		var made := HousePrize.of(source, 0 if tall else _cup_corners(puzzle, stars, look))
		_raw.put(key, made, made.bytes())
	return _raw.take(key)


## Where a floor's prize goes. A golden floor's stands before the frame, over the stars and as wide as the roof.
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
	var made: HousePrize = _raw.take(key)
	if made != null and made.turn.is_measured():
		return out
	if made == null:
		if each.puzzle != "":
			out.append(Step.new("model", HouseStatue.read.bind(each.puzzle)))
			out.append(Step.new("statue", HouseStatue.ahead.bind(each.puzzle, look.ink())))
		else:
			out.append(Step.new("head", HouseCups.head_ahead.bind(look)))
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
	var made: HousePrize = _raw.take(key)
	if made != null:
		made.turn.measure(made.corners(), MEASURED_A_STEP)


## Works out ahead where made_floor will put the prize of `each`'s floor, for a step of its own.
static func fit_ahead(each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> void:
	_fitted(each, look, prize_room(each, houses, 0.0), HouseSight.slopes(each, houses, foot))


## And how far that prize can sway and hop there, after fit_ahead() and in a step of its own.
static func sway_ahead(each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> void:
	_left(each, look, prize_room(each, houses, 0.0), HouseSight.slopes(each, houses, foot))


static func _fitted(each: HouseFloor, look: PlayerLook, room: AABB, sight: Vector3) -> Transform3D:
	var at := _spot_key(each, look, room, sight)
	if not _places.has(at):
		var prize := _prize(each.puzzle, each.stars, look, each.golden)
		_places.put(at, _place_before(prize, room, sight) if each.golden else _place(prize, room, sight), 1)
	return _places.take(at)


# HouseTurn.left() for the prize where _fitted() puts it.
static func _left(each: HouseFloor, look: PlayerLook, room: AABB, sight: Vector3) -> Vector2:
	var at := _spot_key(each, look, room, sight)
	if not _lefts.has(at):
		var prize := _prize(each.puzzle, each.stars, look, each.golden)
		# Before the frame nothing hides it.
		var hides := Vector3.ZERO if each.golden else sight
		_lefts.put(at, prize.turn.left(prize.corners(), _fitted(each, look, room, sight), room, hides), 1)
	return _lefts.take(at)


static func _spot_key(each: HouseFloor, look: PlayerLook, room: AABB, sight: Vector3) -> String:
	return "%s %s %s" % [_key(each.puzzle, each.stars, look, each.golden), room, sight]


## Puts the floor's prize into a house's mesh; `foot` is the floor's, as for HouseMesh.add_floor.
static func add_to(made: HouseMesh, each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> void:
	_put(made, each, look, prize_room(each, houses, foot), Vector2(houses, foot))


## One floor with its prize as a mesh of its own, its foot at 0; `foot` is where it will stand in its house, which
## says how the camera sees into it.
static func floor_with_prize(each: HouseFloor, look: PlayerLook, houses: int, paint: Material,
		foot := Sizes.BASE_HIGH) -> ArrayMesh:
	return made_floor(each, look, houses, foot).mesh(paint)


## The same, as the mesher it is made in.
static func made_floor(each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> HouseMesh:
	var made := HouseMesh.new()
	made.add_floor(each, look, houses, 0.0)
	_put(made, each, look, prize_room(each, houses, 0.0), Vector2(houses, foot))
	return made


# `room` is where the prize goes in the mesh being made; `stands` is (houses in the row, the foot its floor will have
# in its house), which says how the camera sees into it and names the prize for the paint.
static func _put(made: HouseMesh, each: HouseFloor, look: PlayerLook, into: AABB, stands: Vector2) -> void:
	var sight := HouseSight.slopes(each, int(stands.x), stands.y)
	var id := HouseMotion.prize_id(look.color, stands.y)
	var prize := _prize(each.puzzle, each.stars, look, each.golden)
	var place := _fitted(each, look, into, sight)
	var left := _left(each, look, into, sight)
	var cup := _cup_corners(each.puzzle, each.stars, look)
	var marks := _marks(place * prize.corners(), place.origin.y, left.x, id, cup)
	made.add_corners(prize.arrays, place, marks, prize.turn.spins(place, left.y))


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
static func _place(prize: HousePrize, room: AABB, sight: Vector3) -> Transform3D:
	var need := prize.turn.reach(prize.corners(), sight)
	var front := room.end.z - BEHIND_FRONT
	var gap := HouseSight.EDGE_Z - front
	var high := room.size.y - HouseTurn.CLEAR
	var size := minf((high - LIFT - sight.x * gap) / need.x,
		(high - (sight.x + sight.y) * gap) / (need.x + sight.y * need.z))
	size = minf(size, (room.size.x * 0.5 - HouseTurn.CLEAR - sight.z * gap) / need.y)
	size = minf(size, minf(room.size.x * FILL_WIDE / prize.wide, room.size.z * FILL_DEEP / need.z))
	var lift := maxf(LIFT, sight.y * (gap + need.z * size))
	var at := Vector3(room.get_center().x, room.position.y + lift, front)
	return Transform3D(Basis.from_scale(Vector3.ONE * size), at)


# _place() before the frame: the back just before the stars, lifted so that no camera sees it over one.
static func _place_before(prize: HousePrize, room: AABB, sight: Vector3) -> Transform3D:
	var need := prize.turn.reach(prize.corners(), Vector3.ZERO)
	var back := room.position.z + BEHIND_FRONT
	var high := room.size.y - HouseTurn.CLEAR - LIFT - sight.x * (back - HouseSight.STAR_Z)
	high -= sight.y * (back - HouseSight.EDGE_Z)
	var size := high / (need.x + (sight.x + sight.y) * need.z)
	size = minf(size, (room.size.x * FILL_WIDE * 0.5 - HouseTurn.CLEAR) / need.y)
	size = minf(size, room.size.x * FILL_WIDE / prize.wide)
	var front := back + need.z * size
	var lift := LIFT + maxf(0.0, sight.x * (front - HouseSight.STAR_Z))
	var at := Vector3(room.get_center().x, room.position.y + lift, front)
	return Transform3D(Basis.from_scale(Vector3.ONE * size), at)


# A statue shows only the player's color, and is the same for every number of stars, only larger.
static func _key(puzzle: String, stars: int, look: PlayerLook, tall := false) -> String:
	if puzzle == "":
		return "rally %d %s %s %s" % [stars, look.paint_key(), look.hat, tall and stars > HouseFloor.STARS_LEAST]
	return "statue %s %s" % [puzzle, look.ink().to_html()]


static func _statue(puzzle: String, look: PlayerLook) -> Array:
	var statue := HouseStatue.of(puzzle, look.ink())
	if statue != null:
		return statue.arrays
	return (load(GIFT) as GDScript).call("of", look)
