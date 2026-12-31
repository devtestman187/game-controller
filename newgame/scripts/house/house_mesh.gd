## The trophy house's mesh, painted at its corners: foundation, open floors with their stars, and the pale golden
## floors of the last game (roof and flag: house_roof.gd). It is a Mesher, so that a builder can put floors into one
## draw one at a time; whole() makes a finished house. The origin is the middle of the foundation's foot, the open
## side is +z, and all of it lies within Sizes.DEEP.
extends "res://scripts/models.gd".Mesher

const Models := preload("res://scripts/models.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HouseRoof := preload("res://scripts/house/house_roof.gd")
const HouseMotion := preload("res://scripts/house/house_motion.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const TownPlants := preload("res://scripts/town/town_plants.gd")

const GOLD := Color("#f2ad00")
## The top of a golden front face, which runs from GOLD at its foot: a shine no player's flat color has.
const GOLD_SHINE := Color("#fff08a")
const GOLD_WALL := Color("#ffd24a")
const GOLD_RAY := Color("#ffe98a")
const CREAM := Color("#fff6e4")
const INK := Color("#2a2140")
## Brighter than the frame's gold: the town's light dims what faces the front.
const STAR := Color("#ffe52e")
const STAR_ON_GOLD := Color("#fff95c")
const BEAD := Color("#ffe27a")
## The middle of a back wall, a warm light.
const WARM := Color("#fffdf0")
## How far a wall is its player's color lifted toward warm white: light enough for a prize to stand out.
const WALL_LIFT := 0.76

## Depths (z): the front of ledge and pillars, the back wall behind them, and the stars in front.
const FRONT := 1.42
const WALL := -1.42
const STAR_EDGE_Z := 1.46
const STAR_Z := 1.49
## Pillars' thickness; a golden frame's are stouter, and it has a beam over its room.
const PILLAR := 0.2
const PILLAR_GOLD := 0.3
const HEADER := 0.12
const TRIM := 0.08
## The darker stripe at the foundation's foot.
const BASE_STRIPE := 0.12
## A star's outer radius with and without its dark edge, the middles' distance, and their height over the floor's
## foot. Larger than the ledge is high, so that a child can count them from the sofa.
const STAR_EDGE := 0.49
const STAR_FILL := 0.37
const STAR_APART := 0.93
const STAR_UP := 0.37
## A golden floor's stars at their largest against a plain floor's (larger ones take height from the prize), and what
## their row leaves of the roof's width.
const STAR_GOLD_MOST := 1.4
const STAR_ROOM_LEFT := 0.1
## The inner corners of a star against its outer ones.
const STAR_WAIST := 0.5
## The pale floors: how much of their frame, wall and sparkles one sees. Over a blue sky a yellow mixes to olive
## green, and through a thin frame the iPhone's renderer shows sand, so the frame is firm and the wall is white glass.
const PALE_FRAME := 0.85
const PALE_WALL := 0.4
## A player's ink is dark enough to stay itself over the sky with less, and reads as not yet built.
const PALE_INK_FRAME := 0.6
const PALE_SPARK := 0.65
const PALE_GOLD := Color("#ffd000")
const PALE_TRIM := Color("#ffdc4d")

## Each corner's mark for house_paint.gdshader (house_motion.gd), as far as one was set; the rest rest.
var _marks := PackedVector2Array()
## Each corner's spin, 4 bytes (house_motion.gd), as far as one was set; what does not turn has zeros.
var _spins := PackedByteArray()

## Toward the town's sun. Walls and golden fronts take their light from this side, whatever way they face, so that
## they are seen as bright as their paint: a face to the front alone would look gray. Light as data, no lamps.
static var _lit := -TownPlants.SUN_WAY.normalized()


## A finished house in one surface.
static func whole(floors: Array[HouseFloor], look: PlayerLook, houses: int, paint: Material) -> ArrayMesh:
	var made := HouseMesh.new()
	made.add_base(look, houses)
	var foot := Sizes.BASE_HIGH
	for each in floors:
		foot = made.add_floor(each, look, houses, foot)
	made.add_roof(look, houses, foot)
	return made.mesh(paint)


## One floor alone, its foot at 0.
static func one_floor(each: HouseFloor, look: PlayerLook, houses: int, paint: Material) -> ArrayMesh:
	var made := HouseMesh.new()
	made.add_floor(each, look, houses, 0.0)
	return made.mesh(paint)


static func floor_top(each: HouseFloor, foot: float) -> float:
	return foot + Sizes.PART * each.parts()


## How much larger than a plain floor's a floor's stars are drawn: a golden floor's as large as its roof's width
## lets them be, up to STAR_GOLD_MOST.
static func star_size(each: HouseFloor, houses: int) -> float:
	if not each.golden:
		return 1.0
	var row := (each.stars - 1) * STAR_APART + 2.0 * STAR_EDGE
	return minf(STAR_GOLD_MOST, (Sizes.width(houses) + Sizes.ROOF_MORE - STAR_ROOM_LEFT) / row)


## How far over the floor's foot the points of its stars reach.
static func star_top(each: HouseFloor, houses: int) -> float:
	return STAR_UP + STAR_EDGE * (2.0 * star_size(each, houses) - 1.0)


## The height of the ledge under a floor's room, which carries its stars: larger stars have a higher one, so that
## they stand as far over it as a plain floor's do.
static func ledge(each: HouseFloor, houses: int) -> float:
	return Sizes.LEDGE + 2.0 * STAR_EDGE * (star_size(each, houses) - 1.0)


## The room for a prize in a floor standing at `foot`: nothing of the frame is in it.
static func inside(each: HouseFloor, houses: int, foot: float) -> AABB:
	var half := Sizes.width(houses) * 0.5 - (PILLAR_GOLD if each.golden else PILLAR)
	var low := foot + ledge(each, houses)
	var high := floor_top(each, foot) - (HEADER if each.golden else 0.0)
	return AABB(Vector3(-half, low, WALL + 0.02), Vector3(half * 2.0, high - low, FRONT - WALL - 0.04))


## Where the toy stands: on the roof.
static func toy_spot(floors: Array[HouseFloor]) -> Vector3:
	return Vector3(0, Sizes.height(floors), 0.4)


## The middle of the foundation's front, where the name and the star count go.
static func writing_middle(_houses: int) -> Vector3:
	return Vector3(0, (BASE_STRIPE + Sizes.BASE_HIGH - TRIM) * 0.5, Sizes.DEEP * 0.5)


static func writing_size(houses: int) -> Vector2:
	return Vector2(Sizes.width(houses) + Sizes.BASE_MORE, Sizes.BASE_HIGH - TRIM - BASE_STRIPE)


func add_base(look: PlayerLook, houses: int) -> void:
	var color := look.ink().darkened(0.12)
	var half := (Sizes.width(houses) + Sizes.BASE_MORE) * 0.5
	var z := Sizes.DEEP * 0.5
	var high := Sizes.BASE_HIGH
	_front(Rect2(-half, 0, half * 2.0, BASE_STRIPE), z, color.darkened(0.25))
	_front(Rect2(-half, BASE_STRIPE, half * 2.0, high - TRIM - BASE_STRIPE), z, color)
	_front(Rect2(-half, high - TRIM, half * 2.0, TRIM), z, CREAM)
	quad([Vector3(-half, high, z), Vector3(half, high, z), Vector3(half, high, -z), Vector3(-half, high, -z)],
		color.lightened(0.25), Vector3.UP)
	for side: float in [-1.0, 1.0]:
		var x := side * half
		quad([Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(x, high, -z), Vector3(x, high, z)], color.darkened(0.2),
			Vector3(side, 0, 0))


## One floor standing at `foot`; returns its top.
func add_floor(each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> float:
	var color := GOLD if each.golden else look.ink()
	var room := inside(each, houses, foot)
	var top := floor_top(each, foot)
	var half := Sizes.width(houses) * 0.5
	if each.golden:
		_wall(Rect2(-half, room.position.y, half * 2.0, top - room.position.y), GOLD_WALL, WARM)
		_shine(Rect2(room.position.x, room.position.y, room.size.x, room.size.y))
	else:
		_wall(Rect2(-half, room.position.y, half * 2.0, top - room.position.y), color.lerp(WARM, WALL_LIFT), WARM)
	_frame(Rect2(-half, foot, half * 2.0, top - foot), color, each.golden, ledge(each, houses))
	if not each.golden:
		for side: float in [-1.0, 1.0]:
			_diamond(Vector3(side * (half - PILLAR * 0.5), top - 0.14, FRONT + 0.01),
				Vector2(PILLAR, PILLAR * 1.2) * 0.48, BEAD)
	_stars(each, foot, star_size(each, houses))
	return top


## Corners made elsewhere (house_prizes.gd), arrays in ArrayMesh's layout with three corners a triangle, moved and
## scaled by `place`. It must not turn them: their normals are taken as they are. `marks` and `spins` say how they
## move; without them the arrays' own are kept.
func add_corners(arrays: Array, place: Transform3D, marks := PackedVector2Array(),
		spins := PackedByteArray()) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var kept: Variant = arrays[Mesh.ARRAY_TEX_UV2]
	if marks.is_empty() and kept != null:
		marks = kept
	var turning: Variant = arrays[Mesh.ARRAY_CUSTOM0]
	if spins.is_empty() and turning != null:
		spins = turning
	if not marks.is_empty():
		_marks.resize(_points.size())
		_marks.append_array(marks)
	if not spins.is_empty():
		_pad_spins(_points.size())
		_spins.append_array(spins)
	_points.append_array(place * points)
	_normals.append_array(normals)
	_colors.append_array(colors)


## The mesher's surface with the marks and the spins.
func mesh(material: Material) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface(), [], {},
		Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	out.surface_set_material(0, material)
	return out


## What mesh() is made of, in ArrayMesh's layout, for add_corners(): so no mesh is read back from the graphics card.
func surface() -> Array:
	_marks.resize(_points.size())
	_pad_spins(_points.size())
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = _points
	out[Mesh.ARRAY_NORMAL] = _normals
	out[Mesh.ARRAY_COLOR] = _colors
	out[Mesh.ARRAY_TEX_UV2] = _marks
	out[Mesh.ARRAY_CUSTOM0] = _spins
	return out


# Zeros for the corners up to `corners` that were given no spin.
func _pad_spins(corners: int) -> void:
	var missing := PackedByteArray()
	missing.resize(corners * 4 - _spins.size())
	missing.fill(0)
	_spins.append_array(missing)


func add_roof(look: PlayerLook, houses: int, foot: float, flag := true, gold_flag := false) -> void:
	HouseRoof.add(self, Sizes.width(houses), look.ink(), foot)
	if flag:
		add_flag(look, houses, foot, gold_flag)


## The flag alone, where it stands on a roof whose foot is `foot`.
func add_flag(look: PlayerLook, houses: int, foot: float, gold_flag := false) -> void:
	var wide := Sizes.width(houses)
	HouseRoof.add_flag(self, wide, look.ink(), foot, gold_flag)
	# The flag's cloth comes last, and each of its corners waves by how far it is from the pole.
	var code := HouseMotion.code(HouseMotion.Kind.FLAG, HouseMotion.prize_id(look.color, Sizes.BASE_HIGH))
	_marks.resize(_points.size())
	for i in range(_points.size() - HouseRoof.CLOTH_CORNERS, _points.size()):
		_marks[i] = Vector2(maxf(0.0, -wide * HouseRoof.POLE_SHARE - _points[i].x), code)


## A floor to come, standing at `foot`: see-through, without stars, its frame in the player's ink or, if golden, gold.
func add_pale_floor(houses: int, foot: float, ink: Color, golden: bool) -> void:
	var half := Sizes.width(houses) * 0.5
	# As the floor that will come there: the golden one is the last game's tall one.
	var each := HouseFloor.of("", HouseFloor.STARS_LEAST, golden)
	var high := floor_top(each, 0.0)
	var under := ledge(each, houses)
	var light := CREAM if golden else ink.lerp(WARM, WALL_LIFT)
	_wall(Rect2(-half, foot + under, half * 2.0, high - under), Color(light, PALE_WALL), Color(WARM, PALE_WALL))
	var frame := Color(PALE_GOLD, PALE_FRAME) if golden else Color(ink, PALE_INK_FRAME)
	_frame(Rect2(-half, foot, half * 2.0, high), frame, golden, under)
	if golden:
		for side: float in [-0.5, 0.5]:
			var spot := Vector3(side * half, foot + (under + high) * 0.5 + side * 0.3, WALL + 0.02)
			_sparkle(spot, Color(Color.WHITE, PALE_SPARK))


## Gives every corner this mark, over what it had (house_pale.gdshader reads its own marks).
func mark(value: Vector2) -> void:
	_marks.resize(_points.size())
	_marks.fill(value)


# Ledge, `under` high, and pillars of the floor that fills `area` of the front; a golden one has a beam on top.
func _frame(area: Rect2, color: Color, golden: bool, under: float) -> void:
	var half := area.size.x * 0.5
	var low := area.position.y + under
	var high := area.end.y - low
	var thick := PILLAR_GOLD if golden else PILLAR
	# A solid golden floor's fronts shine.
	var shine := golden and color.a == 1.0
	for side: float in [-1.0, 1.0]:
		var x := side * (half - thick * 0.5)
		_block(AABB(Vector3(x - thick * 0.5, low, WALL), Vector3(thick, high, thick)), color.darkened(0.15), false)
	_block(AABB(Vector3(-half, area.position.y, WALL - 0.03), Vector3(area.size.x, under, FRONT - WALL + 0.03)),
		color, true, shine)
	var trim := Color.WHITE if golden else CREAM
	if color.a < 1.0:
		trim = PALE_TRIM if golden else CREAM
	_front(Rect2(-half, low - TRIM, area.size.x, TRIM), FRONT + 0.005, Color(trim, color.a))
	for side: float in [-1.0, 1.0]:
		var x := side * (half - thick * 0.5)
		_block(AABB(Vector3(x - thick * 0.5, low, FRONT - thick), Vector3(thick, high, thick)), color, false, shine)
	if golden:
		_block(AABB(Vector3(-half + thick, area.end.y - HEADER, FRONT - thick),
			Vector3(area.size.x - thick * 2.0, HEADER, thick)), color, true, shine)


# The faces one can see of a box: front, sides and, with `caps`, top and underside; lighter above, darker beside.
func _block(box: AABB, color: Color, caps: bool, shine := false) -> void:
	var a := box.position
	var b := box.end
	if shine:
		_shining_front(Rect2(a.x, a.y, box.size.x, box.size.y), b.z, color)
	else:
		_front(Rect2(a.x, a.y, box.size.x, box.size.y), b.z, color)
	for x: float in [a.x, b.x]:
		quad([Vector3(x, a.y, b.z), Vector3(x, a.y, a.z), Vector3(x, b.y, a.z), Vector3(x, b.y, b.z)],
			color.darkened(0.2), Vector3(-1.0 if x == a.x else 1.0, 0, 0))
	if caps:
		quad([Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z)],
			color.lightened(0.3), Vector3.UP)
		quad([Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z)],
			color.darkened(0.3), Vector3.DOWN)


func _front(area: Rect2, z: float, color: Color) -> void:
	var a := area.position
	var b := area.end
	quad([Vector3(a.x, a.y, z), Vector3(b.x, a.y, z), Vector3(b.x, b.y, z), Vector3(a.x, b.y, z)], color, Vector3.BACK)


# A front face in gold that runs light toward the top, lit by the sun.
func _shining_front(area: Rect2, z: float, color: Color) -> void:
	var a := area.position
	var b := area.end
	var low_left := Vector3(a.x, a.y, z)
	var high_right := Vector3(b.x, b.y, z)
	# Clockwise seen from the front, which is Godot's front face.
	_add(low_left, _lit, color)
	_add(Vector3(a.x, b.y, z), _lit, GOLD_SHINE)
	_add(high_right, _lit, GOLD_SHINE)
	_add(low_left, _lit, color)
	_add(high_right, _lit, GOLD_SHINE)
	_add(Vector3(b.x, a.y, z), _lit, color)


# The back wall as eight triangles around a light middle, the color running from corner to corner.
func _wall(area: Rect2, edge: Color, middle: Color) -> void:
	var at := area.get_center() + Vector2(0, -area.size.y * 0.08)
	var x: Array[float] = [area.position.x, at.x, area.end.x]
	var y: Array[float] = [area.position.y, at.y, area.end.y]
	var ring: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2),
		Vector2i(1, 2), Vector2i(0, 2), Vector2i(0, 1)]
	# Under the floor above the light is dimmer.
	var shades: Array[Color] = [edge, edge.lerp(middle, 0.45), edge, edge.lerp(middle, 0.45), edge.darkened(0.08),
		edge.lerp(middle, 0.2), edge.darkened(0.08), edge.lerp(middle, 0.45)]
	for i in 8:
		var next := (i + 1) % 8
		# Clockwise seen from the front, which is Godot's front face.
		_add(Vector3(at.x, at.y, WALL), _lit, middle)
		_add(Vector3(x[ring[next].x], y[ring[next].y], WALL), _lit, shades[next])
		_add(Vector3(x[ring[i].x], y[ring[i].y], WALL), _lit, shades[i])


# Sun rays and four sparkles on a golden floor's wall, so that it is gold even in a yellow house.
func _shine(area: Rect2) -> void:
	var at := area.get_center()
	var reach := area.size * 0.5
	for i in 8:
		var a := TAU * i / 8.0
		var ends: Array[Vector3] = []
		for angle: float in [a - 0.16, a + 0.16]:
			var way := Vector2.from_angle(angle)
			var far := minf(reach.x / maxf(absf(way.x), 0.001), reach.y / maxf(absf(way.y), 0.001))
			ends.append(Vector3(at.x + way.x * far, at.y + way.y * far, WALL + 0.005))
		tri([Vector3(at.x, at.y, WALL + 0.005), ends[0], ends[1]], GOLD_RAY, [_lit, _lit, _lit])
	for corner: Vector2 in [Vector2(-0.8, 0.6), Vector2(0.8, 0.6), Vector2(-0.68, -0.4), Vector2(0.68, -0.4)]:
		var spot := Vector3(at.x + corner.x * reach.x, at.y + corner.y * reach.y, WALL + 0.012)
		_sparkle(spot, Color.WHITE)


func _sparkle(at: Vector3, color: Color) -> void:
	_diamond(at, Vector2(0.05, 0.22), color)
	_diamond(at + Vector3(0, 0, 0.001), Vector2(0.18, 0.05), color)


func _diamond(at: Vector3, radius: Vector2, color: Color) -> void:
	quad([at + Vector3(0, radius.y, 0), at + Vector3(radius.x, 0, 0), at - Vector3(0, radius.y, 0),
		at - Vector3(radius.x, 0, 0)], color, Vector3.BACK)


func _stars(each: HouseFloor, foot: float, size: float) -> void:
	# A larger star's middle is higher by what its radius is larger, so that its foot stays where it was.
	var up := STAR_UP + STAR_EDGE * (size - 1.0)
	for n in each.stars:
		var at := Vector3((n - (each.stars - 1) * 0.5) * STAR_APART * size, foot + up, STAR_EDGE_Z)
		_star(at, STAR_EDGE * size, INK)
		_star(Vector3(at.x, at.y, STAR_Z), STAR_FILL * size, STAR_ON_GOLD if each.golden else STAR)


# Five points and the pentagon between them: eight triangles.
func _star(at: Vector3, radius: float, color: Color) -> void:
	var inner: Array[Vector3] = []
	for i in 5:
		var a := TAU * (i + 0.5) / 5.0
		inner.append(at + Vector3(sin(a), cos(a), 0) * radius * STAR_WAIST)
	for i in 5:
		var a := TAU * i / 5.0
		flat(at + Vector3(sin(a), cos(a), 0) * radius, inner[i], inner[(i + 4) % 5], color, Vector3.BACK)
	for i in range(1, 4):
		flat(inner[0], inner[i], inner[i + 1], color, Vector3.BACK)
