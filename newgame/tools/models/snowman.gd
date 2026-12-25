## The builder of the finished snowman of Shape Race: two carved blue snowballs with a top hat, coal eyes and a coal
## smile, a carrot nose, a warm scarf, stick arms with mittens and snow on the stand. tools/build_model.gd saves what
## build() gives as data/shape/models/snowman.res, which is what the game loads; this file is not in the app.
## One unit is one unit of the puzzle: the snowman stands at x = 0, its front is +z, and y = 0 is the top of the round
## base.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")

const BOTTOM_BLUE := Color("#4F86B5")
const HEAD_BLUE := Color("#9CC3DD")
const HAT_SLATE := Color("#546E7A")
const SCARF_RED := Color("#D64545")
const CARROT := Color("#F39C12")
const COAL := Color("#2B3138")
const SNOW := Color("#F4F7FA")
const BLUSH := Color("#F2929F")

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {BOTTOM, HEAD, HAT, SCARF, NOSE, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"bottom": BELLY, "head": FACE, "hat": Vector3(0, 54, 0),
	"scarf": Vector3(0, 27, 3), "nose": Vector3(6, 38.5, 14), "extra": Vector3(0, -1.5, 0)}
const BACK_THICK: Array[Vector2] = [Vector2(-7, 14), Vector2(-6, 13), Vector2(-4, 9), Vector2(-5, 14),
	Vector2(10, 6), Vector2.ZERO]

const BELLY := Vector3(0, 15.8, 0)
const BELLY_R := 16.0
const FACE := Vector3(0, 39.0, 0)
const FACE_R := 12.4
## A snowball from its foot to its top as (share of the radius out, share up).
const BALL: Array[Vector2] = [Vector2(0, -0.97), Vector2(0.52, -0.86), Vector2(0.82, -0.6), Vector2(0.96, -0.3),
	Vector2(1.0, 0.0), Vector2(0.96, 0.3), Vector2(0.82, 0.6), Vector2(0.55, 0.84), Vector2(0, 1.0)]

## The shapes below are drawn larger than the puzzle; all of them, the stand too, shrink by this to the pieces' size,
## or the hat leaves the picture on a phone.
const SIZE := 0.74
## Left of the other models' 0: on a phone the end card stands to the right of this small picture.
const PIVOT := Vector3(-7.4, 2.6, 0.0)
## Lower than the other models' -28, since this picture is small: the toy stands between the phone's two edges.
const GROUND := -32.5
const BASE_HEIGHT := 4.6 * SIZE
## Half the width of the box around the toy, and its height.
const REACH := 27.0
const HEIGHT := 54.0
## Nothing turns; the trophy-only marks would be tucked this far behind the hub, inside the belly.
const HUB := Vector3(0, 15.8, 8.0) * SIZE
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
	out.hub = HUB
	out.axle = Vector3.BACK
	out.cloth_day = FAINT_DAY
	out.cloth_dusk = FAINT_DUSK
	return out


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	m.part = BOTTOM
	_ball(m, BELLY, BELLY_R, BOTTOM_BLUE)
	_buttons(m)
	for side: float in [-1.0, 1.0]:
		_arm(m, side)
	m.part = HEAD
	_ball(m, FACE, FACE_R, HEAD_BLUE)
	_eyes(m)
	_smile(m)
	_cheeks(m)
	m.part = HAT
	_hat(m)
	m.part = SCARF
	_scarf(m)
	m.part = NOSE
	_nose(m)
	m.part = EXTRA
	_base(m)
	return _shrunk(m.arrays(_shade))


static func _shrunk(arrays: Array) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		points[i] *= SIZE
	arrays[Mesh.ARRAY_VERTEX] = points
	return arrays


## The baked soft shade: darker at the belly's foot, under the scarf, under the hat's brim and around the snowman.
static func _shade(at: Vector3, normal: Vector3, of: int) -> float:
	match of:
		BOTTOM:
			return lerpf(0.76, 1.0, smoothstep(0.4, 11.0, at.y))
		HEAD:
			return lerpf(0.82, 1.0, smoothstep(30.0, 35.0, at.y)) * lerpf(1.0, 0.82, smoothstep(45.0, 47.6, at.y))
		EXTRA:
			if normal.y > 0.7 and at.y > 0.3 and at.y < 0.6:
				return lerpf(0.72, 1.0, smoothstep(8.0, 18.0, Vector2(at.x, at.z).length()))
	return 1.0


static func _ball(m: Mesher, at: Vector3, r: float, color: Color) -> void:
	var profile := PackedVector2Array()
	for point in BALL:
		profile.append(point * r)
	m.place = Transform3D(Basis.IDENTITY, at)
	m.lathe(profile, [color.darkened(0.04), color, color, color, color, color.lightened(0.04),
		color.lightened(0.08), color.lightened(0.12)], 14, true, PI / 14.0)
	m.place = Transform3D.IDENTITY


## The point on a ball's skin that is seen at this place from its middle, lifted out by this much.
static func _skin(middle: Vector3, r: float, at: Vector2, lift: float) -> Vector3:
	return middle + Vector3(at.x, at.y, sqrt(maxf(r * r - at.length_squared(), 0.0)) + lift)


## A faceted lump of radius r.
static func _lump(m: Mesher, at: Vector3, r: float, color: Color) -> void:
	m.place = Transform3D(Basis.IDENTITY, at)
	m.lathe([Vector2(0, -r), Vector2(r * 0.8, -r * 0.6), Vector2(r, 0.0), Vector2(r * 0.8, r * 0.6), Vector2(0, r)],
		[color], 8, true, PI / 8.0)
	m.place = Transform3D.IDENTITY


## Two big round coals, each with a large light and a small one.
static func _eyes(m: Mesher) -> void:
	for x: float in [-4.6, 4.6]:
		var at := _skin(FACE, FACE_R, Vector2(x, 3.3), -0.4)
		_lump(m, at, 2.45, COAL)
		_lump(m, at + Vector3(-0.7, 0.85, 2.2), 0.85, Color.WHITE)
		_lump(m, at + Vector3(0.75, -0.7, 2.2), 0.4, Color.WHITE)


## A wide row of small coals that curls well up at both corners.
static func _smile(m: Mesher) -> void:
	for i in 9:
		var t := i / 4.0 - 1.0
		var at := Vector2(6.6 * t, -6.9 + 3.9 * t * t)
		_lump(m, _skin(FACE, FACE_R, at, 0.0), 1.12, COAL)


## Two flat rosy cheeks that lie on the skin.
static func _cheeks(m: Mesher) -> void:
	for x: float in [-8.0, 8.0]:
		var at := _skin(FACE, FACE_R, Vector2(x, -0.9), -0.25)
		var way := (at - FACE).normalized()
		m.place = Transform3D(Basis(Quaternion(Vector3.BACK, way)), at)
		m.prism(Mesher.ring_points(Vector2.ZERO, 2.0, 10), Vector3(-0.4, 0.75, 0.4), BLUSH)
	m.place = Transform3D.IDENTITY


## The carrot, with two dark rings carved into it, pointing to the right as its piece does.
static func _nose(m: Mesher) -> void:
	# Tipped up, so that the smile's right corner and cheek show under it.
	var way := Vector3(0.66, 0.24, 0.72).normalized()
	m.place = Transform3D(Basis(Quaternion(Vector3.UP, way)), FACE + Vector3(0.3, 0.0, 10.6))
	m.lathe([Vector2(2.7, 0.0), Vector2(2.2, 3.8), Vector2(1.9, 4.2), Vector2(1.8, 4.8), Vector2(1.15, 7.8),
		Vector2(0.95, 8.2), Vector2(0.0, 11.5)],
		[CARROT, CARROT.darkened(0.22), CARROT, CARROT, CARROT.darkened(0.22), CARROT.lightened(0.08)], 8, true)
	m.place = Transform3D.IDENTITY


## A tall hat, a little askew, with a broad band in the winner's color and a carved holly sprig.
static func _hat(m: Mesher) -> void:
	m.place = Transform3D(Basis(Vector3.BACK, -0.08), Vector3(0, 47.6, 0))
	m.lathe([Vector2(0, 0.0), Vector2(12.6, 0.0), Vector2(13.0, 1.2), Vector2(12.4, 2.4), Vector2(8.2, 2.5)],
		[HAT_SLATE.darkened(0.25), HAT_SLATE.darkened(0.1), HAT_SLATE.lightened(0.2), HAT_SLATE], 14, true)
	m.lathe([Vector2(8.2, 2.4), Vector2(8.9, 13.0), Vector2(8.3, 14.0), Vector2(0.0, 14.0)],
		[HAT_SLATE, HAT_SLATE.lightened(0.2), HAT_SLATE.lightened(0.08)], 14, true)
	m.accent = 1.0
	m.lathe([Vector2(8.4, 2.5), Vector2(9.2, 3.0), Vector2(9.5, 7.2), Vector2(8.6, 7.7)], [Palette.YELLOW], 14, true)
	m.accent = 0.0
	for leaf: float in [-1.0, 1.0]:
		m.prism([Vector2(4.6, 5.4), Vector2(4.6 + 2.0 * leaf, 7.6), Vector2(4.6 + 4.2 * leaf, 6.6),
			Vector2(4.6 + 2.4 * leaf, 4.2)], Vector3(8.4, 9.9, 0.3), Palette.GREEN)
	m.place = m.place * Transform3D(Basis.IDENTITY, Vector3(4.6, 5.2, 10.1))
	Shapes.ball(m, Vector3.ZERO, 1.25, Palette.RED)
	m.place = Transform3D.IDENTITY


## A thick knitted ring around the neck with two hanging ends, striped and fringed, all in the winner's color.
static func _scarf(m: Mesher) -> void:
	m.accent = 1.0
	m.lathe([Vector2(7.0, 25.6), Vector2(11.4, 26.4), Vector2(12.4, 28.6), Vector2(11.6, 30.6), Vector2(8.0, 31.8)],
		[SCARF_RED.darkened(0.12), SCARF_RED, SCARF_RED.lightened(0.08), SCARF_RED], 16, true)
	# Each row: the lower edge's height, the left edge's x there and the front's z; the end hugs the belly.
	var rows: Array[Vector3] = [Vector3(27.0, -10.4, 11.6), Vector3(23.0, -11.4, 13.6), Vector3(19.0, -12.3, 14.6),
		Vector3(15.0, -13.0, 15.0)]
	for i in range(1, rows.size()):
		var up := rows[i - 1]
		var low := rows[i]
		m.accent = 1.0 if i != 2 else 1.3
		m.prism([Vector2(low.y, low.x), Vector2(low.y + 6.4, low.x), Vector2(up.y + 6.4, up.x + 0.3),
			Vector2(up.y, up.x + 0.3)], Vector3(low.z - 4.0, low.z, 0.6), SCARF_RED, true)
	m.accent = 1.0
	for i in 3:
		var x := -12.0 + 2.2 * i
		m.bar(Vector2(x, 15.2), Vector2(x - 0.4, 12.0), 1.3, Vector3(13.6, 15.0, 0.3), SCARF_RED)
	# The knot: a flat, slightly tipped block, which a ball would not read as.
	m.accent = 1.15
	m.prism([Vector2(-10.6, 26.2), Vector2(-4.6, 25.6), Vector2(-3.8, 30.6), Vector2(-10.0, 31.2)],
		Vector3(9.0, 13.0, 1.0), SCARF_RED)
	m.accent = 0.0


static func _buttons(m: Mesher) -> void:
	for y: float in [8.0, 14.5, 21.0]:
		_lump(m, _skin(BELLY, BELLY_R, Vector2(1.4, y - BELLY.y), -0.3), 1.9, COAL)


## A forked stick with a big mitten in the winner's color at its end.
static func _arm(m: Mesher, side: float) -> void:
	var from := Vector3(13.0 * side, 21.0, 0.0)
	var hand := Vector3(23.5 * side, 30.0, 2.0)
	m.rod([from, hand], 1.15, Palette.TIMBER, 6)
	var twig := from.lerp(hand, 0.55)
	m.rod([twig, twig + Vector3(5.0 * side, 0.4, 0.0)], 0.7, Palette.TIMBER, 5)
	m.accent = 1.0
	var palm := hand + Vector3(1.4 * side, 3.0, 0.0)
	Shapes.ball(m, palm, 4.0, SCARF_RED)
	Shapes.ball(m, palm + Vector3(-3.4 * side, 0.6, 0.8), 1.8, SCARF_RED)
	m.accent = 1.3
	m.rod([hand + Vector3(-0.6 * side, -0.5, 0.0), hand + Vector3(0.9 * side, 1.0, 0.0)], 2.3, SCARF_RED, 8)
	m.accent = 0.0


## The stand with its grass, drifts of snow, a little pile of snowballs and pebbles.
static func _base(m: Mesher) -> void:
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	for drift: Vector4 in [Vector4(-10, 0.3, 11.5, 4.6), Vector4(9, 0.3, 12.5, 4.2), Vector4(-15.5, 0.3, 2, 5.2),
			Vector4(15, 0.3, -1, 5.4), Vector4(0, 0.3, -14, 6.0), Vector4(1, 0.3, 15.5, 3.6)]:
		m.place = Transform3D(Basis.IDENTITY, Vector3(drift.x, drift.y, drift.z))
		m.lathe([Vector2(drift.w * 1.3, 0.0), Vector2(drift.w, drift.w * 0.38), Vector2(drift.w * 0.55, drift.w * 0.6),
			Vector2(0, drift.w * 0.7)], [SNOW.darkened(0.06), SNOW, SNOW], 9, true)
	m.place = Transform3D.IDENTITY
	for at: Vector3 in [Vector3(17.0, 2.6, 10.0), Vector3(20.2, 2.4, 6.0), Vector3(18.4, 5.8, 8.0)]:
		Shapes.ball(m, at, 2.6, SNOW)
