## The builder of the finished train, a carved steam engine with puffs of smoke, coupled to a green wagon, on a piece
## of track. tools/build_model.gd saves what build() gives as data/shape/models/train.res, which is what the game loads;
## this file is not in the app. The engine faces +x, as in the puzzle, its near side is +z, and y = 0 is the top of the
## round base. One unit of the puzzle is SCALE units here, so that the parts lie as the pieces do.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")
const Props := preload("res://tools/models/kit/props.gd")
const Wheels := preload("res://tools/models/car/wheels.gd")

## The colors of the puzzle's pieces that the kit lacks, and of the smoke.
const SKY := Color("#85C1E9")
const SMOKE_BOX := Color("#4E342E")
const SMOKE := Color("#FFF8EA")
const LAMP := Color("#FFB020")

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {ENGINE, CAB, WINDOW, CHIMNEY, SMOKEBOX, WHEEL_FRONT, WHEEL_BACK, CARRIAGE, CARRIAGE_WINDOW, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"engine": Vector3(-17.5, 24.0, 0), "cab": Vector3(-25.0, 37.2, 0),
	"window": Vector3(-25.0, 37.2, 9), "chimney": Vector3(-6.2, 41.0, 0), "smokebox": Vector3(-5.0, 30.0, 9),
	"wheel front": Vector3(-23.0, 11.0, 10), "wheel back": Vector3(-7.0, 11.0, 10),
	"carriage": Vector3(18.8, 22.0, 0), "carriage window": Vector3(18.8, 23.5, 9), "extra": Vector3(0, -1.5, 0)}
const BACK_THICK: Array[Vector2] = [Vector2(-8, 16), Vector2(-9, 18), Vector2(9, 2), Vector2(-5, 10),
	Vector2(9, 3), Vector2(8, 4), Vector2(8, 4), Vector2(-8, 16), Vector2(8, 2), Vector2.ZERO]

## The top of the rails, on which every wheel stands.
const RAIL_TOP := 3.5
## The engine's big wheels: their places along x, radius and width. Their distance from the middle is the rails' own.
const WHEEL_XS: Array[float] = [-23.0, -7.0]
const WHEEL_R := 7.5
const WHEEL_WIDE := 3.6
const TRACK_Z := 9.6
## The wagon's small wheels.
const WAGON_XS: Array[float] = [11.3, 26.2]
const WAGON_R := 5.0
## The boiler's middle height and radius.
const BOILER_Y := 26.0
const BOILER_R := 8.4

## The round stand of the other models, made this much wider to reach under both ends of the train. No deeper: a deeper
## one would sink into the board while the stand tips up.
const STAND_WIDENING := 1.35
## Left of the middle: a wide toy stands over to the left, in the middle of the open field beside the end card.
## Lower than the car's: the tall toy would otherwise leave a phone's picture at the top as it swells.
const PIVOT := Vector3(-14.0, -10.5, 0.0)
const GROUND := -18.0
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy, and its height.
const REACH := 38.0
const HEIGHT := 70.0
## The light in the lamp, and the fainter one in the cab's windows, by day and at dusk.
const LAMP_DAY := 0.35
const LAMP_DUSK := 1.0
const FAINT_DAY := 0.1
const FAINT_DUSK := 0.7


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
	out.hub = PARTS["engine"]
	out.window_day = LAMP_DAY
	out.window_dusk = LAMP_DUSK
	out.cloth_day = FAINT_DAY
	out.cloth_dusk = FAINT_DUSK
	return out


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	m.part = ENGINE
	_engine(m)
	_nose(m)
	m.part = CAB
	_cab(m)
	m.part = WINDOW
	_cab_windows(m)
	m.part = CHIMNEY
	_chimney(m)
	m.part = SMOKEBOX
	_smokebox(m)
	for i in WHEEL_XS.size():
		m.part = WHEEL_FRONT + i
		for side: float in [-1.0, 1.0]:
			Wheels.wheel(m, Vector3(WHEEL_XS[i], RAIL_TOP + WHEEL_R, side * TRACK_Z), WHEEL_R, WHEEL_WIDE,
				Palette.BROWN)
		_axle(m, WHEEL_XS[i], RAIL_TOP + WHEEL_R)
	m.part = CARRIAGE
	_wagon(m)
	m.part = CARRIAGE_WINDOW
	_wagon_windows(m)
	m.part = EXTRA
	_base(m)
	return m.arrays(_shade)


## The baked soft shade: darker low on the engine and the wagon and under their roofs.
static func _shade(at: Vector3, _normal: Vector3, of: int) -> float:
	match of:
		ENGINE:
			return lerpf(0.8, 1.0, smoothstep(14.0, 23.0, at.y))
		CAB:
			if at.y < 46.5:
				return lerpf(1.0, 0.8, smoothstep(42.0, 46.0, at.y))
		CARRIAGE:
			if at.y < 30.0:
				return lerpf(0.82, 1.0, smoothstep(14.0, 20.0, at.y))
	return 1.0


## The red frame and round boiler with honey bands, its dark front and the glowing headlamp on it.
static func _engine(m: Mesher) -> void:
	Shapes.box(m, Vector4(-33.0, -2.0, 14.6, 19.2), Vector2(-7.4, 7.4), Palette.RED.darkened(0.12))
	# The lathe's axis lies along x: a height in the profile is a place along the engine.
	m.place = Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0, BOILER_Y, 0))
	m.lathe([Vector2(BOILER_R, -19.0), Vector2(BOILER_R, -8.0), Vector2(BOILER_R + 0.6, -8.0),
		Vector2(BOILER_R + 0.6, -3.6), Vector2(BOILER_R - 1.0, -2.4), Vector2(0.0, -1.6)],
		[Palette.RED, SMOKE_BOX, SMOKE_BOX.lightened(0.08), SMOKE_BOX.lightened(0.18), SMOKE_BOX.lightened(0.1)], 14,
		true)
	for x: float in [-15.0, -8.0]:
		m.lathe([Vector2(BOILER_R, x - 1.0), Vector2(BOILER_R + 1.0, x), Vector2(BOILER_R, x + 1.0)],
			[Palette.HONEY], 14, true)
	m.place = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-2.6, BOILER_Y, 0))
	Wheels.lamp(m, Vector3(0, 0, 0.8), 3.4, LAMP)
	m.place = Transform3D.IDENTITY


## The gold cowcatcher under the engine's front, in the winner's color on a trophy.
static func _nose(m: Mesher) -> void:
	m.accent = 1.0
	m.prism([Vector2(-3.0, 16.0), Vector2(0.0, 16.0), Vector2(3.0, 7.0), Vector2(-3.0, 7.0)],
		Vector3(-7.0, 7.0, 0.8), Palette.YELLOW, true)
	m.accent = 0.0


## The red bunker, the tall blue cab on it and the wide roof in the winner's color.
static func _cab(m: Mesher) -> void:
	Shapes.box(m, Vector4(-33.4, -17.6, 19.0, 31.0), Vector2(-9.2, 9.2), Palette.RED)
	m.prism([Vector2(-32.5, 30.0), Vector2(-17.5, 30.0), Vector2(-17.5, 47.5), Vector2(-32.5, 47.5)],
		Vector3(-8.8, 8.8, 1.4), Palette.BLUE, true)
	m.accent = 1.0
	m.prism([Vector2(-35.6, 46.4), Vector2(-14.4, 46.4), Vector2(-13.8, 48.6), Vector2(-17.0, 51.0),
		Vector2(-25.0, 52.0), Vector2(-33.0, 51.0), Vector2(-36.2, 48.6)], Vector3(-11.0, 11.0, 1.4), Palette.YELLOW,
		true)
	m.accent = 0.0


## A sky window in a cream frame with a white glint on both sides.
static func _cab_windows(m: Mesher) -> void:
	_both_sides(m, -25.0, [Vector2(-30.8, 32.4), Vector2(-19.2, 32.4), Vector2(-19.2, 42.6), Vector2(-21.0, 44.4),
		Vector2(-29.0, 44.4), Vector2(-30.8, 42.6)], Vector3(8.6, 9.7, 0.35), SMOKE)
	m.glow = 0.3
	_both_sides(m, -25.0, [Vector2(-29.2, 34.0), Vector2(-20.8, 34.0), Vector2(-20.8, 41.8), Vector2(-22.0, 42.8),
		Vector2(-28.0, 42.8), Vector2(-29.2, 41.8)], Vector3(9.4, 10.2, 0.25), SKY)
	m.glow = 0.0
	_both_sides(m, -25.0, [Vector2(-28.0, 35.4), Vector2(-26.4, 35.4), Vector2(-23.0, 41.4), Vector2(-24.6, 41.4)],
		Vector3(10.0, 10.4, 0.0), Color.WHITE)


## The slate chimney with its wide rim and three puffs of smoke that drift back over the cab.
static func _chimney(m: Mesher) -> void:
	m.place = Transform3D(Basis.IDENTITY, Vector3(-6.2, 0, 0))
	m.lathe([Vector2(4.6, 33.0), Vector2(3.7, 44.0)], [Palette.SLATE], 12, true)
	m.accent = 1.12
	m.lathe([Vector2(3.7, 44.0), Vector2(5.8, 46.0), Vector2(5.8, 47.8), Vector2(0.0, 48.0)],
		[Palette.SLATE, Palette.SLATE.lightened(0.22), Palette.IRON], 12, true)
	m.accent = 0.0
	m.place = Transform3D.IDENTITY
	_smoke(m, Vector3(-6.0, 51.4, 0), 3.0)
	_smoke(m, Vector3(-10.4, 55.4, 0), 3.8)
	_smoke(m, Vector3(-17.0, 57.0, 0), 4.6)


static func _smoke(m: Mesher, at: Vector3, r: float) -> void:
	m.place = Transform3D(Basis.IDENTITY, at)
	m.lathe([Vector2(0, -r), Vector2(r * 0.75, -r * 0.66), Vector2(r, 0), Vector2(r * 0.75, r * 0.66),
		Vector2(0, r)], [SMOKE], 9, true)
	m.place = Transform3D.IDENTITY


## The dark round door on each side of the boiler's front, with its honey knob and rivets.
static func _smokebox(m: Mesher) -> void:
	var at := Vector2(-5.0, 30.0)
	_both_sides(m, at.x, Mesher.ring_points(at, 7.4, 14), Vector3(8.6, 10.8, 0.9), SMOKE_BOX)
	_both_sides(m, at.x, Mesher.ring_points(at, 2.4, 8), Vector3(10.4, 12.2, 0.8), Palette.HONEY)
	for i in 6:
		var rivet := at + Vector2.from_angle(TAU * i / 6.0) * 5.0
		_both_sides(m, at.x, Mesher.ring_points(rivet, 0.8, 5), Vector3(10.6, 11.4, 0.0), Palette.SAND)


static func _axle(m: Mesher, x: float, y: float) -> void:
	Shapes.box(m, Vector4(x - 1.0, x + 1.0, y - 1.0, y + 1.0), Vector2(-TRACK_Z, TRACK_Z), Palette.IRON)


## The green wagon on its small wheels, its roof in the winner's color, and the coupling to the engine.
static func _wagon(m: Mesher) -> void:
	m.prism([Vector2(5.0, 13.8), Vector2(32.6, 13.8), Vector2(32.6, 31.0), Vector2(5.0, 31.0)],
		Vector3(-8.4, 8.4, 1.4), Palette.GREEN, true)
	m.accent = 1.0
	m.prism([Vector2(3.6, 30.0), Vector2(34.0, 30.0), Vector2(31.0, 34.6), Vector2(19.0, 36.6), Vector2(7.0, 34.6)],
		Vector3(-9.8, 9.8, 1.0), Palette.YELLOW.darkened(0.12), true)
	m.accent = 0.0
	Shapes.box(m, Vector4(-3.0, 6.0, 15.0, 17.4), Vector2(-2.0, 2.0), Palette.IRON)
	for x in WAGON_XS:
		for side: float in [-1.0, 1.0]:
			_small_wheel(m, Vector3(x, RAIL_TOP + WAGON_R, side * TRACK_Z))
		_axle(m, x, RAIL_TOP + WAGON_R)


## A plain iron wheel with a honey hub, cheaper than the engine's spoked ones.
static func _small_wheel(m: Mesher, at: Vector3) -> void:
	var side := signf(at.z)
	var iron := Palette.IRON.lightened(0.1)
	m.place = Transform3D(Basis(Vector3.RIGHT, side * PI / 2.0), at)
	m.lathe([Vector2(0.0, -1.6), Vector2(WAGON_R, -1.6), Vector2(WAGON_R, 1.0), Vector2(WAGON_R * 0.8, 1.7),
		Vector2(WAGON_R * 0.62, 0.9), Vector2(0.0, 0.9)],
		[iron.darkened(0.3), iron.darkened(0.3), iron.lightened(0.15), iron, iron.lightened(0.12)], 14, true)
	m.lathe([Vector2(WAGON_R * 0.34, 0.9), Vector2(WAGON_R * 0.24, 2.3), Vector2(0.0, 2.6)], [Palette.HONEY], 8, true)
	m.place = Transform3D.IDENTITY


## The wide sand window with its two timber bars, on both sides of the wagon.
static func _wagon_windows(m: Mesher) -> void:
	var middle := 18.8
	_both_sides(m, middle, _rect(10.6, 27.0, 18.4, 28.6), Vector3(8.2, 9.3, 0.35), SMOKE)
	_both_sides(m, middle, _rect(12.0, 25.6, 19.8, 27.2), Vector3(9.0, 9.9, 0.25), Palette.SAND)
	for x: float in [16.4, 21.2]:
		_both_sides(m, middle, _rect(x - 0.6, x + 0.6, 19.8, 27.2), Vector3(9.7, 10.4, 0.2), Palette.TIMBER)


## The stand with its grass, the sleepers and rails, and a daisy on each side. The round stand is stretched sideways.
static func _base(m: Mesher) -> void:
	m.place = Transform3D(Basis.from_scale(Vector3(STAND_WIDENING, 1.0, 1.0)), Vector3.ZERO)
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	m.place = Transform3D.IDENTITY
	# Seven of them: one further out would stick out over the stand's rim.
	for i in 7:
		var x := -24.0 + 8.0 * i
		Shapes.relief(m, Vector4(x - 2.0, x + 2.0, 0.4, 1.9), Vector2(-13.0, 13.0), Palette.TIMBER)
	for z: float in [-TRACK_Z, TRACK_Z]:
		Shapes.box(m, Vector4(-29.5, 29.5, 1.6, RAIL_TOP), Vector2(z - 1.0, z + 1.0), Palette.SLATE.lightened(0.3))
	for at: Vector2 in [Vector2(-10.0, 18.6), Vector2(17.0, 17.6), Vector2(4.0, -18.6)]:
		Props.daisy(m, at)


## A flat carving on the near side (+z) and the same one on the far side, at the same x and y; "middle" is the x about
## which it is turned, not mirrored, which would turn its faces inside out. deep is as the near side's prism takes it.
## Both get a back: the smoke box's round door stands over the boiler, where the far one is seen from behind.
static func _both_sides(m: Mesher, middle: float, line: PackedVector2Array, deep: Vector3, color: Color) -> void:
	m.prism(line, deep, color, false, true)
	var turned := PackedVector2Array()
	for point in line:
		turned.append(Vector2(2.0 * middle - point.x, point.y))
	m.place = Transform3D(Basis(Vector3.UP, PI), Vector3(2.0 * middle, 0, 0))
	m.prism(turned, deep, color, false, true)
	m.place = Transform3D.IDENTITY


static func _rect(left: float, right: float, low: float, high: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(left, low), Vector2(right, low), Vector2(right, high), Vector2(left, high)])
