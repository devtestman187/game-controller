## The builder of the finished sun of Shape Race: a carved, smiling sun in sunglasses and a bow tie, resting in a bank
## of clouds, its rays turning slowly. tools/build_model.gd saves what build() gives as data/shape/models/sun.res, which
## is what the game loads; this file is not in the app.
## One unit is one unit of the puzzle: the sun stands at x = 0, its front is +z, and y = 0 is the top of the round base.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")

const RAYS := Color("#E9762B")
const FACE := Color("#F2C200")
const CHEEK := Color("#F58A4B")
const LENS := Color("#37474F")
const FRAME := Color("#546E7A")
const SMILE := Color("#C0392B")
const TONGUE := Color("#FF7A8C")
const CLOUD := Color("#F7F5F2")
const CLOUD_SHADE := Color("#D6E6F2")

## The middle of the sun.
const MID := Vector2(0, 39.0)
## The puzzle's ray star is drawn this much larger around the face.
const STAR_SCALE := 1.34
## The puzzle's ray star; every second point is a tip.
const STAR: Array[Vector2] = [Vector2(0, -19), Vector2(5.36, -11.55), Vector2(17.68, -13.44), Vector2(12.93, -4.78),
	Vector2(25, 0), Vector2(12.93, 4.78), Vector2(17.68, 13.44), Vector2(5.36, 11.55), Vector2(0, 19),
	Vector2(-5.36, 11.55), Vector2(-17.68, 13.44), Vector2(-12.93, 4.78), Vector2(-25, 0), Vector2(-12.93, -4.78),
	Vector2(-17.68, -13.44), Vector2(-5.36, -11.55)]
## The clouds' puffs as (x, y, z, radius).
## The two high ones at the sides make the bank curl up around the sun.
const PUFFS: Array[Vector4] = [Vector4(0, 5, 0, 9.0), Vector4(-11, 6, 3, 8.6), Vector4(11, 6, 3, 8.6),
	Vector4(-20, 4.5, 0, 6.8), Vector4(20, 4.5, 0, 6.8), Vector4(-5, 3.5, 10, 6.0), Vector4(6, 3, 10.5, 5.4),
	Vector4(-15, 3, 9, 5.0), Vector4(16, 3, 9, 5.0), Vector4(-7, 6, -7, 8.0), Vector4(8, 6, -7, 8.0),
	Vector4(-24, 3, -2, 4.4), Vector4(24, 3, -2, 4.4), Vector4(-19.5, 10.5, -2, 4.6), Vector4(19.5, 10.5, -2, 4.6)]

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {RAY_STAR, DISK, GLASSES, GRIN, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"rays": Vector3(MID.x, MID.y, 0), "face": Vector3(MID.x, MID.y, 1),
	"sunglasses": Vector3(0, 44, 8), "smile": Vector3(0, 31, 8), "extra": Vector3(0, -1.5, 0)}
const BACK_THICK: Array[Vector2] = [Vector2(-4, 8), Vector2(-6, 13), Vector2(6, 4.5), Vector2(6, 4), Vector2.ZERO]

## Everything, the stand too, shrinks by this, or the turning rays reach over the picture's top.
const SIZE := 0.88
const PIVOT := Vector3(0.0, 2.6, 0.0)
## A little under the other models' -28: the sun is tall, and its top would touch the phone's edge.
const GROUND := -28.5
const BASE_HEIGHT := 4.6 * SIZE
## Half the width of the box around the toy, and its height.
const REACH := 32.0
const HEIGHT := 70.0
## The rays turn slowly on, as the house's sun does.
const SUN_DEG_PER_S := 20.0
const SUN_TURN_S := 18.0
## How much the rays and the face shine by themselves.
const SHINE := 0.6
const FAINT_DAY := 0.1
const FAINT_DUSK := 0.6


static func build() -> ModelData:
	var out := ModelData.new()
	out.arrays = _mesh_arrays()
	var corners: PackedInt32Array = out.arrays[Mesh.ARRAY_INDEX]
	out.triangles = int(corners.size() / 3.0)
	for id in PARTS:
		out.parts.append(id)
		out.middles.append(PARTS[id] * SIZE)
	out.back_thick = PackedVector2Array(BACK_THICK)
	out.pivot = PIVOT
	out.ground = GROUND
	out.base_height = BASE_HEIGHT
	out.bounds = AABB(Vector3(-REACH, -BASE_HEIGHT, -REACH), Vector3(REACH * 2.0, HEIGHT, REACH * 2.0))
	out.spin_parts = 1 << RAY_STAR
	out.hub = Vector3(MID.x, MID.y, 0) * SIZE
	out.axle = Vector3.BACK
	out.spin_deg_per_s = SUN_DEG_PER_S
	out.spin_turn_s = SUN_TURN_S
	out.cloth_day = FAINT_DAY
	out.cloth_dusk = FAINT_DUSK
	return out


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	m.glow = SHINE
	m.part = RAY_STAR
	_rays(m)
	m.part = DISK
	_face(m)
	_brows(m)
	m.glow = 0.0
	_bow(m)
	m.part = GLASSES
	_glasses(m)
	m.part = GRIN
	_smile(m)
	m.part = EXTRA
	_base(m)
	return _shrunk(m.arrays(_shade))


static func _shrunk(arrays: Array) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		points[i] *= SIZE
	arrays[Mesh.ARRAY_VERTEX] = points
	return arrays


## The baked soft shade: the face darker toward its foot, the clouds toward the grass, the grass under the clouds.
static func _shade(at: Vector3, normal: Vector3, of: int) -> float:
	match of:
		DISK:
			return lerpf(0.86, 1.0, smoothstep(MID.y - 17.0, MID.y - 4.0, at.y))
		EXTRA:
			if at.y > 0.6:
				return lerpf(0.84, 1.0, smoothstep(0.6, 9.0, at.y))
			if normal.y > 0.7 and at.y > 0.3:
				return lerpf(0.74, 1.0, smoothstep(12.0, 21.0, Vector2(at.x, at.z).length()))
	return 1.0


## The puzzle's star as a thick plate, with a carved ridge on each of its eight tips; every second ray takes the
## winner's color on a trophy.
static func _rays(m: Mesher) -> void:
	var line := PackedVector2Array()
	for p in STAR:
		line.append(MID + p * STAR_SCALE)
	m.prism(line, Vector3(-4.0, 1.0, 0.8), RAYS, true)
	var heart := Vector3(MID.x, MID.y, -2.0)
	for i in 8:
		var tip := line[i * 2]
		var a := line[posmod(i * 2 - 1, 16)]
		var b := line[i * 2 + 1]
		var top := Vector3(MID.x, MID.y, 0).lerp(Vector3(tip.x, tip.y, 0), 0.6) + Vector3(0, 0, 3.6)
		m.accent = 1.12 if i % 2 == 1 else 0.0
		var color := RAYS.lerp(FACE, 0.5 if i % 2 == 1 else 0.12)
		m.tri([Vector3(a.x, a.y, 1.0), Vector3(tip.x, tip.y, 1.0), top], heart, color)
		m.tri([Vector3(tip.x, tip.y, 1.0), Vector3(b.x, b.y, 1.0), top], heart, color)
	m.accent = 0.0


## A thick round face with two rosy cheeks.
static func _face(m: Mesher) -> void:
	m.place = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(MID.x, MID.y, 0))
	m.lathe([Vector2(0, -6.0), Vector2(15.0, -5.0), Vector2(16.8, -2.0), Vector2(16.8, 3.0), Vector2(15.2, 5.6),
		Vector2(11.0, 7.0), Vector2(0, 7.4)], [FACE, FACE, FACE.darkened(0.08), FACE.lightened(0.1), FACE, FACE],
		20, true, PI / 20.0)
	m.place = Transform3D.IDENTITY
	for side: float in [-1.0, 1.0]:
		m.prism(Mesher.ring_points(MID + Vector2(11.4 * side, -3.2), 2.9, 10), Vector3(6.0, 8.1, 0.6), CHEEK)


## Two raised, arched brows: a glad face.
static func _brows(m: Mesher) -> void:
	var color := RAYS.darkened(0.25)
	for side: float in [-1.0, 1.0]:
		var mid := MID + Vector2(6.4 * side, 12.7)
		m.bar(MID + Vector2(3.2 * side, 11.4), mid, 1.5, Vector3(5.0, 8.0, 0.4), color)
		m.bar(mid, MID + Vector2(9.6 * side, 11.4), 1.5, Vector3(5.0, 8.0, 0.4), color)


## A bow tie in the winner's color under the chin.
static func _bow(m: Mesher) -> void:
	var at := MID + Vector2(0, -19.0)
	m.accent = 1.0
	for side: float in [-1.0, 1.0]:
		m.prism([at, at + Vector2(8.4 * side, 4.4), at + Vector2(8.4 * side, -4.4)], Vector3(1.0, 9.6, 0.7),
			Palette.PINK, true)
	m.accent = 1.15
	m.prism(Mesher.ring_points(at, 2.4, 8), Vector3(1.0, 10.8, 0.6), Palette.PINK, true)
	m.accent = 0.0


## Sunglasses with thick frames in the winner's color, a glint on each lens, a bridge and two arms.
static func _glasses(m: Mesher) -> void:
	for side: float in [-1.0, 1.0]:
		var at := MID + Vector2(6.2 * side, 5.0)
		m.accent = 1.0
		m.prism(_lens(at, Vector2(6.0, 4.6)), Vector3(6.6, 9.6, 0.6), FRAME, true)
		m.bar(at + Vector2(5.4 * side, 2.0), at + Vector2(10.0 * side, 2.8), 1.6, Vector3(2.0, 8.4, 0.4), FRAME)
		m.accent = 0.0
		m.prism(_lens(at, Vector2(4.6, 3.3)), Vector3(8.0, 10.3, 0.4), LENS)
		m.bar(at + Vector2(-3.0, -0.2), at + Vector2(-0.6, 2.2), 1.4, Vector3(10.0, 10.8, 0.2), Color.WHITE)
	m.accent = 1.0
	m.bar(MID + Vector2(-1.6, 6.8), MID + Vector2(1.6, 6.8), 1.8, Vector3(7.0, 9.8, 0.4), FRAME)
	m.accent = 0.0


static func _lens(at: Vector2, half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(-half.x, half.y), at + Vector2(-half.x * 0.72, -half.y),
		at + Vector2(half.x * 0.72, -half.y), at + Vector2(half.x, half.y)])


## A wide open smile whose corners curl up, with a row of teeth and a tongue.
static func _smile(m: Mesher) -> void:
	m.prism([MID + Vector2(-9.6, -3.4), MID + Vector2(-5.0, -4.7), MID + Vector2(0, -5.1), MID + Vector2(5.0, -4.7),
		MID + Vector2(9.6, -3.4), MID + Vector2(7.8, -7.8), MID + Vector2(4.4, -10.9), MID + Vector2(0, -11.9),
		MID + Vector2(-4.4, -10.9), MID + Vector2(-7.8, -7.8)], Vector3(6.0, 9.2, 0.5), SMILE)
	m.prism([MID + Vector2(-6.6, -5.1), MID + Vector2(0, -5.7), MID + Vector2(6.6, -5.1), MID + Vector2(5.4, -7.0),
		MID + Vector2(-5.4, -7.0)], Vector3(8.6, 9.8, 0.3), Color.WHITE)
	m.prism([MID + Vector2(-3.8, -10.2), MID + Vector2(-2.0, -8.8), MID + Vector2(0, -9.4), MID + Vector2(2.0, -8.8),
		MID + Vector2(3.8, -10.2), MID + Vector2(0, -11.1)], Vector3(8.6, 9.6, 0.3), TONGUE)


## The stand with its grass and the bank of clouds the sun rests in.
static func _base(m: Mesher) -> void:
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	for puff in PUFFS:
		_puff(m, Vector3(puff.x, puff.y, puff.z), puff.w, CLOUD if puff.z > -5.0 else CLOUD_SHADE)


## A faceted cloud ball, cut flat above the grass.
static func _puff(m: Mesher, at: Vector3, r: float, color: Color) -> void:
	m.place = Transform3D(Basis.IDENTITY, at)
	var low := maxf(-r * 0.8, 0.5 - at.y)
	m.lathe([Vector2(r * 0.6, low), Vector2(r * 0.92, -r * 0.35), Vector2(r, 0.0), Vector2(r * 0.88, r * 0.48),
		Vector2(r * 0.52, r * 0.85), Vector2(0, r)], [color], 11, true)
	m.place = Transform3D.IDENTITY
