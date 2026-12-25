## The builder of the finished car, a chunky old-time delivery car with a suitcase on its tall cabin, on a stretch of
## road. tools/build_model.gd saves what build() gives as data/shape/models/car.res, which is what the game loads; this
## file is not in the app. The car faces +x, its near side is +z, and y = 0 is the top of the round base. One unit of
## the puzzle is SCALE units here, so that the parts lie as the pieces do.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")
const Props := preload("res://tools/models/kit/props.gd")
const Wheels := preload("res://tools/models/car/wheels.gd")

## The colors of the puzzle's pieces.
const SKY := Color("#85C1E9")
const LAMP := Color("#FFB020")
const ROAD := Color("#7F8C8D")

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {BODY, CABIN, WINDOW, DOOR, BONNET, WHEEL_FRONT, WHEEL_BACK, HEADLIGHT, ROAD_PART, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"body": Vector3(-7.2, 19.2, 0), "cabin": Vector3(-4.8, 33.6, 0),
	"window": Vector3(-4.8, 33.6, 9), "door": Vector3(0.8, 19.3, 10), "bonnet": Vector3(18, 19.2, 0),
	"wheel front": Vector3(-18, 9.6, 11), "wheel back": Vector3(12, 9.6, 11), "headlight": Vector3(24, 20.4, 9),
	"road": Vector3(-2.4, 1.1, 0), "extra": Vector3(0, -1.5, 0)}
const BACK_THICK: Array[Vector2] = [Vector2(-7, 14), Vector2(-7, 14), Vector2(8, 2), Vector2(9, 2), Vector2(-6, 12),
	Vector2(9, 4), Vector2(9, 4), Vector2(8, 4), Vector2(-6, 12), Vector2.ZERO]

## Model units in one unit of the puzzle.
const SCALE := 1.2
const WHEEL_R := 6.5 * SCALE
const WHEEL_WIDE := 4.8
## The wheels' middles: their height, their places along x and their distance from the middle.
const AXLE_Y := 9.6
const WHEEL_XS: Array[float] = [-18.0, 12.0]
const WHEEL_Z := 11.2

## The stand holds the car in the middle of the stage; any higher and the suitcase leaves a phone's picture as it swells.
const PIVOT := Vector3(0.0, -5.0, 0.0)
const GROUND := -25.0
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy, and its height.
const REACH := 32.0
const HEIGHT := 64.0
## The light in the lamps, and the fainter one, by day and at dusk.
const LAMP_DAY := 0.35
const LAMP_DUSK := 1.0
const FAINT_DAY := 0.1
const FAINT_DUSK := 0.6
## How far the road reaches: just inside the stand's edge, and half its width.
const ROAD_R := 24.4
const ROAD_HALF := 16.5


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
	out.hub = PARTS["body"]
	out.window_day = LAMP_DAY
	out.window_dusk = LAMP_DUSK
	out.cloth_day = FAINT_DAY
	out.cloth_dusk = FAINT_DUSK
	return out


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	m.part = BODY
	_body(m)
	_mudguards(m)
	m.part = CABIN
	_cabin(m)
	_roof(m)
	_suitcase(m)
	m.part = WINDOW
	_windows(m)
	m.part = DOOR
	_doors(m)
	m.part = BONNET
	_bonnet(m)
	for i in WHEEL_XS.size():
		m.part = WHEEL_FRONT + i
		for side: float in [-1.0, 1.0]:
			Wheels.wheel(m, Vector3(WHEEL_XS[i], AXLE_Y, side * WHEEL_Z), WHEEL_R, WHEEL_WIDE, Palette.BROWN)
		Shapes.box(m, Vector4(WHEEL_XS[i] - 1.2, WHEEL_XS[i] + 1.2, AXLE_Y - 1.2, AXLE_Y + 1.2), Vector2(-9.4, 9.4),
			Palette.IRON)
	m.part = HEADLIGHT
	for side: float in [-1.0, 1.0]:
		Wheels.lamp(m, Vector3(24.0, 20.4, side * 9.0), 5.2, LAMP)
	m.part = ROAD_PART
	_road(m)
	m.part = EXTRA
	_base(m)
	return m.arrays(_shade)


## The baked soft shade: darker at the foot of the car, under the roof and on the grass under the road's edge.
static func _shade(at: Vector3, _normal: Vector3, of: int) -> float:
	match of:
		BODY, BONNET:
			return lerpf(0.8, 1.0, smoothstep(11.0, 19.0, at.y))
		CABIN:
			if at.y < 45.0:
				return lerpf(1.0, 0.8, smoothstep(36.0, 41.5, at.y))
	return 1.0


## The red box with a rounded back, its cream stripes, the chassis, the running boards and the rear bumper.
static func _body(m: Mesher) -> void:
	m.prism([Vector2(-25.2, 12.0), Vector2(11.4, 12.0), Vector2(11.4, 26.4), Vector2(-22.4, 26.4),
		Vector2(-25.2, 23.6)], Vector3(-9, 9, 1.6), Palette.RED, true)
	_both_sides(m, _rect(-23.0, -3.0, 22.6, 23.8), Vector3(8.8, 9.45, 0.3), Palette.CREAM)
	Shapes.box(m, Vector4(-23.0, 25.0, 9.6, 12.6), Vector2(-7.0, 7.0), Palette.IRON)
	Shapes.box(m, Vector4(-10.0, 4.0, 9.4, 11.6), Vector2(-12.8, 12.8), Palette.TIMBER)
	Shapes.box(m, Vector4(-28.2, -25.0, 11.0, 14.6), Vector2(-10.0, 10.0), Palette.IRON)


## The arches over the wheels, in the winner's color.
static func _mudguards(m: Mesher) -> void:
	m.accent = 1.0
	for x in WHEEL_XS:
		for side: float in [-1.0, 1.0]:
			var deep := Vector2(8.6, 14.0) if side > 0.0 else Vector2(-14.0, -8.6)
			Wheels.mudguard(m, Vector2(x, AXLE_Y), Vector2(8.6, 10.8), deep, Palette.ORANGE.darkened(0.12))
	m.accent = 0.0


## The tall blue cabin with rounded upper corners.
static func _cabin(m: Mesher) -> void:
	m.prism([Vector2(-15.6, 25.8), Vector2(5.4, 25.8), Vector2(5.4, 39.4), Vector2(3.6, 42.0), Vector2(-13.8, 42.0),
		Vector2(-15.6, 39.4)], Vector3(-8.2, 8.2, 1.3), Palette.BLUE, true)


## The wide roof in the winner's color, a little curved.
static func _roof(m: Mesher) -> void:
	m.accent = 1.0
	m.prism([Vector2(-17.6, 41.2), Vector2(7.6, 41.2), Vector2(9.0, 43.0), Vector2(6.0, 45.2), Vector2(-1.0, 46.0),
		Vector2(-9.0, 46.0), Vector2(-16.0, 45.2), Vector2(-19.0, 43.0)], Vector3(-10.5, 10.5, 1.4), Palette.RED, true)
	m.accent = 0.0


## A strapped suitcase on the roof.
static func _suitcase(m: Mesher) -> void:
	m.accent = 1.12
	m.prism([Vector2(-12.6, 45.6), Vector2(1.6, 45.6), Vector2(1.6, 51.6), Vector2(0.4, 52.8), Vector2(-11.4, 52.8),
		Vector2(-12.6, 51.6)], Vector3(-5.6, 5.6, 1.0), Palette.BROWN, true)
	m.accent = 0.0
	for x: float in [-9.4, -1.6]:
		Shapes.box(m, Vector4(x - 0.8, x + 0.8, 45.6, 53.1), Vector2(-5.9, 5.9), Palette.HONEY)
	m.rod([Vector3(-8.0, 52.8, 0), Vector3(-7.0, 55.0, 0), Vector3(-4.0, 55.0, 0), Vector3(-3.0, 52.8, 0)], 0.8,
		Palette.HONEY, 5)


## A sky window in a cream frame on both sides, with a white glint, and the panes at the front and back.
static func _windows(m: Mesher) -> void:
	_both_sides(m, [Vector2(-13.2, 28.2), Vector2(3.0, 28.2), Vector2(3.0, 37.6), Vector2(1.2, 39.6),
		Vector2(-11.4, 39.6), Vector2(-13.2, 37.6)], Vector3(8.0, 9.0, 0.35), Palette.CREAM)
	_both_sides(m, [Vector2(-11.8, 29.6), Vector2(1.6, 29.6), Vector2(1.6, 37.0), Vector2(0.4, 38.2),
		Vector2(-10.6, 38.2), Vector2(-11.8, 37.0)], Vector3(8.8, 9.4, 0.25), SKY)
	_both_sides(m, [Vector2(-10.4, 31.2), Vector2(-8.8, 31.2), Vector2(-4.8, 37.0), Vector2(-6.4, 37.0)],
		Vector3(9.2, 9.55, 0.0), Color.WHITE)
	_both_sides(m, _rect(-2.9, -1.7, 29.4, 38.4), Vector3(9.2, 9.9, 0.3), Palette.CREAM)
	for end: float in [-1.0, 1.0]:
		var x := 5.4 if end > 0.0 else -15.6
		m.place = Transform3D(Basis(Vector3.UP, end * PI / 2.0), Vector3(x, 0, 0))
		Shapes.relief(m, Vector4(-6.0, 6.0, 29.4, 38.4), Vector2(-0.3, 0.6), SKY)
	m.place = Transform3D.IDENTITY


## A slate door with a raised panel and a round knob on both sides.
static func _doors(m: Mesher) -> void:
	_both_sides(m, [Vector2(-4.6, 13.0), Vector2(6.2, 13.0), Vector2(6.2, 23.8), Vector2(4.4, 25.6),
		Vector2(-2.8, 25.6), Vector2(-4.6, 23.8)], Vector3(8.8, 10.1, 0.4), Palette.SLATE.lightened(0.08))
	_both_sides(m, _rect(-2.8, 4.4, 14.6, 20.4), Vector3(9.9, 10.5, 0.3), Palette.SLATE.lightened(0.22))
	_both_sides(m, Mesher.ring_points(Vector2(2.8, 22.8), 1.6, 8), Vector3(10.0, 11.4, 0.4), Palette.HONEY)


## The orange nose with its air slots, the cap on top, the grille and the front bumper.
static func _bonnet(m: Mesher) -> void:
	m.prism([Vector2(10.6, 12.4), Vector2(26.4, 12.4), Vector2(26.4, 23.4), Vector2(25.0, 26.2), Vector2(22.0, 27.6),
		Vector2(10.6, 27.6)], Vector3(-7.2, 7.2, 2.0), Palette.ORANGE, true)
	for i in 3:
		var x := 12.6 + 2.6 * i
		_both_sides(m, _rect(x, x + 1.2, 20.6, 25.0), Vector3(7.0, 7.6, 0.3), Palette.ORANGE.darkened(0.35))
	for z: float in [-3.6, -1.2, 1.2, 3.6]:
		m.rod([Vector3(26.6, 15.4, z), Vector3(26.6, 23.0, z)], 0.6, Palette.HONEY, 5)
	Shapes.ball(m, Vector3(20.0, 28.4, 0), 1.6, Palette.HONEY)
	Shapes.box(m, Vector4(25.4, 28.4, 10.4, 14.0), Vector2(-10.0, 10.0), Palette.IRON)


## A stretch of road across the stand, with a cream dashed line along its near and far edge.
static func _road(m: Mesher) -> void:
	var line := PackedVector2Array()
	var half := asin(ROAD_HALF / ROAD_R)
	for end: float in [0.0, PI]:
		for i in 7:
			line.append(Vector2.from_angle(end + lerpf(-half, half, i / 6.0)) * ROAD_R)
	m.place = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
	m.prism(line, Vector3(0.2, 1.9, 0.5), ROAD)
	for x: float in [-12.0, -4.0, 4.0, 12.0]:
		for y: float in [-14.9, 14.9]:
			Shapes.relief(m, Vector4(x - 2.4, x + 2.4, y - 0.6, y + 0.6), Vector2(1.6, 2.25), Palette.CREAM)
	m.place = Transform3D.IDENTITY


## The stand with its grass and a few daisies beside the road.
static func _base(m: Mesher) -> void:
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	for at: Vector2 in [Vector2(-8.0, 19.4), Vector2(9.0, 19.0), Vector2(5.0, -19.2)]:
		Props.daisy(m, at)


## A flat carving on the near side (+z) and the same one on the far side, at the same x and y. deep is as the near
## side's prism takes it. The far one is turned, not mirrored, which would turn its faces inside out.
static func _both_sides(m: Mesher, line: PackedVector2Array, deep: Vector3, color: Color) -> void:
	m.prism(line, deep, color)
	var turned := PackedVector2Array()
	for point in line:
		turned.append(Vector2(-point.x, point.y))
	m.place = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	m.prism(turned, deep, color)
	m.place = Transform3D.IDENTITY


static func _rect(left: float, right: float, low: float, high: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(left, low), Vector2(right, low), Vector2(right, high), Vector2(left, high)])
