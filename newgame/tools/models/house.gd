## The builder of the finished house of Shape Race, a carved cottage. tools/build_model.gd saves what build() gives as
## data/shape/models/house.res, which is what the game loads; this file is not in the app.
## One unit is one unit of the puzzle: the walls stand at x = 0, their front is +z, and y = 0 is the top of the round
## base.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
## For the round stand only, which every finished picture shares with the windmill.
const Stand := preload("res://tools/models/windmill/windmill_garden.gd")

const WALL := Color("#E9A23B")
const RED := Color("#C0392B")
const DOOR_WOOD := Color("#6D4C41")
const TIMBER := Color("#9A6438")
const HONEY := Color("#D9A766")
const CREAM := Color("#FFF1D6")
const WARM := Color("#FFD36B")
const YELLOW := Color("#F2C200")
const ORANGE := Color("#E9762B")
const TEAL := Color("#00897B")
const PINK := Color("#E91E63")
const GREEN := Color("#27AE60")
const STALK := Color("#8FA9C0")
const SMOKE := Color("#F4F4F2")
const STONES: Array[Color] = [Color("#CDBA94"), Color("#B3A285"), Color("#DCCBA6")]

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {WALLS, ROOF, DOOR, SUN, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"walls": Vector3(0, 14, 0), "roof": Vector3(0, 37, 0),
	"door": Vector3(0, 9, 11), "sun": SUN_AT, "extra": Vector3(0, -1.5, 0)}
const BACK_THICK: Array[Vector2] = [Vector2(-8, 16), Vector2(-7, 15), Vector2(9.6, 3), Vector2(-2.5, 5), Vector2.ZERO]

const SUN_AT := Vector3(24.0, 51.0, 0.0)
## The stand holds the walls in the middle of the stage, as high as the windmill's.
const PIVOT := Vector3(0.0, 2.6, 0.0)
const GROUND := -28.0
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy, and its height.
const REACH := 36.0
const HEIGHT := 76.0
## The sun turns slowly on; the one thing here that moves.
const SUN_DEG_PER_S := 20.0
const SUN_TURN_S := 18.0
## The light in the windows, and the fainter one that keeps the sun and the smoke bright, by day and at dusk.
const WINDOW_DAY := 0.35
const WINDOW_DUSK := 1.0
const FAINT_DAY := 0.1
const FAINT_DUSK := 0.6
## The stones' unevenness comes from this seed, so that every house is the same.
const DICE_SEED := 5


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
	out.spin_parts = 1 << SUN
	out.hub = SUN_AT
	out.axle = Vector3.BACK
	out.spin_deg_per_s = SUN_DEG_PER_S
	out.spin_turn_s = SUN_TURN_S
	out.window_day = WINDOW_DAY
	out.window_dusk = WINDOW_DUSK
	out.cloth_day = FAINT_DAY
	out.cloth_dusk = FAINT_DUSK
	return out


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = DICE_SEED
	m.part = WALLS
	_walls(m)
	_foundation(m, dice)
	_front_windows(m)
	_side_windows(m)
	m.part = ROOF
	_roof(m)
	_loft(m)
	_chimney(m)
	_flag(m)
	m.part = DOOR
	_door(m)
	m.part = SUN
	_sun(m)
	m.part = EXTRA
	_base(m)
	return m.arrays(_shade)


## The baked soft shade: darker at the foot, under the eaves and on the grass around the house.
static func _shade(at: Vector3, normal: Vector3, of: int) -> float:
	match of:
		WALLS:
			return lerpf(0.82, 1.0, smoothstep(0.4, 6.0, at.y)) * lerpf(1.0, 0.72, smoothstep(21.0, 28.0, at.y))
		DOOR:
			return lerpf(0.84, 1.0, smoothstep(0.4, 5.0, at.y))
		EXTRA:
			if at.y > 0.6:
				return lerpf(0.78, 1.0, smoothstep(0.6, 5.0, at.y))
			if normal.y > 0.7 and at.y > 0.3:
				return lerpf(0.68, 1.0, smoothstep(11.0, 21.0, Vector2(at.x, at.z).length()))
	return 1.0


## A block seen from the front: at is (x from, x to, y from, y to), deep is (back, front). No face at the back.
static func _relief(m: Mesher, at: Vector4, deep: Vector2, color: Color) -> void:
	m.prism([Vector2(at.x, at.z), Vector2(at.y, at.z), Vector2(at.y, at.w), Vector2(at.x, at.w)],
		Vector3(deep.x, deep.y, 0.35), color)


## A block seen from all sides.
static func _box(m: Mesher, at: Vector4, deep: Vector2, color: Color) -> void:
	m.prism([Vector2(at.x, at.z), Vector2(at.y, at.z), Vector2(at.y, at.w), Vector2(at.x, at.w)],
		Vector3(deep.x, deep.y, 0.5), color, true)


## The core, boards across the front and both sides, and the corner posts.
static func _walls(m: Mesher) -> void:
	_box(m, Vector4(-17.0, 17.0, 0.4, 28.0), Vector2(-10.0, 10.0), WALL)
	for row in 5:
		var low := 3.6 + 4.8 * row
		var color := WALL.lightened(0.07) if row % 2 == 0 else WALL
		var y := Vector2(low + 0.15, low + 4.65)
		_relief(m, Vector4(-15.4, 15.4, y.x, y.y), Vector2(9.9, 10.45), color)
		for side: float in [-1.0, 1.0]:
			m.place = Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO)
			_relief(m, Vector4(-8.8, 8.8, y.x, y.y), Vector2(16.9, 17.45), color)
		m.place = Transform3D.IDENTITY
	for x: float in [-16.5, 16.5]:
		for z: float in [-9.6, 9.8]:
			_box(m, Vector4(x - 1.4, x + 1.4, 3.4, 27.8), Vector2(z - 1.2, z + 1.2), TIMBER)


## A row of uneven stones at the foot, on the front and both sides.
static func _foundation(m: Mesher, dice: RandomNumberGenerator) -> void:
	_box(m, Vector4(-17.4, 17.4, 0.4, 3.2), Vector2(-10.4, 10.4), STONES[1].darkened(0.25))
	var walls: Array[Vector3] = [Vector3(0.0, 18.0, 10.4), Vector3(-PI / 2.0, 10.6, 17.4),
		Vector3(PI / 2.0, 10.6, 17.4)]
	var tone := 0
	for wall in walls:
		m.place = Transform3D(Basis(Vector3.UP, wall.x), Vector3.ZERO)
		var x := -wall.y
		while x < wall.y - 0.5:
			var to := minf(x + dice.randf_range(3.6, 5.8), wall.y)
			if wall.y - to < 2.0:
				to = wall.y
			tone += dice.randi_range(1, 2)
			_relief(m, Vector4(x + 0.12, to - 0.12, 0.4, dice.randf_range(3.3, 3.9)),
				Vector2(wall.z - 0.4, wall.z + dice.randf_range(0.6, 1.1)), STONES[tone % 3])
			x = to
	m.place = Transform3D.IDENTITY


static func _front_windows(m: Mesher) -> void:
	for x: float in [-10.6, 10.6]:
		_window(m, x)
		m.accent = 1.0
		for side: float in [-1.0, 1.0]:
			var mid := x + 5.5 * side
			_relief(m, Vector4(mid - 1.3, mid + 1.3, 10.8, 20.6), Vector2(10.2, 11.6), TEAL)
			_relief(m, Vector4(mid - 0.8, mid + 0.8, 15.2, 16.2), Vector2(11.5, 12.0), TEAL.lightened(0.3))
		m.accent = 0.0
		_box(m, Vector4(x - 4.6, x + 4.6, 7.4, 10.4), Vector2(10.0, 13.2), TIMBER)
		for i in 3:
			_ball(m, Vector3(x - 2.8 + 2.8 * i, 11.0, 12.4), 1.5, PINK if i != 1 else YELLOW)


## A lit window with a cross, around x on the wall whose face is at z = 10 in the mesher's place.
static func _window(m: Mesher, x: float) -> void:
	_relief(m, Vector4(x - 4.2, x + 4.2, 10.4, 20.8), Vector2(10.0, 11.1), CREAM)
	m.glow = 1.0
	_relief(m, Vector4(x - 3.2, x + 3.2, 11.6, 19.6), Vector2(10.8, 11.45), WARM)
	m.glow = 0.0
	_relief(m, Vector4(x - 0.45, x + 0.45, 11.6, 19.6), Vector2(11.3, 11.9), TIMBER)
	_relief(m, Vector4(x - 3.2, x + 3.2, 15.2, 16.1), Vector2(11.3, 11.9), TIMBER)


## One window in each side wall, which the turning stand shows.
static func _side_windows(m: Mesher) -> void:
	for side: float in [-1.0, 1.0]:
		m.place = Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * 7.0, 0, 0))
		_window(m, 0.0)
		_relief(m, Vector4(-4.8, 4.8, 8.8, 10.4), Vector2(10.0, 12.0), TIMBER)
	m.place = Transform3D.IDENTITY


## The red gable with scalloped shingles, the two shingled slopes, their light boards and the ridge.
static func _roof(m: Mesher) -> void:
	m.prism([Vector2(-18, 27.6), Vector2(18, 27.6), Vector2(0, 46.5)], Vector3(-9.6, 9.6, 0.6), RED, true)
	_gable(m)
	for side: float in [-1.0, 1.0]:
		_slope(m, side)
		m.accent = 1.0
		m.bar(Vector2(23.0 * side, 26.6), Vector2(-0.6 * side, 49.4), 2.5, Vector3(11.4, 13.5, 0.5), CREAM)
		m.accent = 0.0
	_box(m, Vector4(-1.8, 1.8, 49.0, 51.4), Vector2(-12.6, 13.0), RED.darkened(0.2))


## Rows of scalloped shingles on the red gable, narrower toward the top.
static func _gable(m: Mesher) -> void:
	for row in 4:
		var low := 28.4 + 4.0 * row
		var half := 18.0 * (46.5 - low - 2.0) / 18.9
		var line := PackedVector2Array([Vector2(half, low + 4.2), Vector2(-half, low + 4.2)])
		var count := maxi(2, roundi(half / 2.4))
		for i in count:
			var from := -half + 2.0 * half * i / count
			var wide := 2.0 * half / count
			line.append_array([Vector2(from, low + 1.4), Vector2(from + wide * 0.3, low),
				Vector2(from + wide * 0.7, low)])
		line.append(Vector2(half, low + 1.4))
		m.prism(line, Vector3(9.3, 10.8 - 0.25 * row, 0.35), RED.lightened(0.03 + 0.035 * row))


## One side of the roof: rows of shingles, each row a little lighter than the one below.
static func _slope(m: Mesher, side: float) -> void:
	var eave := Vector3(23.0 * side, 26.4, 0)
	var up := Vector3(0, 50.0, 0) - eave
	var long := up.length()
	up = up.normalized()
	var across := Vector3(0, 0, -side)
	var basis := Basis(across, up, across.cross(up))
	# The underside, which shows under the eave from the front.
	m.place = Transform3D(basis, eave)
	m.quad([Vector3(-12.2, 0.6, -0.5), Vector3(12.2, 0.6, -0.5), Vector3(12.2, long, -0.5), Vector3(-12.2, long, -0.5)],
		Vector3(0, long * 0.5, 4.0), RED.darkened(0.35))
	for row in 5:
		m.place = Transform3D(basis, eave + up * (long * row / 5.0))
		var shift := 0.75 if row % 2 == 0 else -0.75
		for i in 4:
			var x := -12.0 + 6.0 * i + shift
			var from := maxf(x, -12.2)
			var to := minf(x + 5.7, 12.2)
			var tall := long / 5.0 + 1.4
			var color := RED.lightened(0.035 * row + (0.07 if (i + row) % 2 == 0 else 0.0))
			m.prism([Vector2(from, 1.0), Vector2(from + 1.2, -0.4), Vector2(to - 1.2, -0.4), Vector2(to, 1.0),
				Vector2(to, tall), Vector2(from, tall)], Vector3(-0.6, 0.95 + 0.1 * (4 - row), 0.45), color)
	m.place = Transform3D.IDENTITY


## The round window under the roof.
static func _loft(m: Mesher) -> void:
	m.prism(Mesher.ring_points(Vector2(0, 35.0), 5.2, 8, PI / 8), Vector3(10.0, 11.4, 0.5), CREAM)
	m.glow = 1.0
	m.prism(Mesher.ring_points(Vector2(0, 35.0), 3.8, 8, PI / 8), Vector3(11.0, 11.7, 0.25), WARM)
	m.glow = 0.0
	_relief(m, Vector4(-0.45, 0.45, 31.6, 38.4), Vector2(11.5, 12.1), TIMBER)
	_relief(m, Vector4(-3.4, 3.4, 34.55, 35.45), Vector2(11.5, 12.1), TIMBER)


## The chimney with its bands of brick, and three puffs of smoke that grow as they rise.
static func _chimney(m: Mesher) -> void:
	_box(m, Vector4(-15.0, -8.0, 31.0, 47.0), Vector2(-6.0, 1.0), STONES[1])
	for row in 3:
		var y := 36.6 + 3.4 * row
		var x := -14.6 + (1.9 if row % 2 == 1 else 0.3)
		_relief(m, Vector4(x, x + 3.6, y, y + 2.0), Vector2(0.6, 1.5), STONES[2 if row % 2 == 0 else 0])
	_box(m, Vector4(-16.2, -6.8, 46.0, 49.2), Vector2(-7.2, 2.2), TIMBER)
	m.glow = 0.45
	for puff: Vector3 in [Vector3(-12.0, 51.2, 2.0), Vector3(-15.3, 54.8, 2.6), Vector3(-13.0, 59.2, 3.1)]:
		_ball(m, Vector3(puff.x, puff.y, -2.5), puff.z, SMOKE)
	m.glow = 0.0


static func _ball(m: Mesher, at: Vector3, r: float, color: Color) -> void:
	var was := m.place
	m.place = was * Transform3D(Basis.IDENTITY, at)
	m.lathe([Vector2(0, -r), Vector2(r * 0.75, -r * 0.65), Vector2(r, 0), Vector2(r * 0.75, r * 0.65),
		Vector2(0, r)], [color], 8, true)
	m.place = was


## Only on a trophy: a pennant on the ridge in the winner's color.
static func _flag(m: Mesher) -> void:
	m.trophy_only = 1.0
	var at := Vector3(0, 0, 7.0)
	m.rod([at + Vector3(0, 50, 0), at + Vector3(0, 63.6, 0)], 0.6, CREAM, 6)
	var xs: Array[float] = [0.3, 4.6, 8.8, 12.6]
	var zs: Array[float] = [0.0, 0.8, -0.5, 0.4]
	var tops: Array[float] = [63.2, 62.2, 60.6, 58.4]
	var bottoms: Array[float] = [53.4, 54.6, 56.2, 57.8]
	for face: float in [1.0, -1.0]:
		for i in 3:
			m.accent = 1.0 if i != 1 else 1.12
			m.quad([at + Vector3(xs[i], tops[i], zs[i]), at + Vector3(xs[i + 1], tops[i + 1], zs[i + 1]),
				at + Vector3(xs[i + 1], bottoms[i + 1], zs[i + 1]), at + Vector3(xs[i], bottoms[i], zs[i])],
				Vector3(6, 60, -60.0 * face), TEAL)
	m.accent = 0.0
	m.trophy_only = 0.0


## A plank door in an arched frame with iron bands, a round knob and a stone step.
static func _door(m: Mesher) -> void:
	m.prism([Vector2(-6.6, 0.4), Vector2(6.6, 0.4), Vector2(6.6, 14.0), Vector2(3.8, 17.8), Vector2(-3.8, 17.8),
		Vector2(-6.6, 14.0)], Vector3(9.8, 11.4, 0.5), CREAM)
	for i in 3:
		var x := -5.1 + 3.4 * i
		var top := 16.2 if i == 1 else 14.8
		var low_side := 13.9 if i != 1 else top
		m.prism([Vector2(x + 0.06, 0.6), Vector2(x + 3.34, 0.6), Vector2(x + 3.34, top if i == 0 else low_side),
			Vector2(x + 0.06, top if i == 2 else low_side)], Vector3(10.6, 12.3, 0.4), DOOR_WOOD.lightened(0.06 * i))
	m.accent = 1.0
	for y: float in [3.4, 11.0]:
		_relief(m, Vector4(-5.3, 5.3, y, y + 1.6), Vector2(11.8, 12.9), HONEY)
	m.accent = 0.0
	m.prism(Mesher.ring_points(Vector2(2.9, 8.0), 1.4, 8), Vector3(12.0, 13.7, 0.4), YELLOW)
	_box(m, Vector4(-7.6, 7.6, 0.4, 1.8), Vector2(10.0, 15.0), STONES[2])


## A carved sun as the windmill's: a twelve-sided face and twelve rays with a ridge.
static func _sun(m: Mesher) -> void:
	m.glow = 0.85
	m.place = Transform3D(Basis.IDENTITY, SUN_AT)
	var rays := ORANGE.lerp(YELLOW, 0.6)
	for i in 12:
		var way := TAU * i / 12.0
		var tip := _flat(Vector2.from_angle(way) * (10.2 if i % 2 == 0 else 9.0))
		var a := _flat(Vector2.from_angle(way - 0.258) * 6.4)
		var b := _flat(Vector2.from_angle(way + 0.258) * 6.4)
		for face: float in [1.0, -1.0]:
			var ridge := _flat(Vector2.from_angle(way) * 6.1) + Vector3(0, 0, 0.95 * face)
			m.tri([a, tip, ridge], Vector3.ZERO, rays)
			m.tri([b, tip, ridge], Vector3.ZERO, rays)
	m.place = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), SUN_AT)
	m.lathe([Vector2(0.0, -2.9), Vector2(4.5, -2.7), Vector2(6.5, -1.0), Vector2(6.5, 1.0), Vector2(4.5, 2.7),
		Vector2(0.0, 2.9)], [YELLOW, YELLOW, YELLOW, YELLOW.lightened(0.12), YELLOW], 12, true, PI / 12)
	m.glow = 0.0
	m.place = Transform3D.IDENTITY


static func _flat(p: Vector2) -> Vector3:
	return Vector3(p.x, p.y, 0.0)


## The stand with its grass, the path, the bushes, the daisies and the sun's stalk.
static func _base(m: Mesher) -> void:
	Stand._ring_and_grass(m)
	# The windmill covers the grass's middle, which the stand leaves open.
	m.lathe([Vector2(9.0, 0.5), Vector2(0.0, 0.5)], [GREEN.lerp(Color("#B9DDA8"), 0.55)], 18)
	_path(m)
	for at: Vector3 in [Vector3(-20.6, 2.8, 6.4), Vector3(-21.6, 2.0, 0.6), Vector3(20.2, 2.8, 7.0)]:
		_ball(m, at, at.y + 1.2, GREEN)
	for at: Vector2 in [Vector2(-13.0, 15.4), Vector2(-17.2, 11.8), Vector2(11.4, 16.6), Vector2(15.6, 13.4)]:
		_daisy(m, at)
	var bend := Vector3(31.0, 16.0, -5.0)
	var path := PackedVector3Array()
	for i in 8:
		var t := i / 7.0
		path.append(Vector3(19.0, 0.3, -7.0).lerp(bend, t).lerp(bend.lerp(SUN_AT - Vector3(0, 6, 0), t), t))
	m.rod(path, 0.65, STALK, 6)


## Lies on the grass; at is (x, z).
static func _daisy(m: Mesher, at: Vector2) -> void:
	m.place = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(at.x, 0.5, at.y))
	var petals := PackedVector2Array()
	for i in 12:
		petals.append(Vector2.from_angle(TAU * i / 12.0) * (1.9 if i % 2 == 0 else 1.1))
	m.prism(petals, Vector3(0.0, 0.6, 0.0), Color.WHITE)
	m.prism(Mesher.ring_points(Vector2.ZERO, 0.8, 6), Vector3(0.5, 1.05, 0.2), YELLOW)
	m.place = Transform3D.IDENTITY


## Three stepping stones from the step toward the ring.
static func _path(m: Mesher) -> void:
	m.place = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
	var y := -15.4
	for i in 3:
		var half := 2.6 + 0.3 * i
		var skew := 0.5 if i % 2 == 0 else -0.5
		m.prism([Vector2(-half + skew, y), Vector2(-half, y - 1.6), Vector2(half + skew, y - 1.7), Vector2(half, y)],
			Vector3(0.3, 0.95, 0.25), STONES[2].lightened(0.1 * i))
		y -= 2.1
	m.place = Transform3D.IDENTITY
