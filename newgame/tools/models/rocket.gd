## The builder of the finished rocket of Shape Race, a carved toy rocket on its blue fins: a body of staves with rows
## of rivets, a red nose with a gold knob, a bolted round window, flame and launch smoke. tools/build_model.gd saves
## what build() gives as data/shape/models/rocket.res, which is what the game loads; this file is not in the app.
## The rocket stands at x = 0, the front is +z, and y = 0 is the top of the round base. It is a little bigger than its
## puzzle, so that it fills the stand, and every part sits where its piece lies, so that it swells out of it.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")

## The puzzle's own colors.
const BODY := Color("#7A9CC0")
const NOSE := Color("#E74C3C")
const LEFT := Color("#3498DB")
const RIGHT := Color("#1F6FB2")
const GLASS := Color("#79C7EA")
const SILVER := Color("#D7E4EF")
const SMOKE := Color("#F3EFE8")

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {BODY_PART, NOSE_PART, LEFT_FIN, RIGHT_FIN, WINDOW, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"body": Vector3(0, 24, 0), "nose": Vector3(0, 45, 0),
	"left fin": Vector3(-15.5, 13, 0), "right fin": Vector3(15.5, 13, 0), "window": Vector3(0, 28.5, 11),
	"extra": Vector3(0, 0, 0)}
## Each piece reaches as far back and front as its part; the window's piece lies on top of the body's.
const BACK_THICK: Array[Vector2] = [Vector2(-10, 20), Vector2(-7, 14),Vector2(-2.2, 4.4), Vector2(-2.2, 4.4),
	Vector2(10.2, 2.4), Vector2.ZERO]

## Where the reveal's stand holds the rocket, and the stand's top edge there.
const PIVOT := Vector3(-5.5, 2.6, 0.0)
const GROUND := -22.6
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy, and its height.
const REACH := 26.0
const HEIGHT := 66.0
## The light in the window and in the flame, by day and at dusk.
const WINDOW_DAY := 0.35
const WINDOW_DUSK := 1.0
const FLAME_DAY := 0.3
const FLAME_DUSK := 0.9

## The rocket and its smoke are this much of the sizes written below, so that the whole ending fits a wide phone.
const SIZE := 0.84
## The sides of the body and the nose; turned by half a side so that one face looks to the front.
const SIDES := 12
const TURN_RAD := PI / 12.0
## Every other stave is this much lighter, the rest a little darker: the look of carved and fitted wood.
const STAVE_LIGHT := 0.08
const STAVE_DARK := 0.03
const WINDOW_Y := 28.5
const FIN_LIGHT := 0.22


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
	# Nothing turns: what only a trophy has would be tucked inside the body.
	out.hub = Vector3(0, 20, 8)
	out.window_day = WINDOW_DAY
	out.window_dusk = WINDOW_DUSK
	out.cloth_day = FLAME_DAY
	out.cloth_dusk = FLAME_DUSK
	return out


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	var shrunk := Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3.ZERO)
	m.place = shrunk
	m.part = BODY_PART
	_body(m)
	_nozzle(m)
	_back_fin(m)
	m.part = NOSE_PART
	_nose(m)
	m.part = LEFT_FIN
	_fin(m, -1.0, LEFT)
	m.part = RIGHT_FIN
	_fin(m, 1.0, RIGHT)
	m.part = WINDOW
	_window(m)
	m.part = EXTRA
	m.place = Transform3D.IDENTITY
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	m.place = shrunk
	_flame(m)
	_smoke(m)
	return m.arrays(_shade)


## The baked soft shade: darker toward the foot of the body and the fins, and where the smoke meets the grass.
static func _shade(at: Vector3, _normal: Vector3, of: int) -> float:
	match of:
		BODY_PART, LEFT_FIN, RIGHT_FIN:
			return lerpf(0.78, 1.0, smoothstep(3.0, 22.0, at.y))
		EXTRA:
			return lerpf(0.86, 1.0, smoothstep(0.0, 4.0, at.y))
	return 1.0


## A many-sided turned shape of (radius, height) whose sides are lighter and darker by turns.
static func _staves(m: Mesher, profile: PackedVector2Array, color: Color) -> void:
	for i in profile.size() - 1:
		var low := profile[i]
		var high := profile[i + 1]
		var heart := Vector3(0, (low.y + high.y) * 0.5, 0)
		for side in SIDES:
			var from := TURN_RAD + TAU * side / SIDES
			var to := TURN_RAD + TAU * (side + 1) / SIDES
			var paint := color.lightened(STAVE_LIGHT) if side % 2 == 1 else color.darkened(STAVE_DARK)
			m.quad([_around(low, from), _around(low, to), _around(high, to), _around(high, from)], heart, paint)


## The point at (radius, height) p, turned around the upright axis from the front.
static func _around(p: Vector2, turn_rad: float) -> Vector3:
	return Vector3(p.x * sin(turn_rad), p.y, p.x * cos(turn_rad))


## The body with its belt in the winner's color, two seams and two rows of rivets.
static func _body(m: Mesher) -> void:
	_staves(m, [Vector2(8.6, 8.0), Vector2(10.4, 13.0), Vector2(11.0, 22.5), Vector2(10.4, 32.0),
		Vector2(9.6, 39.0)], BODY)
	m.lathe([Vector2(0.0, 8.0), Vector2(8.6, 8.0)], [Palette.IRON], SIDES, true, TURN_RAD)
	m.accent = 1.0
	m.lathe([Vector2(10.5, 13.6), Vector2(12.0, 14.3), Vector2(12.1, 17.8), Vector2(11.0, 18.6)], [Palette.YELLOW],
		SIDES, true, TURN_RAD)
	m.accent = 0.0
	for seam: Vector2 in [Vector2(11.15, 22.0), Vector2(10.35, 33.5)]:
		m.lathe([Vector2(seam.x - 0.4, seam.y - 0.5), Vector2(seam.x + 0.1, seam.y),
			Vector2(seam.x - 0.4, seam.y + 0.5)], [BODY.darkened(0.25)], SIDES, true, TURN_RAD)
	# A small size keeps every other rivet.
	var rivets := SIDES / 2 if Mesher.small else SIDES
	for ring: Vector2 in [Vector2(11.1, 20.2), Vector2(10.1, 36.2)]:
		for i in rivets:
			_stud(m, _around(ring, TURN_RAD + TAU * i / rivets), 0.8, SILVER)


## A small faceted stud.
static func _stud(m: Mesher, at: Vector3, radius: float, color: Color) -> void:
	var was := m.place
	m.place = was * Transform3D(Basis.IDENTITY, at)
	m.lathe([Vector2(0, -radius), Vector2(radius * 0.85, -radius * 0.6), Vector2(radius * 0.85, radius * 0.6),
		Vector2(0, radius)], [color], 6, true)
	m.place = was


static func _nozzle(m: Mesher) -> void:
	m.lathe([Vector2(0.0, 5.0), Vector2(7.4, 5.0), Vector2(7.6, 5.8), Vector2(5.6, 8.4)],
		[Palette.IRON, Palette.SLATE, Palette.IRON], 10, true)


## The red nose, its foot ring and the gold knob in the winner's color.
static func _nose(m: Mesher) -> void:
	m.lathe([Vector2(9.6, 38.4), Vector2(11.0, 39.0), Vector2(11.0, 40.6), Vector2(10.4, 41.2)],
		[NOSE.darkened(0.22)], SIDES, true, TURN_RAD)
	_staves(m, [Vector2(10.4, 41.0), Vector2(8.8, 46.0), Vector2(5.6, 51.0), Vector2(1.2, 55.5)], NOSE)
	m.accent = 1.0
	m.lathe([Vector2(1.7, 54.7), Vector2(1.7, 55.9)], [Palette.YELLOW], 8, true)
	Shapes.ball(m, Vector3(0, 57.4, 0), 2.4, Palette.YELLOW)
	m.accent = 0.0


## One side fin with a stripe in the winner's color, three studs and a foot it stands on.
static func _fin(m: Mesher, side: float, color: Color) -> void:
	var line := PackedVector2Array([Vector2(8.0 * side, 28.0), Vector2(16.0 * side, 19.0),
		Vector2(21.0 * side, 11.0), Vector2(23.2 * side, 1.6), Vector2(17.0 * side, 1.6),
		Vector2(14.0 * side, 7.5), Vector2(8.0 * side, 10.0)])
	# Paler than the piece: the broad fin stands in the light at a slant and reads nearly black in its own color.
	m.prism(line, Vector3(-2.2, 2.2, 0.7), color.lightened(FIN_LIGHT), true)
	m.accent = 1.0
	var stripe: Array[Vector2] = [Vector2(9.2, 27.6), Vector2(16.0, 19.6), Vector2(21.2, 11.2), Vector2(22.9, 4.4)]
	for i in stripe.size() - 1:
		m.bar(Vector2(stripe[i].x * side, stripe[i].y), Vector2(stripe[i + 1].x * side, stripe[i + 1].y), 1.7,
			Vector3(-2.8, 2.8, 0.5), Palette.YELLOW)
	m.accent = 0.0
	for at: Vector2 in [Vector2(11.8, 21.0), Vector2(14.6, 16.0), Vector2(17.4, 11.0)]:
		_stud(m, Vector3(at.x * side, at.y, 2.3), 0.8, SILVER)
	Shapes.box(m, Vector4(20.0 * side - 3.6, 20.0 * side + 3.6, 0.4, 2.2), Vector2(-3.0, 3.0), color.darkened(0.3))


static func _back_fin(m: Mesher) -> void:
	var was := m.place
	m.place = was * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
	m.prism([Vector2(8.0, 28.0), Vector2(15.0, 18.0), Vector2(17.8, 1.0), Vector2(12.0, 1.0), Vector2(8.0, 10.0)],
		Vector3(-1.8, 1.8, 0.6), BODY.darkened(0.2), true)
	m.place = was


## A round window: a silver frame with eight bolts, a darker inner rim, glass that lights up and two glints.
static func _window(m: Mesher) -> void:
	var mid := Vector2(0, WINDOW_Y)
	m.prism(Mesher.ring_points(mid, 8.2, 16), Vector3(8.0, 12.2, 0.9), SILVER)
	m.prism(Mesher.ring_points(mid, 6.1, 16), Vector3(11.0, 12.5, 0.4), Palette.SLATE)
	m.glow = 1.0
	m.prism(Mesher.ring_points(mid, 5.3, 16), Vector3(11.4, 13.0, 0.5), GLASS)
	m.glow = 0.0
	m.bar(mid + Vector2(-3.4, 0.4), mid + Vector2(-0.6, 3.2), 1.5, Vector3(13.0, 13.5, 0.2), Color.WHITE)
	m.prism(Mesher.ring_points(mid + Vector2(2.4, -2.4), 0.8, 8), Vector3(13.0, 13.5, 0.2), Color.WHITE)
	for i in 8:
		var at := mid + Vector2.from_angle(TAU * i / 8.0) * 7.15
		m.prism(Mesher.ring_points(at, 0.75, 6), Vector3(12.0, 13.0, 0.3), Palette.IRON)


## The flame under the nozzle: an orange heart seen from all sides, with red, orange and yellow tongues in front.
static func _flame(m: Mesher) -> void:
	m.glow = 0.8
	m.lathe([Vector2(0.0, 0.5), Vector2(4.6, 2.6), Vector2(6.6, 5.2)], [Palette.ORANGE], 10, true)
	for at: Vector3 in [Vector3(-6.0, 3.4, 7.0), Vector3(6.0, 3.4, 7.0), Vector3(0.0, 5.6, 8.2)]:
		m.prism([Vector2(at.x - at.y, 6.6), Vector2(at.x, 0.5), Vector2(at.x + at.y, 6.6)],
			Vector3(at.z - 1.0, at.z + 0.6, 0.4), Palette.RED.lightened(0.1), true)
	m.prism([Vector2(-4.2, 6.4), Vector2(0, 1.4), Vector2(4.2, 6.4)], Vector3(8.4, 9.8, 0.3), Palette.ORANGE, true)
	m.prism([Vector2(-2.4, 6.2), Vector2(0, 2.8), Vector2(2.4, 6.2)], Vector3(9.4, 10.6, 0.3), Palette.YELLOW, true)
	m.glow = 0.0


## Puffs of launch smoke around the foot; each is (x, y, z, radius).
static func _smoke(m: Mesher) -> void:
	# In front they stay between the flame and the fins' feet, so that the rocket is seen to stand on its fins.
	var puffs: Array[Vector4] = [Vector4(-11.5, 2.0, 9, 3.4), Vector4(-9.6, 1.4, 13, 2.2),
		Vector4(-21, 2.0, -5, 3.6), Vector4(-15.5, 1.2, 11, 1.8), Vector4(11.5, 2.0, 9, 3.4),
		Vector4(9.6, 1.4, 13, 2.2), Vector4(21, 2.0, -5, 3.6), Vector4(15.5, 1.2, 11, 1.8),
		Vector4(-11.0, 2.5, -9, 4.4), Vector4(11.0, 2.5, -9, 4.4), Vector4(0, 2.5, -13, 4.8)]
	for i in puffs.size():
		var puff := puffs[i]
		var color := SMOKE if i % 2 == 0 else SMOKE.darkened(0.06)
		Shapes.ball(m, Vector3(puff.x, puff.y, puff.z), puff.w, color)
