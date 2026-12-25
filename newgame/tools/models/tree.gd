## The builder of the finished "Tree and sun" of Shape Race: a carved apple tree with a swing beside a snow-capped
## mountain, under a sun on a bent stalk. tools/build_model.gd saves what build() gives as data/shape/models/tree.res,
## which is what the game loads; this file is not in the app.
## One unit is one unit of the puzzle: the tree stands left of x = 0, its front is +z, and y = 0 is the top of the
## round base.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")
const Props := preload("res://tools/models/kit/props.gd")
const Bits := preload("res://tools/models/kit/carved_bits.gd")

const LEAF := Color("#27AE60")
const ROCK := Color("#7F8C8D")
const SNOW := Color("#F4F6F8")

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {TRUNK, CROWN, SUN, MOUNTAIN, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"trunk": Vector3(TREE_X, 12, 0), "crown": CROWN_AT, "sun": SUN_AT,
	"mountain": Vector3(HILL.x, 14, 0), "extra": Vector3(0, -1.5, 0)}
const BACK_THICK: Array[Vector2] = [Vector2(-4.5, 9), Vector2(-7.5, 15), Vector2(-2.5, 5), Vector2(-10, 14),
	Vector2.ZERO]

const TREE_X := -13.0
const CROWN_AT := Vector3(TREE_X, 37.0, 0.0)
const HILL := Vector3(11.0, 0.0, -3.0)
const SUN_AT := Vector3(22.0, 52.0, 0.0)
## The crown's balls, each as (x, y, z) from the crown's middle and its radius. The first is the big middle one.
const LOBES: Array[Vector4] = [Vector4(0, 0, 0, 14.8), Vector4(-10, -5, 2, 8.0), Vector4(10, -5, 1, 8.0),
	Vector4(-9, 7, 0, 8.0), Vector4(8, 8, -1, 8.2), Vector4(0, 11.5, 1, 7.6), Vector4(0, -9, 4, 7.0),
	Vector4(-1, 2, -10, 9.0)]
## Where the apples hang on the crown's front, from its middle.
const APPLES: Array[Vector2] = [Vector2(-10, 3), Vector2(6, 9), Vector2(0, -2), Vector2(12, -5), Vector2(-7, -9),
	Vector2(-2, 12)]

const PIVOT := Vector3(0.0, 2.6, 0.0)
const GROUND := -28.0
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy, and its height.
const REACH := 36.0
const HEIGHT := 72.0
## The sun turns slowly on, as the house's.
const SUN_DEG_PER_S := 20.0
const SUN_TURN_S := 18.0
const WINDOW_DAY := 0.35
const WINDOW_DUSK := 1.0
const FAINT_DAY := 0.1
const FAINT_DUSK := 0.6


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
	m.part = TRUNK
	_trunk(m)
	_swing(m)
	m.part = CROWN
	_crown(m)
	_leaves(m)
	_apples(m)
	m.part = MOUNTAIN
	_mountain(m)
	# Only on a trophy: a pennant on the peak.
	Props.pennant(m, Vector3(HILL.x, 0, HILL.z), Vector2(28.0, 41.0), PackedVector4Array([Vector4(0.3, 40.6, 32.6, 0.0),
		Vector4(3.8, 39.8, 33.6, 0.8), Vector4(7.2, 38.6, 34.8, -0.5), Vector4(10.4, 36.8, 36.2, 0.4)]), Palette.TEAL)
	m.part = SUN
	_sun(m)
	m.part = EXTRA
	_base(m)
	return m.arrays(_shade)


## The baked soft shade: darker at the foot, under the crown and on the grass around the tree and the mountain.
static func _shade(at: Vector3, normal: Vector3, of: int) -> float:
	match of:
		TRUNK:
			return lerpf(0.82, 1.0, smoothstep(0.4, 6.0, at.y)) * lerpf(1.0, 0.7, smoothstep(17.0, 25.0, at.y))
		CROWN:
			return lerpf(0.74, 1.0, smoothstep(22.0, 38.0, at.y))
		MOUNTAIN:
			return lerpf(0.8, 1.0, smoothstep(0.0, 6.0, at.y))
		EXTRA:
			if normal.y > 0.7 and at.y > 0.3 and at.y < 0.6:
				var near := minf(Vector2(at.x - TREE_X, at.z).length() - 4.0, Vector2(at.x - HILL.x, at.z).length() - 10.0)
				return lerpf(0.7, 1.0, smoothstep(3.0, 11.0, near))
	return 1.0


## A flared trunk with roots, bark ridges, an owl's hole and the branch that holds the swing.
static func _trunk(m: Mesher) -> void:
	var bark := Palette.BROWN
	m.place = Transform3D(Basis.IDENTITY, Vector3(TREE_X, 0, 0))
	m.lathe([Vector2(7.6, 0.4), Vector2(5.4, 3.6), Vector2(4.4, 12.0), Vector2(4.2, 26.0)],
		[bark.darkened(0.08), bark, bark.lightened(0.05)], 8, true, PI / 8.0)
	m.place = Transform3D.IDENTITY
	for turn: float in [-1.25, -0.45, 0.5, 1.3, 2.6, 3.7]:
		var way := Vector3(sin(turn), 0, cos(turn))
		Bits.horn(m, Vector3(TREE_X, 2.6, 0) + way * 4.2, way * 6.0 + Vector3(0, -1.9, 0), 2.1, bark.darkened(0.06))
	for ridge: Vector4 in [Vector4(-2.9, 4.0, 15.0, 3.3), Vector4(2.9, 3.6, 8.0, 3.6), Vector4(1.6, 15.5, 22.0, 4.0)]:
		m.rod([Vector3(TREE_X + ridge.x, ridge.y, ridge.w), Vector3(TREE_X + ridge.x * 0.85, ridge.z, ridge.w)], 0.55,
			bark.darkened(0.28), 5)
	var hole := Vector2(TREE_X - 0.3, 11.5)
	m.prism(Mesher.ring_points(hole, 3.1, 8, PI / 8.0), Vector3(3.0, 4.5, 0.5), bark.lightened(0.22))
	m.prism(Mesher.ring_points(hole, 2.0, 8, PI / 8.0), Vector3(4.0, 4.8, 0.3), bark.darkened(0.55))
	m.back_face = true
	m.bar(Vector2(TREE_X + 1.0, 16.5), Vector2(TREE_X + 12.6, 24.8), 2.8, Vector3(-1.4, 1.6, 0.5), bark)
	m.back_face = false


## Two ropes from the branch and a plank seat in the winner's color.
static func _swing(m: Mesher) -> void:
	var x := TREE_X + 9.0
	for side: float in [-2.8, 2.8]:
		var top := Vector3(x + side * 0.85, 22.6 + side * 0.6, 1.2)
		m.rod([Vector3(x + side, 8.6, 6.2), top], 0.45, Palette.HONEY.lightened(0.15), 5)
	m.accent = 1.0
	Shapes.box(m, Vector4(x - 4.2, x + 4.2, 6.6, 8.8), Vector2(4.2, 8.4), Palette.HONEY)
	m.accent = 0.0


## Faceted balls that run into each other, the outer ones each a little lighter or darker.
static func _crown(m: Mesher) -> void:
	for i in LOBES.size():
		var lobe := LOBES[i]
		var r := lobe.w
		var color := LEAF if i == 0 else LEAF.lightened(0.05 + lobe.y * 0.006)
		m.place = Transform3D(Basis.IDENTITY, CROWN_AT + Vector3(lobe.x, lobe.y, lobe.z))
		m.lathe([Vector2(0, -r), Vector2(r * 0.62, -r * 0.8), Vector2(r * 0.95, -r * 0.34), Vector2(r * 0.95, r * 0.34),
			Vector2(r * 0.62, r * 0.8), Vector2(0, r)], [color], 12 if i == 0 else 9, true, PI / 9.0)
	m.place = Transform3D.IDENTITY


## The crown's front at this point from its middle, and the way it looks there.
static func _front(at: Vector2) -> Transform3D:
	var best := Vector3(at.x, at.y, 0)
	var way := Vector3.BACK
	for lobe in LOBES:
		var off := at - Vector2(lobe.x, lobe.y)
		var deep := lobe.w * lobe.w * 0.9 - off.length_squared()
		if deep > 0.0 and lobe.z + sqrt(deep) > best.z:
			best.z = lobe.z + sqrt(deep)
			way = Vector3(off.x, off.y, sqrt(deep)).normalized()
	return Transform3D(Basis(Quaternion(Vector3.BACK, way)), CROWN_AT + best)


## Carved leaves standing out around the crown's edge and lying on its front.
static func _leaves(m: Mesher) -> void:
	var shape: Array[Vector2] = [Vector2(-1, 0), Vector2(-0.55, -0.8), Vector2(0.15, -0.95), Vector2(1, 0),
		Vector2(0.15, 0.95), Vector2(-0.55, 0.8)]
	for i in 17:
		var way := Vector2.from_angle(TAU * i / 17.0 + 0.1)
		var far := 0.0
		var z := 0.0
		for lobe in LOBES:
			var mid := Vector2(lobe.x, lobe.y)
			var side := mid.cross(way)
			var half := lobe.w * lobe.w * 0.85 - side * side
			if half > 0.0 and mid.dot(way) + sqrt(half) > far:
				far = mid.dot(way) + sqrt(half)
				z = lobe.z
		# Lying well along the edge, or they stand out as spikes.
		var tip := way.rotated(1.0)
		var at := CROWN_AT + Vector3(way.x * far, way.y * far, z + (1.0 if i % 2 == 0 else -1.0))
		Bits.leaf(m, Transform3D(Basis(Vector3.BACK, tip.angle()), at), Vector3(2.9, 2.1, 0.7), shape,
			LEAF.lightened(0.16 if i % 2 == 0 else 0.04))
	var spots: Array[Vector2] = [Vector2(-14, -4), Vector2(-9, 10), Vector2(-4, 6), Vector2(3, 15), Vector2(1, 6),
		Vector2(10, 4), Vector2(6, -4), Vector2(-3, -12), Vector2(3, -9), Vector2(-9, -3), Vector2(14, 1), Vector2(-5, 16)]
	for i in spots.size():
		var on := _front(spots[i])
		on.origin += on.basis.z * 0.3
		on.basis = on.basis * Basis(Vector3.BACK, -2.2 + 1.3 * (i % 3))
		Bits.leaf(m, on, Vector3(2.8, 1.9, 0.6), shape,LEAF.lightened(0.2 if i % 2 == 0 else -0.0).darkened(
			0.0 if i % 2 == 0 else 0.12))


## Big apples in the winner's color, each with a stalk, a leaf and a light spot; two more hang at the back.
static func _apples(m: Mesher) -> void:
	var places: Array[Vector3] = []
	for spot in APPLES:
		places.append(_front(spot).origin + Vector3(0, 0, 1.3))
	places.append_array([CROWN_AT + Vector3(-9, 2, -13.6), CROWN_AT + Vector3(10, 4, -10.5)])
	for at in places:
		m.accent = 1.0
		m.place = Transform3D(Basis.from_scale(Vector3.ONE * 1.1), at)
		m.lathe([Vector2(0, -2.7), Vector2(2.0, -2.5), Vector2(3.0, -0.6), Vector2(2.8, 1.4), Vector2(1.6, 2.5),
			Vector2(0, 1.9)], [Palette.RED.lightened(0.08)], 8, true)
		m.accent = 0.0
		m.place = Transform3D.IDENTITY
		m.rod([at + Vector3(0, 1.7, 0), at + Vector3(0.5, 4.0, 0)], 0.35, Palette.TIMBER.darkened(0.3), 4)
		Bits.leaf(m, Transform3D(Basis(Vector3.BACK, 0.4), at + Vector3(1.9, 3.6, 0.2)), Vector3(1.6, 0.9, 0.35),
			[Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(0, 1)], LEAF.lightened(0.35))


## A faceted rock with a snow cap that runs down in tongues, and a few stones at its foot.
static func _mountain(m: Mesher) -> void:
	m.place = Transform3D(Basis.IDENTITY, HILL)
	m.lathe([Vector2(13.8, 0.0), Vector2(10.6, 7.5), Vector2(6.0, 18.5)], [ROCK.darkened(0.08), ROCK.lightened(0.06)],
		7, true, 0.25)
	m.lathe([Vector2(6.8, 17.6), Vector2(6.0, 19.4), Vector2(0.0, 30.0)], [SNOW.darkened(0.08), SNOW], 7, true, 0.25)
	m.place = Transform3D.IDENTITY
	# The lathe has fewer sides in the light size, and the snow must lie on those.
	var sides := Mesher.FEWEST_SIDES if Mesher.small else 7
	for i in sides:
		var a := 0.25 + TAU * i / sides
		var b := a + TAU / sides
		var drop := 12.0 if i % 2 == 0 else 14.6
		var far := (10.6 - 4.6 * (drop - 7.5) / 11.0) * cos(PI / sides) + 0.35
		var half := (a + b) * 0.5
		m.tri([HILL + Vector3(sin(a) * 7.0, 18.2, cos(a) * 7.0), HILL + Vector3(sin(b) * 7.0, 18.2, cos(b) * 7.0),
			HILL + Vector3(sin(half) * far, drop, cos(half) * far)], HILL + Vector3(0, 16.0, 0), SNOW)
	for stone: Vector4 in [Vector4(-7.0, 1.2, 11.0, 2.4), Vector4(4.0, 1.0, 13.2, 1.9), Vector4(10.2, 1.3, 7.0, 2.4)]:
		Bits.stone(m, Transform3D(Basis(Vector3.UP, stone.x), HILL + Vector3(stone.x, stone.y, stone.z)),
			Vector3(stone.w, stone.w * 0.75, stone.w), ROCK.lightened(0.14))


## A carved sun as the windmill's: a twelve-sided face and twelve rays with a ridge.
static func _sun(m: Mesher) -> void:
	m.glow = 0.85
	Props.sun(m, SUN_AT, [Palette.ORANGE.lerp(Palette.YELLOW, 0.6), Palette.YELLOW, Palette.YELLOW.lightened(0.12)],
		[Vector2(0.0, -2.7), Vector2(4.2, -2.5), Vector2(6.1, -0.9), Vector2(6.1, 0.9), Vector2(4.2, 2.5),
		Vector2(0.0, 2.7)], [10.4, 9.0, 6.0, 5.8, 0.9])
	m.glow = 0.0


## The stand with its grass, two little firs, the daisies and the sun's stalk.
static func _base(m: Mesher) -> void:
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	for fir: Vector3 in [Vector3(6.0, 1.0, 13.5), Vector3(19.5, 0.8, 8.5)]:
		m.place = Transform3D(Basis.from_scale(Vector3.ONE * fir.y), Vector3(fir.x, 0.4, fir.z))
		m.lathe([Vector2(1.1, 0.0), Vector2(1.1, 2.2), Vector2(4.2, 2.2), Vector2(1.7, 6.2), Vector2(3.1, 6.0),
			Vector2(0.0, 11.5)], [Palette.TIMBER, LEAF.darkened(0.35), LEAF.darkened(0.18), LEAF.darkened(0.35),
			LEAF.darkened(0.1)], 8, true)
	m.place = Transform3D.IDENTITY
	for at: Vector2 in [Vector2(-18.0, 11.0), Vector2(-11.0, 16.5), Vector2(-3.0, 13.0), Vector2(15.0, 15.0)]:
		Props.daisy(m, at)
	Props.stalk(m, Vector3(18.0, 0.3, -13.0), Vector3(33.0, 20.0, -9.0), SUN_AT - Vector3(0, 6, 0), 0.7)
