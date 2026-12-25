## The builder of the finished lighthouse of Shape Race: the windmill's sister by the sea, with its stones, deck, door
## and sun, three painted bands, a lit lamp behind wooden posts, a shingled slate cap and curling waves at both sides.
## tools/build_model.gd saves what build() gives as data/shape/models/lighthouse.res, which is what the game loads;
## this file is not in the app.
## One unit is one unit of the puzzle: the tower stands at x = 0, its front is +z, and y = 0 is the top of the base.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")
const Props := preload("res://tools/models/kit/props.gd")
const Towers := preload("res://tools/models/castle/towers.gd")
const Plan := preload("res://tools/models/windmill/windmill_plan.gd")
const Stones := preload("res://tools/models/windmill/windmill_tower.gd")
const Door := preload("res://tools/models/windmill/windmill_door.gd")
const Garden := preload("res://tools/models/windmill/windmill_garden.gd")

const SEA := Color("#2F8FD8")
const SEA_LIGHT := Color("#37B3D6")
const FOAM := Color("#F6FCFF")
const LAMP := Color("#FFD94A")
const LAMP_HEART := Color("#FFF6C4")

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {RED_BAND, BLUE_BAND, CREAM_BAND, GALLERY, LAMP_ROOM, ROOF, BASE, DOOR, SEA_LEFT, SEA_RIGHT, SUN, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"tower": Vector3(0, 21.7, 0), "tower top": Vector3(0, 37.5, 0),
	"stripe": Vector3(0, 30, 0), "gallery": Vector3(0, 44, 0), "lamp": Vector3(0, 49, 0), "roof": Vector3(0, 59, 0),
	"base": Vector3(0, 9, 0), "door": Vector3(0, 8, 11), "sea left": Vector3(-17, 4, 3),
	"sea right": Vector3(17, 4, 3), "sun": Vector3(28, 52, 0), "extra": Vector3(0, -1.5, 0)}
## Each piece's (back, thickness) on the reveal's stand, in the parts' order.
const BACK_THICK: Array[Vector2] = [Vector2(-4.5, 10), Vector2(-4.5, 10), Vector2(-4.5, 10), Vector2(-4.5, 11),
	Vector2(-4.5, 9), Vector2(-4.5, 10), Vector2(-5, 12), Vector2(6, 8), Vector2(-2, 11), Vector2(-2, 11),
	Vector2(-4, 8), Vector2.ZERO]

## Nothing turns here and only a trophy's colors differ. The kit tucks trophy-only shapes at hub - axle * 8.
const HUB := Vector3(0.0, 30.0, 8.0)
## The stand holds the model under its tower (x = -2 on the stage), as the windmill's.
const PIVOT := Vector3(-2.0, 2.6, 0.0)
const GROUND := -28.0
const BASE_HEIGHT := 4.6
## Drawn at the puzzle's measures and then made this much smaller, so that the cap's ball stays near 63.
const SIZE := 0.92
## Half the width of the box around the toy (the sun reaches farthest), and its height.
const REACH := 38.0
const HEIGHT := 76.0
## The light in the windows and the lamp, by day and at dusk.
const WINDOW_DAY := 0.35
const WINDOW_DUSK := 1.0
## The fainter one, so that the white foam and the evening sun do not turn gray at dusk; and how much of it they take
## (0.9 and under is not a window).
const FAINT_DAY := 0.1
const FAINT_DUSK := 0.6
const FAINT_GLOW := 0.5
## The gallery's rail stays low, so that the lamp shows over it.
const RAIL_HIGH := 3.0
## The stones' unevenness comes from this seed, so that every lighthouse is the same.
const DICE_SEED := 11
## The half width of the painted shaft at its foot and top: (height, half width).
const WALL: Array[Vector2] = [Vector2(16.9, 9.0), Vector2(42.0, 6.7)]
## Turns an eight-sided lathe so that a flat side looks to the front, as the shaft's.
const FRONT := PI / 8.0


static func build() -> ModelData:
	var out := ModelData.new()
	out.arrays = _sized(_mesh_arrays())
	var corners: PackedInt32Array = out.arrays[Mesh.ARRAY_INDEX]
	out.triangles = int(corners.size() / 3.0)
	for id in PARTS:
		out.parts.append(id)
		out.middles.append(PARTS[id] * SIZE)
	out.back_thick = PackedVector2Array(BACK_THICK)
	out.pivot = PIVOT
	out.ground = GROUND
	out.base_height = BASE_HEIGHT * SIZE
	out.bounds = AABB(Vector3(-REACH, -BASE_HEIGHT, -REACH) * SIZE, Vector3(REACH * 2.0, HEIGHT, REACH * 2.0) * SIZE)
	out.hub = HUB * SIZE
	out.window_day = WINDOW_DAY
	out.window_dusk = WINDOW_DUSK
	out.cloth_day = FAINT_DAY
	out.cloth_dusk = FAINT_DUSK
	return out


## The corners scaled about the stand's top; the normals stay right under an even scale.
static func _sized(arrays: Array) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		points[i] *= SIZE
	arrays[Mesh.ARRAY_VERTEX] = points
	return arrays


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = DICE_SEED
	# The windmill's builders set their own parts, so theirs are moved to this model's afterwards.
	var from := m.corner_count()
	Stones.stones(m, dice)
	Stones.balcony(m)
	_move(m, from, BASE)
	from = m.corner_count()
	Door.door(m)
	_purple_planks(m, from)
	_move(m, from, DOOR)
	_band(m, RED_BAND, Vector2(17.0, 27.0), Palette.RED)
	_band(m, CREAM_BAND, Vector2(27.0, 33.0), Palette.CREAM.darkened(0.06))
	_band(m, BLUE_BAND, Vector2(33.0, 41.4), Palette.BLUE)
	_windows(m)
	m.part = GALLERY
	_gallery(m)
	m.part = LAMP_ROOM
	_lamp(m)
	m.part = ROOF
	_roof(m)
	_sea(m, SEA_LEFT, -1.0, SEA)
	_sea(m, SEA_RIGHT, 1.0, SEA_LIGHT)
	m.part = SUN
	m.glow = FAINT_GLOW
	Props.sun(m, PARTS["sun"], [Palette.PINK.lerp(Palette.YELLOW, 0.35), Palette.PINK.lightened(0.12),
		Palette.PINK.lightened(0.25)], [Vector2(0.0, -2.6), Vector2(3.9, -2.4), Vector2(5.6, -0.9), Vector2(5.6, 0.9),
		Vector2(3.9, 2.4), Vector2(0.0, 2.6)], [8.6, 7.7, 5.5, 5.2, 0.85])
	m.glow = 0.0
	from = m.corner_count()
	Garden.base(m)
	_move(m, from, EXTRA)
	return m.arrays(_shade)


static func _move(m: Mesher, from: int, part: int) -> void:
	m.part_by_face(from, func(_middle: Vector3) -> int: return part)


## The kit has no repaint: the windmill's blue planks made purple, each as light or dark as it was.
static func _purple_planks(m: Mesher, from: int) -> void:
	for i in range(from, m.corner_count()):
		var was := m._colors[i]
		if absf(was.h - Palette.BLUE.h) < 0.08 and was.s > 0.3:
			var share := was.v / Palette.BLUE.v
			var out := Palette.PURPLE.darkened(maxf(1.0 - share, 0.0)).lightened(maxf(share - 1.0, 0.0))
			m._colors[i] = Color(out, was.a)


## The baked soft shade: darker at the foot, under the deck and the gallery, and on the grass around the tower.
static func _shade(at: Vector3, normal: Vector3, of: int) -> float:
	match of:
		BASE:
			return lerpf(0.74, 1.0, smoothstep(0.4, 5.0, at.y)) * lerpf(1.0, 0.74, smoothstep(11.0, 15.4, at.y)
				- smoothstep(15.4, 17.0, at.y))
		RED_BAND:
			return lerpf(0.82, 1.0, smoothstep(17.0, 22.0, at.y))
		BLUE_BAND:
			return lerpf(1.0, 0.74, smoothstep(37.0, 41.0, at.y))
		DOOR:
			return lerpf(0.84, 1.0, smoothstep(0.4, 5.0, at.y))
		SEA_LEFT, SEA_RIGHT:
			return lerpf(0.8, 1.0, smoothstep(0.3, 4.0, at.y))
		EXTRA:
			if normal.y > 0.7 and at.y > 0.3 and at.y < 0.6:
				return lerpf(0.66, 1.0, smoothstep(9.0, 20.0, Vector2(at.x, at.z).length()))
	return 1.0


static func _skin(u: float, y: float, lift: float) -> Vector3:
	return Plan.on_sides(u, y, remap(y, WALL[0].x, WALL[1].x, WALL[0].y, WALL[1].y) + lift)


## One painted band of upright planks, y.x to y.y, with a timber sill on its upper edge unless it is the top one.
static func _band(m: Mesher, part: int, y: Vector2, color: Color) -> void:
	m.part = part
	Plan.band(m, _skin, y, color.darkened(0.35))
	var top := y.y if part == BLUE_BAND else y.y - 0.6
	for s in Plan.SIDES:
		for half in 2:
			var u := s + half * 0.5
			var tone := color if (s + half + part) % 2 == 0 else color.lightened(0.1)
			m.block(_skin, Vector4(u + 0.012, u + 0.488, y.x + 0.2, top), Vector2(0.45, 0.45), 0.25, tone)
	if part != BLUE_BAND:
		for s in Plan.SIDES:
			m.block(_skin, Vector4(s + 0.5, s + 1.5, y.y - 0.75, y.y + 0.75), Vector2(0.95, 0.95), 0.25,
				Palette.TIMBER.lightened(0.06))


## Three arched lit windows: two low on the front's neighbors and one high at the front.
static func _windows(m: Mesher) -> void:
	for spot: Vector4 in [Vector4(1, 19.6, 8.6, RED_BAND), Vector4(7, 19.6, 8.6, RED_BAND),
			Vector4(0, 33.8, 7.3, BLUE_BAND)]:
		var turn := Basis(Vector3.UP, spot.x * TAU / Plan.SIDES)
		m.part = int(spot.w)
		m.place = Transform3D(turn, turn * Vector3(0, 0, spot.z))
		_window(m, spot.y)
	m.place = Transform3D.IDENTITY


## An arched window with a cream frame, a cross and a sill, its lower edge at y, on a wall at z = 0 of the place.
static func _window(m: Mesher, y: float) -> void:
	m.prism(Towers.arch(2.7, y, y + 7.0), Vector3(-0.4, 1.0, 0.35), Palette.CREAM)
	m.glow = 1.0
	m.prism(Towers.arch(1.9, y + 0.8, y + 6.2), Vector3(0.7, 1.35, 0.2), Palette.WARM)
	m.glow = 0.0
	Shapes.relief(m, Vector4(-0.3, 0.3, y + 0.8, y + 6.2), Vector2(1.1, 1.7), Palette.TIMBER)
	Shapes.relief(m, Vector4(-1.9, 1.9, y + 3.1, y + 3.7), Vector2(1.1, 1.7), Palette.TIMBER)
	Shapes.box(m, Vector4(-3.3, 3.3, y - 1.0, y + 0.4), Vector2(-0.6, 2.0), Palette.HONEY)


## The orange deck around the lamp, with a chunky cream rail on posts.
static func _gallery(m: Mesher) -> void:
	var orange := Palette.ORANGE
	m.lathe([Vector2(7.2, 40.2), Vector2(10.6, 41.8), Vector2(10.6, 43.4), Vector2(10.1, 43.8), Vector2(0.0, 43.8)],
		[orange.darkened(0.2), orange, orange.lightened(0.18), Palette.HONEY], 8, true, FRONT)
	m.accent = 1.0
	var rail := PackedVector3Array()
	for i in Plan.SIDES + 1:
		var foot := Plan.on_sides(float(i % Plan.SIDES), 43.6, 9.1)
		rail.append(foot + Vector3(0, RAIL_HIGH, 0))
		if i < Plan.SIDES:
			m.rod([foot, foot + Vector3(0, RAIL_HIGH, 0)], 0.75, Palette.CREAM, 5)
	m.rod(rail, 0.85, Palette.CREAM, 6)
	m.accent = 0.0


## The glowing lamp room, brightest at its middle, with a round lens on each open side, behind wooden posts.
static func _lamp(m: Mesher) -> void:
	m.glow = 1.0
	m.lathe([Vector2(5.8, 43.7), Vector2(5.8, 47.0), Vector2(5.8, 51.0), Vector2(5.8, 53.0)],
		[LAMP.darkened(0.06), LAMP.lerp(LAMP_HEART, 0.45), LAMP], 8, true, FRONT)
	for quarter in 4:
		m.place = Transform3D(Basis(Vector3.UP, quarter * PI / 2.0), Vector3.ZERO)
		m.prism(Mesher.ring_points(Vector2(0, 49.3), 2.0, 8), Vector3(5.2, 6.0, 0.35), LAMP_HEART)
	m.place = Transform3D.IDENTITY
	m.glow = 0.0
	for s in Plan.SIDES:
		var foot := Plan.on_sides(float(s), 43.7, 5.5)
		m.rod([foot, foot + Vector3(0, 9.4, 0)], 0.62, Palette.TIMBER, 5)
	m.lathe([Vector2(5.8, 52.4), Vector2(7.0, 52.4), Vector2(7.0, 54.0), Vector2(0.0, 54.0)],
		[Palette.TIMBER.darkened(0.2), Palette.TIMBER, Palette.TIMBER.lightened(0.18)], 8, true, FRONT)


## A cone of four shingle tiers, light and dark by turns, each on a lip closed from below, and a golden ball.
static func _roof(m: Mesher) -> void:
	var slate := Palette.SLATE.lightened(0.08)
	m.lathe([Vector2(0.0, 53.7), Vector2(8.4, 53.7)], [Palette.TIMBER.darkened(0.3)], 8, true, FRONT)
	var tiers := 4
	var rise := (63.6 - 54.0) / tiers
	for i in tiers:
		var wide := 9.4 * (1.0 - float(i) / tiers) + 0.6
		var next := 9.4 * (1.0 - float(i + 1) / tiers) + 0.6
		var y := 54.0 + rise * i
		var tone := slate.lightened(0.03 * i + (0.14 if i % 2 == 0 else 0.0))
		m.lathe([Vector2(maxf(wide - 1.6, 0.0), y), Vector2(wide + 0.8, y - 0.8), Vector2(next, y + rise)],
			[slate.darkened(0.35), tone], 8, true, FRONT)
	m.accent = 1.0
	m.lathe([Vector2(1.0, 63.0), Vector2(1.0, 64.2), Vector2(2.3, 65.3), Vector2(2.3, 66.8), Vector2(0.0, 68.5)],
		[Palette.YELLOW], 8, true)
	m.accent = 0.0


## Water where the windmill has its meadows, with three rolling waves that curl toward the rock; side is -1 for left.
static func _sea(m: Mesher, part: int, side: float, color: Color) -> void:
	m.part = part
	m.place = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
	var bed := PackedVector2Array()
	for p: Vector2 in [Vector2(8.4, -13.2), Vector2(14.0, -14.0), Vector2(18.4, -10.4), Vector2(20.9, -4.6),
			Vector2(20.7, 2.6), Vector2(17.4, 6.4), Vector2(9.6, 6.4)]:
		bed.append(Vector2(p.x * side, p.y))
	m.prism(bed, Vector3(0.3, 3.0, 0.5), color.darkened(0.08))
	m.place = Transform3D.IDENTITY
	_wave(m, Vector3(21.4 * side, 4.0, -3.4), Vector2(-side * 9.0, 7.2), color.lightened(0.08))
	_wave(m, Vector3(21.6 * side, 2.6, 3.2), Vector2(-side * 9.0, 7.0), color)
	_wave(m, Vector3(18.8 * side, 2.6, 9.6), Vector2(-side * 8.0, 5.6), color.lightened(0.14))


## One curling wave from its outer foot; size.x is its width and way, size.y its height. White foam rides on it.
static func _wave(m: Mesher, foot: Vector3, size: Vector2, color: Color) -> void:
	var body: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.74, 0.22), Vector2(0.68, 0.56),
		Vector2(0.82, 0.7), Vector2(0.95, 0.64), Vector2(0.8, 0.95), Vector2(0.55, 0.98), Vector2(0.3, 0.73),
		Vector2(0.1, 0.24)]
	var foam: Array[Vector2] = [Vector2(0.34, 0.78), Vector2(0.48, 1.05), Vector2(0.78, 1.11), Vector2(0.99, 0.9),
		Vector2(1.02, 0.62), Vector2(0.92, 0.52), Vector2(0.85, 0.74), Vector2(0.66, 0.87), Vector2(0.48, 0.76)]
	m.prism(_shaped(foot, body, size), Vector3(foot.z - 1.8, foot.z + 1.8, 0.45), color, false, true)
	m.glow = FAINT_GLOW
	m.prism(_shaped(foot, foam, size), Vector3(foot.z - 2.2, foot.z + 2.2, 0.45), FOAM, false, true)
	m.glow = 0.0


static func _shaped(foot: Vector3, line: Array[Vector2], size: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in line:
		out.append(Vector2(foot.x, foot.y) + p * size)
	return out
