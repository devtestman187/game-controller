## The builder of the finished boat of Shape Race, a carved toy sailing boat: a planked hull, two full sails, a boom,
## a flag and a sea in the two waves' colors. tools/build_model.gd saves what build() gives as
## data/shape/models/boat.res, which is what the game loads; this file is not in the app.
## One unit is one unit of the puzzle: the mast stands at x = 0, the bow points to +x, the front is +z, and y = 0 is
## the top of the round base. Every part sits where its piece lies, so that it swells out of it.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")

const MAST := Color("#5D4037")
## Paler than the pieces' silver and sand: a bellied sail catches less of the sun than a flat piece.
const MAIN_CLOTH := Color("#E3E3E4")
const JIB_CLOTH := Color("#EBD6AA")
const FOAM := Color("#F2FAFA")

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {HULL, MAST_PART, MAIN_SAIL, JIB, FLAG, BOOM, WAVE_LEFT, WAVE_RIGHT, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"hull": Vector3(0, 10.5, 0), "mast": Vector3(0, 24.5, 0),
	"main sail": Vector3(4, 26.5, 0), "jib": Vector3(-4, 24.5, 0), "flag": Vector3(1.5, 35.5, 0),
	"boom": Vector3(8, 16, 0), "wave 1": Vector3(-20, 1.5, 0), "wave 2": Vector3(20, 1.5, 0),
	"extra": Vector3(0, -1.5, 0)}
## The waves reach the farthest to the sides: a deeper back would dip them into the board as the stand starts to turn.
const BACK_THICK: Array[Vector2] = [Vector2(-7, 15), Vector2(-1.5, 3), Vector2(-0.5, 4), Vector2(-0.5, 4),
	Vector2(-0.8, 1.6), Vector2(-1.3, 2.6), Vector2(-2.5, 14), Vector2(-2.5, 14), Vector2.ZERO]

## Where the reveal's stand holds the boat, and the stand's top edge there: each piece then lies on its part.
const PIVOT := Vector3(0.0, 2.6, 0.0)
const GROUND := -18.5
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy, and its height.
const REACH := 25.0
const HEIGHT := 51.5
## The light in the portholes and the cabin window, by day and at dusk.
const WINDOW_DAY := 0.35
const WINDOW_DUSK := 1.0

## Along the hull from stern to bow: x at the deck, and half the deck's width there.
const RIBS: Array[Vector2] = [Vector2(-22, 4.8), Vector2(-15.5, 7.5), Vector2(-3, 8.8), Vector2(9, 7.7),
	Vector2(17, 5.3), Vector2(23, 0.6)]
const DECK := 15.5
## Under the water's top, so that the boat sits in the sea and not on it.
const KEEL := 1.6
## How much the stern and the bow rise above the deck, and how far each plank stands out over the one below.
const SHEER := 2.0
const PLANK_LIP := 0.5
const PLANKS := 4
## A sail is this many faces high and wide, and half this thick.
const SAIL_ROWS := 5
const SAIL_COLUMNS := 4
const SAIL_HALF_THICK := 0.45


static func build() -> ModelData:
	var out := ModelData.new()
	out.arrays = _mesh_arrays()
	var corners: PackedInt32Array = out.arrays[Mesh.ARRAY_INDEX]
	out.triangles = int(corners.size() / 3.0)
	for id in PARTS:
		out.parts.append(id)
		out.middles.append(PARTS[id])
	out.back_thick = PackedVector2Array(BACK_THICK)
	out.pivot = PIVOT
	out.ground = GROUND
	out.base_height = BASE_HEIGHT
	out.bounds = AABB(Vector3(-REACH, -BASE_HEIGHT, -REACH), Vector3(REACH * 2.0, HEIGHT, REACH * 2.0))
	# Nothing turns: what only a trophy has would be tucked inside the hull.
	out.hub = Vector3(0, 10, 8)
	out.window_day = WINDOW_DAY
	out.window_dusk = WINDOW_DUSK
	return out


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	m.part = HULL
	_hull(m)
	_deck(m)
	_rails(m)
	_portholes(m)
	_cabin(m)
	m.part = MAST_PART
	_mast(m)
	m.part = MAIN_SAIL
	_sail(m, Vector4(1.4, 18.2, 18.4, 38.2), 4.5, MAIN_CLOTH)
	m.part = JIB
	_sail(m, Vector4(-1.4, 18.0, -13.4, 33.5), 3.5, JIB_CLOTH)
	m.part = BOOM
	_boom(m)
	m.part = FLAG
	_flag(m)
	m.part = WAVE_LEFT
	_sea(m, -1.0, Palette.BLUE)
	m.part = WAVE_RIGHT
	_sea(m, 1.0, Palette.GREEN)
	m.part = EXTRA
	Stand.ring_and_grass(m)
	return m.arrays(_shade)


## The baked soft shade: darker where the hull meets the water, low in the sea and at the foot of the sails.
static func _shade(at: Vector3, _normal: Vector3, of: int) -> float:
	match of:
		HULL:
			return lerpf(0.72, 1.0, smoothstep(2.5, 11.0, at.y))
		MAIN_SAIL, JIB:
			return lerpf(0.86, 1.0, smoothstep(18.0, 25.0, at.y))
		WAVE_LEFT, WAVE_RIGHT:
			return lerpf(0.82, 1.0, smoothstep(1.0, 6.0, at.y))
	return 1.0


## A point of the hull's side: rib i, how far down (0 deck, 1 keel), side -1 or 1.
static func _skin(i: int, down: float, side: float) -> Vector3:
	var rib := RIBS[i]
	var lift := SHEER if i == 0 or i == RIBS.size() - 1 else 0.0
	return Vector3(rib.x * lerpf(1.0, 0.72, down * down), lerpf(DECK + lift, KEEL, down),
		side * rib.y * lerpf(1.0, 0.5, down * down))


## Overlapping planks, lighter and darker by turns, closed at the stern, the bow and below.
static func _hull(m: Mesher) -> void:
	for plank in PLANKS:
		var a := float(plank) / PLANKS
		var b := float(plank + 1) / PLANKS
		var color := Palette.BROWN.lightened(0.14) if plank % 2 == 0 else Palette.BROWN.darkened(0.04)
		for i in RIBS.size() - 1:
			for side: float in [-1.0, 1.0]:
				_plank(m, i, Vector3(a, b, side), color)
		for i: int in [0, RIBS.size() - 1]:
			var lip := Vector3(0, 0, PLANK_LIP)
			m.quad([_skin(i, a, -1), _skin(i, a, 1), _skin(i, b, 1) + lip, _skin(i, b, -1) - lip], Vector3(0, 10, 0),
				color.darkened(0.1))
	for i in RIBS.size() - 1:
		m.quad([_skin(i, 1, -1), _skin(i + 1, 1, -1), _skin(i + 1, 1, 1), _skin(i, 1, 1)], Vector3(0, 10, 0), MAST)


## One plank between ribs i and i + 1; at is (down from, down to, side). Its lower edge stands out, with a face below.
static func _plank(m: Mesher, i: int, at: Vector3, color: Color) -> void:
	var lip := Vector3(0, 0, PLANK_LIP * at.z)
	var top := _skin(i, at.x, at.z)
	var next_top := _skin(i + 1, at.x, at.z)
	var low := _skin(i, at.y, at.z)
	var next_low := _skin(i + 1, at.y, at.z)
	m.quad([top, next_top, next_low + lip, low + lip], Vector3((top.x + next_top.x) * 0.5, 10.0, 0), color)
	m.quad([low + lip, next_low + lip, next_low, low], low + Vector3(0, 4, 0), color.darkened(0.3))


static func _deck(m: Mesher) -> void:
	for i in RIBS.size() - 1:
		for board in 4:
			var from := -1.0 + board * 0.5
			var color := Palette.HONEY if board % 2 == 0 else Palette.HONEY.darkened(0.1)
			m.quad([_skin(i, 0, from), _skin(i + 1, 0, from), _skin(i + 1, 0, from + 0.5), _skin(i, 0, from + 0.5)],
				Vector3.ZERO, color)


## The rail around the deck in the winner's color, with a knob at both ends.
static func _rails(m: Mesher) -> void:
	var up := Vector3(0, 0.5, 0)
	var last := RIBS.size() - 1
	m.accent = 1.0
	for side: float in [-1.0, 1.0]:
		var path := PackedVector3Array()
		for i in RIBS.size():
			path.append(_skin(i, 0.0, side) + up)
		m.rod(path, 1.1, Palette.CREAM, 6)
		Shapes.ball(m, _skin(0, 0, side) + up, 1.5, Palette.CREAM)
	m.rod(PackedVector3Array([_skin(0, 0, -1) + up, _skin(0, 0, 1) + up]), 1.1, Palette.CREAM, 6)
	Shapes.ball(m, Vector3(RIBS[last].x, DECK + SHEER + 0.5, 0), 1.8, Palette.CREAM)
	m.accent = 0.0


## Three round lit windows in each side, their rings in the winner's color. Each is (x, the hull's half width there).
static func _portholes(m: Mesher) -> void:
	var ports: Array[Vector2] = [Vector2(-10.0, 8.0), Vector2(0.0, 8.6), Vector2(10.0, 7.5)]
	for side: float in [1.0, -1.0]:
		m.place = Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3.ZERO)
		for port in ports:
			var middle := Vector2(port.x * side, 10.8)
			m.accent = 1.0
			m.prism(Mesher.ring_points(middle, 2.7, 8, PI / 8), Vector3(port.y - 2.0, port.y + 0.6, 0.45),
				Palette.YELLOW)
			m.accent = 0.0
			m.glow = 1.0
			m.prism(Mesher.ring_points(middle, 1.6, 8, PI / 8), Vector3(port.y - 1.0, port.y + 1.0, 0.3), Palette.WARM)
			m.glow = 0.0
	m.place = Transform3D.IDENTITY


## A little house at the stern with a red roof and a lit window.
static func _cabin(m: Mesher) -> void:
	Shapes.box(m, Vector4(-20.6, -14.8, 15.2, 20.6), Vector2(-4.0, 4.0), Palette.CREAM)
	m.prism([Vector2(-22.0, 20.2), Vector2(-13.6, 20.2), Vector2(-17.8, 24.0)], Vector3(-5.0, 5.0, 0.6), Palette.RED,
		true)
	for z: float in [3.8, -4.5]:
		m.glow = 1.0
		Shapes.relief(m, Vector4(-19.0, -16.4, 16.9, 19.3), Vector2(z, z + 0.7), Palette.WARM)
		m.glow = 0.0


## The mast with its two ropes and a yellow knob on top.
static func _mast(m: Mesher) -> void:
	m.rod(PackedVector3Array([Vector3(0, 12.0, 0), Vector3(0, 44.0, 0)]), 1.4, MAST.lightened(0.12), 8)
	Shapes.ball(m, Vector3(0, 44.8, 0), 1.7, Palette.YELLOW)
	for end: Vector3 in [Vector3(-17.8, 23.6, 0), Vector3(23.0, 18.0, 0)]:
		m.rod(PackedVector3Array([Vector3(0, 41.0, 0), end]), 0.3, MAST, 4)


## A point of a sail. at is (x at the mast, y of the foot, x of the free corner, y of the head), u runs from the mast
## outward and t from the foot up. The cloth bellies forward and is flat along the mast and the free edge.
static func _cloth(at: Vector4, belly: float, u: float, t: float) -> Vector3:
	var x := at.x + (at.z - at.x) * (1.0 - t) * u
	return Vector3(x, lerpf(at.y, at.w, t), belly * sin(PI * u) * sin(PI * (0.2 + 0.8 * t)))


## A full sail of sewn strips, front and back, closed around its edges, with a light rope along them.
static func _sail(m: Mesher, at: Vector4, belly: float, color: Color) -> void:
	var thick := Vector3(0, 0, SAIL_HALF_THICK)
	for row in SAIL_ROWS:
		var low := float(row) / SAIL_ROWS
		var high := float(row + 1) / SAIL_ROWS
		var strip := color.lightened(0.14) if row % 2 == 0 else color
		for column in SAIL_COLUMNS:
			var from := float(column) / SAIL_COLUMNS
			var to := float(column + 1) / SAIL_COLUMNS
			var p: Array[Vector3] = [_cloth(at, belly, from, low), _cloth(at, belly, to, low),
				_cloth(at, belly, to, high), _cloth(at, belly, from, high)]
			var mid := (p[0] + p[2]) * 0.5
			for face: float in [1.0, -1.0]:
				var off := thick * face
				m.quad([p[0] + off, p[1] + off, p[2] + off, p[3] + off], mid - thick * face * 20.0, strip)
	var foot := PackedVector3Array()
	for column in SAIL_COLUMNS + 1:
		foot.append(_cloth(at, belly, float(column) / SAIL_COLUMNS, 0.0))
	for i in SAIL_COLUMNS:
		m.quad([foot[i] - thick, foot[i + 1] - thick, foot[i + 1] + thick, foot[i] + thick],
			(foot[i] + foot[i + 1]) * 0.5 + Vector3(0, 4, 0), color.darkened(0.2))
	m.rod(foot, 0.65, Palette.CREAM, 5)
	m.rod(PackedVector3Array([Vector3(at.z, at.y, 0), Vector3(at.x, at.w, 0)]), 0.65, Palette.CREAM, 5)
	m.rod(PackedVector3Array([Vector3(at.x, at.y, 0), Vector3(at.x, at.w, 0)]), 0.6, color.darkened(0.15), 5)


## The orange spar under the main sail, with a knob at its end.
static func _boom(m: Mesher) -> void:
	m.rod(PackedVector3Array([Vector3(0.6, 17.2, 0), Vector3(18.6, 17.2, 0)]), 1.3, Palette.ORANGE, 8)
	Shapes.ball(m, Vector3(18.8, 17.2, 0), 1.7, Palette.ORANGE)


## A waving flag in the winner's color, its middle fold a little lighter.
static func _flag(m: Mesher) -> void:
	m.accent = 1.0
	m.prism([Vector2(0.8, 37.6), Vector2(5.2, 38.4), Vector2(5.8, 43.0), Vector2(0.8, 43.8)],
		Vector3(-0.7, 0.7, 0.3), Palette.RED, true)
	m.accent = 1.12
	m.prism([Vector2(5.1, 38.3), Vector2(12.0, 40.2), Vector2(5.7, 43.1)], Vector3(-0.3, 1.1, 0.3), Palette.RED, true)
	m.accent = 0.0


## One wave piece: its half of the sea on the stand, with a row of rolling crests in front of the hull and behind it.
static func _sea(m: Mesher, side: float, color: Color) -> void:
	var line := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		line.append(Vector2(sin(a) * 22.0 * side, cos(a) * 22.0))
	m.place = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
	m.prism(line, Vector3(0.2, 2.2, 0.5), color.lightened(0.2))
	m.place = Transform3D.IDENTITY
	_crests(m, side, Vector3(12.0, 7.4, 20.4), color.darkened(0.04))
	_crests(m, side, Vector3(-12.6, 7.0, 20.4), color.lightened(0.08))


## Two round crests from the middle outward, each rolling over with a thin lip of foam. row is (z, top, width).
static func _crests(m: Mesher, side: float, row: Vector3, color: Color) -> void:
	var wide := row.z / 2.0
	var low := 2.0
	var tall := row.y - low
	var line := PackedVector2Array([Vector2(0, 0.6)])
	for i in 2:
		for p: Vector2 in [Vector2(0.0, 0.08), Vector2(0.22, 0.3), Vector2(0.42, 0.72), Vector2(0.6, 0.95),
				Vector2(0.76, 1.0), Vector2(0.9, 0.88), Vector2(0.95, 0.66), Vector2(0.82, 0.64),
				Vector2(0.75, 0.46), Vector2(0.82, 0.22)]:
			line.append(Vector2((i + p.x) * wide * side, low + p.y * tall))
	line.append_array([Vector2(row.z * side, low), Vector2(row.z * side, 0.6)])
	m.prism(line, Vector3(row.x - 2.2, row.x + 2.2, 0.6), color, true)
	for i in 2:
		var foam := PackedVector2Array()
		for p: Vector2 in [Vector2(0.4, 0.7), Vector2(0.58, 0.98), Vector2(0.77, 1.07), Vector2(0.95, 0.92),
				Vector2(0.99, 0.62), Vector2(0.89, 0.78), Vector2(0.75, 0.87), Vector2(0.58, 0.83)]:
			foam.append(Vector2((i + p.x) * wide * side, low + p.y * tall))
		m.prism(foam, Vector3(row.x - 2.4, row.x + 2.5, 0.25), FOAM, true)
