## The builder of the finished tractor, a carved farm tractor with huge lugged wheels, a glazed cab and a lamp on the
## roof, on a patch of field. tools/build_model.gd saves what build() gives as data/shape/models/tractor.res, which is
## what the game loads; this file is not in the app. The tractor faces -x, as in the puzzle, its near side is +z, and
## y = 0 is the top of the round base. One unit of the puzzle is SCALE units here, so that the parts lie as the pieces.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")
const Props := preload("res://tools/models/kit/props.gd")
const Wheels := preload("res://tools/models/car/wheels.gd")

const SKY := Color("#85C1E9")

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {GRILLE, BONNET, CHASSIS, EXHAUST, CAB, WINDOW, ROOF, FENDER, WHEEL_FRONT, WHEEL_REAR, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"grille": Vector3(-25.2, 22.6, 0), "bonnet": Vector3(-10.8, 22.6, 0),
	"chassis": Vector3(-2.4, 13.6, 0), "exhaust": Vector3(-3.6, 37.6, 3), "cab": Vector3(9.6, 37.0, 0),
	"front window": Vector3(9.6, 38.8, 9), "roof": Vector3(9.6, 50.8, 0), "fender": Vector3(18, 28.0, 12),
	"front wheel": Vector3(-19.2, 10, 11), "rear wheel": Vector3(18, 13.6, 12), "extra": Vector3(0, -1.5, 0)}
const BACK_THICK: Array[Vector2] = [Vector2(0, 7.4), Vector2(-7, 14), Vector2(-7, 13), Vector2(-1, 8),
	Vector2(-7, 15), Vector2(8, 2), Vector2(-7, 14), Vector2(9, 4), Vector2(9, 4), Vector2(9, 5), Vector2.ZERO]

## The wheels' middles (x, height), radius over the lugs, width, distance from the middle and number of lugs.
const FRONT_AT := Vector2(-19.2, 10.0)
const FRONT_R := 8.4
const FRONT_WIDE := 5.2
const FRONT_Z := 10.6
const FRONT_LUGS := 9
const REAR_AT := Vector2(18.0, 13.6)
const REAR_R := 12.0
const REAR_WIDE := 6.4
const REAR_Z := 12.0
const REAR_LUGS := 12
## How far a lug stands out of its tyre.
const LUG_OUT := 1.2

## Left of the middle: the tractor's wide picture leaves little room beside the end card, so the toy stands over to the
## left, in the middle of the open field.
const PIVOT := Vector3(-16.5, -5.0, 0.0)
## Higher than the car's: the wide field and wheels would otherwise leave a phone's picture at the bottom as they swell.
const GROUND := -17.5
const BASE_HEIGHT := 4.6
## The round stand of the other models, made this much wider to reach under both ends of the tractor. No deeper: a
## deeper one would sink into the board while the stand tips up.
const STAND_WIDENING := 1.3
## The stand's middle: toward the back, where the big wheels and their fenders reach further than the nose does.
const STAND_X := 2.0
## The top of the grass on the kit's stand, and on this one, where it meets the lowest lugs.
const KIT_GRASS_TOP := 0.5
const GRASS_TOP := 1.65
## Half the width of the box around the toy, and its height.
const REACH := 36.0
const HEIGHT := 66.0
## The light in the lamps, and the fainter one, by day and at dusk.
const LAMP_DAY := 0.35
const LAMP_DUSK := 1.0
const FAINT_DAY := 0.15
const FAINT_DUSK := 0.8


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
	out.hub = PARTS["cab"]
	out.window_day = LAMP_DAY
	out.window_dusk = LAMP_DUSK
	out.cloth_day = FAINT_DAY
	out.cloth_dusk = FAINT_DUSK
	return out


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	m.part = GRILLE
	_grille(m)
	m.part = BONNET
	_bonnet(m)
	m.part = CHASSIS
	_chassis(m)
	m.part = EXHAUST
	_exhaust(m)
	m.part = CAB
	_cab(m)
	m.part = WINDOW
	_windows(m)
	m.part = ROOF
	_roof(m)
	m.part = FENDER
	_fenders(m)
	for side: float in [-1.0, 1.0]:
		m.part = WHEEL_FRONT
		_wheel(m, Vector3(FRONT_AT.x, FRONT_AT.y, side * FRONT_Z), Vector3(FRONT_R, FRONT_WIDE, FRONT_LUGS),
			Palette.BROWN)
		m.part = WHEEL_REAR
		_wheel(m, Vector3(REAR_AT.x, REAR_AT.y, side * REAR_Z), Vector3(REAR_R, REAR_WIDE, REAR_LUGS), Palette.SLATE)
	m.part = EXTRA
	_base(m)
	return m.arrays(_shade)


## The baked soft shade: darker low on the body and under the roof.
static func _shade(at: Vector3, _normal: Vector3, of: int) -> float:
	match of:
		GRILLE, BONNET:
			return lerpf(0.8, 1.0, smoothstep(16.0, 23.0, at.y))
		CAB:
			if at.y < 49.0:
				return lerpf(1.0, 0.8, smoothstep(44.0, 48.0, at.y))
	return 1.0


## The sand nose with dark slats, a round lamp on each side and the front weight.
static func _grille(m: Mesher) -> void:
	m.prism([Vector2(-30.0, 16.0), Vector2(-20.4, 16.0), Vector2(-20.4, 28.6), Vector2(-27.0, 28.6),
		Vector2(-30.0, 25.8)], Vector3(-7.4, 7.4, 1.6), Palette.SAND, true)
	for y: float in [18.0, 20.6, 23.2]:
		Shapes.box(m, Vector4(-30.7, -29.4, y, y + 1.3), Vector2(-4.8, 4.8), Palette.IRON)
	for side: float in [-1.0, 1.0]:
		Wheels.lamp(m, Vector3(-25.2, 23.6, side * 7.8), 2.9, Palette.CREAM)
	Shapes.box(m, Vector4(-31.6, -27.4, 13.0, 16.6), Vector2(-6.0, 6.0), Palette.IRON)


## The long red bonnet with its rounded front edge, a cream stripe, air slots and a filler cap.
static func _bonnet(m: Mesher) -> void:
	m.prism([Vector2(-21.0, 16.0), Vector2(1.2, 16.0), Vector2(1.2, 29.0), Vector2(-18.4, 29.0),
		Vector2(-21.0, 26.8)], Vector3(-6.6, 6.6, 1.8), Palette.RED, true)
	for side: float in [-1.0, 1.0]:
		var deep := Vector2(minf(side * 6.4, side * 7.0), maxf(side * 6.4, side * 7.0))
		Shapes.box(m, Vector4(-19.4, -0.6, 25.0, 26.4), deep, Palette.CREAM)
		for i in 3:
			var x := -12.6 + 3.0 * i
			Shapes.box(m, Vector4(x, x + 1.4, 18.6, 23.4), deep, Palette.RED.darkened(0.4))
	Shapes.ball(m, Vector3(-15.0, 29.6, 0), 1.6, Palette.HONEY)


## The yellow frame with its bolts, the engine block, both axles and the hitch at the back.
static func _chassis(m: Mesher) -> void:
	Shapes.box(m, Vector4(-13.2, 7.2, 9.4, 17.2), Vector2(-7.4, 7.4), Palette.YELLOW)
	Shapes.box(m, Vector4(-27.0, -12.0, 12.6, 16.6), Vector2(-4.6, 4.6), Palette.IRON)
	for x: float in [-9.6, 3.6]:
		for side: float in [-1.0, 1.0]:
			Shapes.ball(m, Vector3(x, 13.4, side * 7.4), 1.1, Palette.HONEY)
	for axle: Vector3 in [Vector3(FRONT_AT.x, FRONT_AT.y, FRONT_Z), Vector3(REAR_AT.x, REAR_AT.y, REAR_Z)]:
		Shapes.box(m, Vector4(axle.x - 1.4, axle.x + 1.4, axle.y - 1.4, axle.y + 1.4), Vector2(-axle.z, axle.z),
			Palette.IRON)
	Shapes.box(m, Vector4(6.0, 26.0, 9.6, 12.4), Vector2(-3.0, 3.0), Palette.IRON)


## The green pipe with a wider top and a dark mouth.
static func _exhaust(m: Mesher) -> void:
	m.place = Transform3D(Basis.IDENTITY, Vector3(-3.8, 0, 3.0))
	m.lathe([Vector2(2.1, 28.0), Vector2(2.1, 45.0), Vector2(3.1, 46.0), Vector2(3.1, 49.0), Vector2(2.0, 49.4),
		Vector2(0.0, 48.6)], [Palette.GREEN, Palette.GREEN, Palette.GREEN.lightened(0.15),
		Palette.GREEN.lightened(0.3), Palette.IRON], 10, true)
	m.lathe([Vector2(2.8, 28.4), Vector2(2.8, 30.2), Vector2(2.1, 30.4)], [Palette.IRON], 10, true)
	m.place = Transform3D.IDENTITY


## The blue cab, its lower part behind the bonnet and a handle under each window.
static func _cab(m: Mesher) -> void:
	m.prism([Vector2(-0.6, 25.6), Vector2(19.8, 25.6), Vector2(19.8, 46.6), Vector2(18.0, 48.6), Vector2(1.2, 48.6),
		Vector2(-0.6, 46.6)], Vector3(-8.2, 8.2, 1.4), Palette.BLUE, true)
	Shapes.box(m, Vector4(0.6, 18.0, 15.6, 26.4), Vector2(-6.4, 6.4), Palette.BLUE.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		var deep := Vector2(minf(side * 8.0, side * 9.0), maxf(side * 8.0, side * 9.0))
		Shapes.box(m, Vector4(2.6, 7.0, 28.2, 29.8), deep, Palette.HONEY)


## A sky window in a cream frame with a white glint on both sides, and the panes at the front and back.
static func _windows(m: Mesher) -> void:
	for turn: float in [0.0, PI]:
		# Turned about the cab's middle, not mirrored, which would turn the faces inside out.
		m.place = Transform3D(Basis(Vector3.UP, turn), Vector3(9.6 - 9.6 * cos(turn), 0, 0))
		m.prism([Vector2(2.0, 31.6), Vector2(17.2, 31.6), Vector2(17.2, 45.0), Vector2(15.6, 46.6),
			Vector2(3.6, 46.6), Vector2(2.0, 45.0)], Vector3(8.0, 9.1, 0.35), Palette.CREAM)
		Shapes.relief(m, Vector4(3.6, 15.6, 33.2, 45.0), Vector2(8.8, 9.6), SKY)
		m.prism([Vector2(5.0, 35.0), Vector2(6.8, 35.0), Vector2(11.4, 43.2), Vector2(9.6, 43.2)],
			Vector3(9.4, 9.8, 0.0), Color.WHITE)
	for end: float in [-1.0, 1.0]:
		m.place = Transform3D(Basis(Vector3.UP, end * PI / 2.0), Vector3(9.6 + 10.2 * end, 0, 0))
		Shapes.relief(m, Vector4(-6.0, 6.0, 32.4, 45.6), Vector2(-0.3, 0.5), Palette.CREAM)
		Shapes.relief(m, Vector4(-4.9, 4.9, 33.5, 44.5), Vector2(0.3, 0.9), SKY)
	m.place = Transform3D.IDENTITY


## The wide roof in the winner's color, with an orange edge under it and the glowing lamp on top.
static func _roof(m: Mesher) -> void:
	m.prism([Vector2(-3.0, 47.6), Vector2(22.2, 47.6), Vector2(22.2, 49.4), Vector2(-3.0, 49.4)],
		Vector3(-10.6, 10.6, 0.5), Palette.ORANGE.darkened(0.15), true)
	m.accent = 1.0
	m.prism([Vector2(-3.6, 49.0), Vector2(22.8, 49.0), Vector2(23.0, 50.8), Vector2(20.4, 53.0),
		Vector2(-1.2, 53.0), Vector2(-3.8, 50.8)], Vector3(-11.0, 11.0, 1.4), Palette.ORANGE, true)
	m.accent = 0.0
	m.place = Transform3D(Basis.IDENTITY, Vector3(9.6, 0, 0))
	m.lathe([Vector2(3.8, 52.8), Vector2(3.8, 53.8), Vector2(3.0, 53.8)], [Palette.IRON], 8, true)
	m.glow = 0.6
	m.lathe([Vector2(3.0, 53.8), Vector2(2.7, 56.4), Vector2(1.6, 57.8), Vector2(0.0, 58.2)],
		[Palette.YELLOW, Palette.YELLOW.lightened(0.15), Palette.WARM], 8, true)
	m.glow = 0.0
	m.place = Transform3D.IDENTITY


## A wide arch over each rear wheel, in the winner's color on a trophy.
static func _fenders(m: Mesher) -> void:
	m.accent = 1.12
	for side: float in [-1.0, 1.0]:
		var deep := Vector2(8.4, 16.0) if side > 0.0 else Vector2(-16.0, -8.4)
		Wheels.mudguard(m, REAR_AT, Vector2(13.0, 16.0), deep, Palette.PURPLE)
	m.accent = 0.0


## A kit wheel inside a ring of chunky lugs. size is (radius over the lugs, width, number of lugs).
static func _wheel(m: Mesher, at: Vector3, size: Vector3, color: Color) -> void:
	var r := size.x - LUG_OUT
	Wheels.wheel(m, at, r, size.y, color)
	# The tyre's own dark: lighter lugs made the wheel read as a gear.
	var lug := color.darkened(0.45)
	var count := int(size.z)
	for i in count:
		var way := TAU * i / count
		var line := PackedVector2Array()
		# A lug is wide where it leaves the tyre and narrower outside.
		for corner: Vector2 in [Vector2(r - 0.7, -0.37), Vector2(size.x, -0.27), Vector2(size.x, 0.27),
				Vector2(r - 0.7, 0.37)]:
			line.append(Vector2(at.x, at.y) + Vector2.from_angle(way + corner.y * TAU / count) * corner.x)
		m.prism(line, Vector3(at.z - size.y * 0.5, at.z + size.y * 0.5, 0.45), lug, false, true)


## The stand with its grass, two furrows of little cabbages and a daisy at each side. The round stand is stretched, set
## under the tractor's middle and made higher below the grass (its foot stays), so that all four wheels stand on it.
static func _base(m: Mesher) -> void:
	var tall := (GRASS_TOP + BASE_HEIGHT) / (KIT_GRASS_TOP + BASE_HEIGHT)
	m.place = Transform3D(Basis.from_scale(Vector3(STAND_WIDENING, tall, 1.0)),
		Vector3(STAND_X, BASE_HEIGHT * (tall - 1.0), 0))
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	# What grows on the grass goes up with it, unstretched.
	var raised := Transform3D(Basis.IDENTITY, Vector3.UP * (GRASS_TOP - KIT_GRASS_TOP))
	m.place = raised
	for z: float in [-17.4, 17.4]:
		m.prism([Vector2(-13.0, 0.4), Vector2(13.0, 0.4), Vector2(12.0, 1.9), Vector2(-12.0, 1.9)],
			Vector3(z - 2.4, z + 2.4, 0.7), Palette.TIMBER, true)
		for x: float in [-6.0, 6.0]:
			m.place = raised.translated(Vector3(x, 0, z))
			m.lathe([Vector2(1.3, 1.7), Vector2(2.4, 3.0), Vector2(1.5, 4.3), Vector2(0.0, 4.9)],
				[Palette.GREEN, Palette.GREEN.lightened(0.15), Palette.GREEN.lightened(0.35)], 7, true)
		m.place = raised
	for at: Vector2 in [Vector2(1.0, -9.0), Vector2(-9.0, 13.6)]:
		Props.daisy(m, at)
	m.place = Transform3D.IDENTITY
