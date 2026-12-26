## The builder of the finished robot, a carved wind-up toy robot on a little plinth: camera lenses for eyes, a wide smile, a
## dial and three lamps on its chest, a flag in its claw and a key in its back. tools/build_model.gd saves what build()
## gives as data/shape/models/robot.res, which is what the game loads; this file is not in the app.
## The puzzle's picture is drawn around x = 41, so that the arm with the flag does not reach far off the stand; the
## front is +z and y = 0 is the top of the round base. Every part sits where its piece lies, so that it swells out of it.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Props := preload("res://tools/models/kit/props.gd")

## The puzzle's own colors that the palette lacks.
const ARM := Color("#D64545")
const SKY := Color("#85C1E9")
const SILVER := Color("#9FB8CE")
const DARK := Color("#2B2F38")
const MOUTH := Color("#8E2F3F")
const TONGUE := Color("#FF7A8C")
const CHEEK := Color("#FF8FA3")
## A lens's metals, glass and shine. The metals are neutral, so that only the glass is blue.
const METAL := Color("#D3D7DE")
const STEEL := Color("#454956")
const BLADE := Color("#8A8E99")
const BLADE_DARK := Color("#5F626D")
const GLASS := Color("#2B2C86")
const SHINE := Color("#7560E0")

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {BODY, HEAD, EYE_LEFT, EYE_RIGHT, ARM_LEFT, ARM_RIGHT, LEG_LEFT, LEG_RIGHT, BASE, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"body": Vector3(-1.1, 30, 0), "head": Vector3(-1.1, 50, 0),
	"eye left": Vector3(-8, 51.7, 10), "eye right": Vector3(5.8, 51.7, 10), "arm left": Vector3(-18.4, 28, 0),
	"arm right": Vector3(20, 32, 0), "leg left": Vector3(-7.3, 13.5, 0), "leg right": Vector3(5.8, 13.5, 0),
	"base": Vector3(-1.1, 5, 0), "extra": Vector3(0, -1.5, 0)}
## Each piece's back and how thick it gets, about as deep as its part.
const BACK_THICK: Array[Vector2] = [Vector2(-8.5, 17), Vector2(-8, 16), Vector2(7, 3.5), Vector2(7, 3.5),
	Vector2(-3.6, 7.2), Vector2(-3.2, 6.4), Vector2(-5, 10), Vector2(-5, 10), Vector2(-11, 23), Vector2.ZERO]

## Where the reveal's stand holds the robot, and the stand's top edge there: left of the picture's middle, so that
## the round base clears the end card on the narrowest screen.
const PIVOT := Vector3(-3.0, 2.6, 0.0)
const GROUND := -31.0
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy, and its height.
const REACH := 36.0
const HEIGHT := 76.0
## The light in the chest lamps and in the eyes, by day and at dusk.
const WINDOW_DAY := 0.35
const WINDOW_DUSK := 1.0
const EYE_DAY := 0.15
const EYE_DUSK := 0.6

## The model is this much of the puzzle's size, around this x of the picture and above its foot at this y.
const SIZE := 1.08
const MIDDLE_X := 41.0
const FOOT_Y := 70.0
## Where the plinth's lower edge stands: in the grass, not floating on it.
const FOOT_UP := 0.5
## The eyes' middles in the picture, each lens's radius in model units and how much further out it stands than the
## head's face, at this z. The two differ a little, as a toy camera's do.
const EYES: Array[Vector2] = [Vector2(33.6, 21.6), Vector2(46.4, 21.6)]
const LENS_RADII: Array[float] = [6.3, 6.8]
const LENS_OUT: Array[float] = [0.0, 0.9]
const HEAD_FRONT := 8.0
## Each lens turns this far toward the middle.
const LENS_TURN_RAD := 0.16
const NOTCHES := 14
const BLADES := 6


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
	# Nothing turns: what only a trophy has would be tucked inside the body.
	out.hub = Vector3(0, 30, 0)
	out.window_day = WINDOW_DAY
	out.window_dusk = WINDOW_DUSK
	out.cloth_day = EYE_DAY
	out.cloth_dusk = EYE_DUSK
	return out


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	m.part = BASE
	_plinth(m)
	for side: int in 2:
		m.part = LEG_LEFT + side
		_leg(m, side)
	m.part = BODY
	_body(m)
	_chest(m)
	_key(m)
	m.part = HEAD
	_head(m)
	_face(m)
	for side: int in 2:
		m.part = EYE_LEFT + side
		_eye(m, side)
	m.part = ARM_LEFT
	_arm_left(m)
	m.part = ARM_RIGHT
	_arm_right(m)
	m.part = EXTRA
	Stand.ring_and_grass(m)
	for side: float in [-1.0, 1.0]:
		Props.daisy(m, Vector2(16.5 * side, 11.0))
		Props.daisy(m, Vector2(18.5 * side, 4.0))
	return m.arrays(_shade)


## The baked soft shade: darker at the feet of the plinth and the legs, under the head and at the body's foot.
static func _shade(at: Vector3, _normal: Vector3, of: int) -> float:
	match of:
		BASE:
			return lerpf(0.78, 1.0, smoothstep(0.5, 6.0, at.y))
		LEG_LEFT, LEG_RIGHT:
			return lerpf(1.0, 0.76, smoothstep(14.0, 20.0, at.y))
		BODY:
			return lerpf(0.82, 1.0, smoothstep(20.0, 28.0, at.y))
		HEAD:
			return lerpf(0.86, 1.0, smoothstep(43.0, 48.0, at.y))
	return 1.0


## A point of the flat picture on the model.
static func _p(x: float, y: float) -> Vector2:
	return Vector2((x - MIDDLE_X) * SIZE, (FOOT_Y - y) * SIZE + FOOT_UP)


## A carved block between two corners of the picture; deep is (back, front, chamfer).
static func _box(m: Mesher, from: Vector2, to: Vector2, deep: Vector3, color: Color) -> void:
	var a := _p(from.x, from.y)
	var b := _p(to.x, to.y)
	m.prism([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)], deep, color, true)


## A round bolt head on a front face at z.
static func _bolt(m: Mesher, at: Vector2, z: float) -> void:
	m.prism(Mesher.ring_points(_p(at.x, at.y), 1.1, 6), Vector3(z - 0.3, z + 0.8, 0.4), SILVER)


static func _plinth(m: Mesher) -> void:
	m.prism([_p(28, 62), _p(52, 62), _p(49.5, 70.3), _p(30.5, 70.3)], Vector3(-11, 12, 1.4), Palette.BROWN, true)
	m.accent = 1.0
	m.prism([_p(27.2, 61.8), _p(52.8, 61.8), _p(52.3, 64), _p(27.7, 64)], Vector3(-11.8, 12.8, 0.7), Palette.HONEY,
		true)
	m.accent = 0.0
	for x: float in [33.5, 46.5]:
		_bolt(m, Vector2(x, 67), 12.0)


## One leg with a knee band and a broad iron shoe; side 0 is the left.
static func _leg(m: Mesher, side: int) -> void:
	var x := 34.3 if side == 0 else 46.3
	var color := Palette.GREEN if side == 0 else SKY
	_box(m, Vector2(x - 4.6, 51.5), Vector2(x + 4.6, 62), Vector3(-5, 5, 1.2), color)
	_box(m, Vector2(x - 5.0, 56), Vector2(x + 5.0, 57.8), Vector3(-5.4, 5.4, 0.5), color.darkened(0.22))
	_box(m, Vector2(x - 5.6, 59.4), Vector2(x + 5.6, 62.3), Vector3(-5.8, 8.0, 1.0), Palette.IRON.lightened(0.15))


static func _body(m: Mesher) -> void:
	_box(m, Vector2(28, 33), Vector2(52, 52.5), Vector3(-8.5, 8.5, 2.0), Palette.BLUE)
	_box(m, Vector2(34, 31), Vector2(46, 33.6), Vector3(-4.5, 4.5, 0.6), SILVER)
	_box(m, Vector2(28.4, 50.6), Vector2(51.6, 52.8), Vector3(-9.0, 9.0, 0.6), Palette.BLUE.darkened(0.25))
	for x: float in [30.2, 49.8]:
		for y: float in [35.5, 48.5]:
			_bolt(m, Vector2(x, y), 8.4)
			m.prism(Mesher.ring_points(_p(x, y), 1.1, 6), Vector3(-9.3, -8.2, 0.4), SILVER, true)


## A framed plate with a round dial and three lamps.
static func _chest(m: Mesher) -> void:
	_box(m, Vector2(31.6, 35.2), Vector2(48.4, 50), Vector3(8.0, 9.0, 0.5), Palette.BLUE.darkened(0.3))
	_box(m, Vector2(32.6, 36.2), Vector2(47.4, 49), Vector3(8.4, 9.6, 0.5), SILVER)
	var dial := _p(40.0, 40.8)
	m.prism(Mesher.ring_points(dial, 4.8, 14), Vector3(9.2, 10.4, 0.5), Palette.CREAM)
	m.bar(dial, dial + Vector2(2.6, 2.4), 0.9, Vector3(10.2, 11.0, 0.2), ARM)
	m.prism(Mesher.ring_points(dial, 0.9, 6), Vector3(10.2, 11.4, 0.3), DARK)
	var lamps: Array[Color] = [ARM, Palette.YELLOW, Palette.GREEN]
	for i in 3:
		m.glow = 1.0
		m.prism(Mesher.ring_points(_p(35.5 + i * 4.5, 46.8), 1.9, 8), Vector3(9.4, 11.0, 0.7), lamps[i])
		m.glow = 0.0


## The wind-up key in the back: a shaft with two round bows.
static func _key(m: Mesher) -> void:
	var y := _p(40.0, 42.0).y
	var x := _p(40.0, 42.0).x
	m.rod([Vector3(x, y, -8.0), Vector3(x, y, -13.0)], 1.3, SILVER, 8)
	for side: float in [-1.0, 1.0]:
		var bow := PackedVector3Array()
		for i in 9:
			var a := TAU * i / 8.0
			bow.append(Vector3(x + side * (4.0 + cos(a) * 3.2), y + sin(a) * 3.8, -13.0))
		m.rod(bow, 1.0, Palette.YELLOW, 6)


## The purple piece, with a silver ear on each side and an aerial with a knob in the winner's color.
static func _head(m: Mesher) -> void:
	_box(m, Vector2(27, 16.2), Vector2(53, 32.6), Vector3(-8, 8, 2.4), Palette.PURPLE)
	var top := _p(40.0, 16.2)
	m.rod([Vector3(top.x, top.y - 0.5, 0), Vector3(top.x, top.y + 2.0, 0)], 0.9, SILVER, 6)
	m.accent = 1.12
	m.lathe([Vector2(0.0, 1.4), Vector2(2.1, 2.1), Vector2(2.9, 3.8), Vector2(2.1, 5.5), Vector2(0.0, 6.2)].map(
		func(p: Vector2) -> Vector2: return p + Vector2(0, top.y)), [ARM], 8, true)
	m.accent = 0.0
	for side: float in [-1.0, 1.0]:
		_box(m, Vector2(40 + side * 12.6, 21), Vector2(40 + side * 15.4, 27.5), Vector3(-3, 3, 0.8), SILVER)
		_box(m, Vector2(40 + side * 15.0, 22.8), Vector2(40 + side * 16.6, 25.7), Vector3(-1.8, 1.8, 0.4),
			Palette.ORANGE)
	for y: float in [21.0, 24.4, 27.8]:
		_box(m, Vector2(33, y - 0.7), Vector2(47, y + 0.7), Vector3(-8.7, -7.8, 0.3), Palette.PURPLE.darkened(0.3))


## A wide open smile with a row of teeth and a tongue, and a rosy cheek under each eye.
static func _face(m: Mesher) -> void:
	var lips: PackedVector2Array = [_p(33.8, 27.8), _p(37.0, 29.0), _p(40, 29.3), _p(43.0, 29.0), _p(46.2, 27.8),
		_p(44.8, 30.8), _p(42.6, 32.2), _p(40, 32.5), _p(37.4, 32.2), _p(35.2, 30.8)]
	m.prism(lips, Vector3(7.8, 8.8, 0.3), MOUTH)
	m.prism([_p(36.0, 29.0), _p(40, 29.6), _p(44.0, 29.0), _p(43.5, 30.3), _p(40, 30.7), _p(36.5, 30.3)],
		Vector3(8.4, 9.1, 0.15), Color.WHITE)
	m.prism([_p(37.8, 32.0), _p(38.8, 31.2), _p(41.2, 31.2), _p(42.2, 32.0), _p(40, 32.3)],
		Vector3(8.4, 9.0, 0.15), TONGUE)
	for x: float in [30.4, 49.6]:
		m.prism(Mesher.ring_points(_p(x, 30.0), 1.9, 10), Vector3(7.8, 8.6, 0.4), CHEEK)


## A yellow piece: a toy camera's lens, a stepped barrel that stands out of the head and looks a little to the middle.
## From the head outward: a silver flange with notches, a dark step, the piece's thin yellow ring, the aperture's blades
## and deep glass with a violet shine. side 0 is the left; the right one is a little larger and further out. All of it
## is marked as the face, so that a prize keeps it.
static func _eye(m: Mesher, side: int) -> void:
	var was := m.place
	var at := _p(EYES[side].x, EYES[side].y)
	var turn := LENS_TURN_RAD if side == 0 else -LENS_TURN_RAD
	m.place = was * Transform3D(Basis(Vector3.UP, turn), Vector3(at.x, at.y, HEAD_FRONT + LENS_OUT[side]))
	m.face = true
	var r := LENS_RADII[side]
	_disc(m, r, Vector2(-1.0 - LENS_OUT[side], 1.6), METAL)
	for i in NOTCHES:
		var way := Vector2.from_angle(TAU * (i + 0.5) / NOTCHES)
		m.bar(way * r * 0.82, way * r * 0.99, r * 0.11, Vector3(1.2, 2.1, 0.15), DARK)
	_disc(m, r * 0.81, Vector2(1.0, 3.8), STEEL)
	_disc(m, r * 0.74, Vector2(3.0, 4.4), METAL)
	m.glow = 0.5
	_disc(m, r * 0.68, Vector2(3.6, 5.2), Palette.YELLOW)
	m.glow = 0.0
	_aperture(m, r * 0.57)
	m.face = false
	m.place = was


static func _disc(m: Mesher, radius: float, deep: Vector2, color: Color) -> void:
	m.prism(Mesher.ring_points(Vector2.ZERO, radius, 16), Vector3(deep.x, deep.y, 0.5), color)


## Blades that overlap in a swirl round a six-cornered opening, the glass in it, a shine low and one highlight high.
static func _aperture(m: Mesher, r: float) -> void:
	_disc(m, r, Vector2(4.6, 5.5), BLADE_DARK)
	var open := Mesher.ring_points(Vector2.ZERO, r * 0.76, BLADES)
	var rim := Mesher.ring_points(Vector2.ZERO, r * 0.99, BLADES, TAU / BLADES * 1.4)
	for i in BLADES:
		var next := (i + 1) % BLADES
		m.prism([open[i], rim[posmod(i - 1, BLADES)], rim[i], open[next]], Vector3(5.2, 6.0, 0.0),
			BLADE if i % 2 == 0 else BLADE_DARK)
	m.prism(open, Vector3(5.4, 6.3, 0.0), GLASS)
	var shine := PackedVector2Array()
	for i in 5:
		shine.append(Vector2.from_angle(PI * (1.0 + i * 0.125)) * r * 0.62)
	for i in 3:
		shine.append(Vector2.from_angle(PI * (1.43 - i * 0.2)) * r * 0.22)
	m.glow = 0.4
	m.prism(shine, Vector3(6.0, 6.6, 0.0), SHINE)
	m.glow = 0.0
	m.prism(Mesher.ring_points(Vector2(0.24, 0.26) * r, r * 0.19, 8), Vector3(6.2, 7.0, 0.2), Color.WHITE)
	m.prism(Mesher.ring_points(Vector2(-0.05, -0.34) * r, r * 0.07, 6), Vector3(6.4, 6.9, 0.0), Color.WHITE)


## The red piece hanging at the left, with a shoulder and a claw.
static func _arm_left(m: Mesher) -> void:
	_box(m, Vector2(20.5, 36), Vector2(27, 51), Vector3(-3.6, 3.6, 1.2), ARM)
	_box(m, Vector2(20.2, 46.5), Vector2(27.3, 48.5), Vector3(-3.9, 3.9, 0.5), ARM.darkened(0.22))
	_box(m, Vector2(25, 37), Vector2(29, 42), Vector3(-2.8, 2.8, 0.5), SILVER)
	_claw(m, _p(23.7, 52.6), -PI / 2.0)


## The orange piece held out to the right, with a flag in the winner's color in its claw.
static func _arm_right(m: Mesher) -> void:
	_box(m, Vector2(50.8, 41), Vector2(63, 47), Vector3(-3.2, 3.2, 1.2), Palette.ORANGE)
	_box(m, Vector2(51, 40), Vector2(54.5, 48), Vector3(-3.8, 3.8, 0.6), SILVER)
	var hand := _p(64.6, 44.0)
	_claw(m, hand, 0.0)
	var pole := hand.x + 0.8
	m.rod([Vector3(pole, hand.y - 6.0, 0), Vector3(pole, hand.y + 19.0, 0)], 0.8, Palette.BROWN, 6)
	var was := m.place
	m.place = Transform3D(Basis.IDENTITY, Vector3(pole, hand.y + 20.0, 0))
	m.lathe([Vector2(0.0, -1.5), Vector2(1.5, 0.0), Vector2(0.0, 1.5)], [Palette.YELLOW], 8, true)
	m.place = was
	m.accent = 1.0
	m.prism([Vector2(pole, hand.y + 19.0), Vector2(pole - 5.8, hand.y + 18.6), Vector2(pole - 5.8, hand.y + 8.2),
		Vector2(pole, hand.y + 9.0)], Vector3(-0.8, 0.8, 0.3), ARM, true)
	m.accent = 1.12
	m.prism([Vector2(pole - 5.7, hand.y + 18.6), Vector2(pole - 13.0, hand.y + 14.4),
		Vector2(pole - 5.7, hand.y + 8.2)], Vector3(-0.3, 1.1, 0.3), ARM, true)
	m.accent = 0.0


## A two-finger grabber that opens toward the angle way.
static func _claw(m: Mesher, at: Vector2, way: float) -> void:
	m.prism(Mesher.ring_points(at, 3.4, 10), Vector3(-2.6, 2.6, 0.8), SILVER, true)
	for turn: float in [-0.75, 0.75]:
		var mid := at + Vector2.from_angle(way + turn) * 4.2
		var tip := mid + Vector2.from_angle(way - turn * 0.3) * 2.6
		m.bar(at, mid, 1.9, Vector3(-1.6, 1.6, 0.4), Palette.IRON.lightened(0.2))
		m.bar(mid, tip, 1.6, Vector3(-1.4, 1.4, 0.4), Palette.IRON.lightened(0.2))
