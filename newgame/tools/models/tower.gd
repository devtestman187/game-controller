## The builder of the finished tower of Shape Race: a slim sand watchtower with a wide braced top of slate and blue,
## three purple battlements and a pointed red roof. tools/build_model.gd saves what build() gives as
## data/shape/models/tower.res, which is what the game loads; this file is not in the app.
## One unit is one unit of the puzzle: the tower stands at x = 0, its front is +z, and y = 0 is the top of the base.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")
const Props := preload("res://tools/models/kit/props.gd")
const Towers := preload("res://tools/models/castle/towers.gd")

const STONES: Array[Color] = Towers.STONES
const DOOR_WOOD := Color("#4E342E")
const SILVER := Color("#A9B9C8")

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {BODY, BAND_LEFT, BAND_RIGHT, TOOTH_LEFT, TOOTH_MIDDLE, TOOTH_RIGHT, ROOF, DOOR, WINDOW, STEP, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"body": Vector3(0, 16, 0),
	"band left": Vector3(-9.75, 36, 0), "band right": Vector3(9.5, 36, 0),
	"tooth left": Vector3(-14, 47, 0), "tooth middle": Vector3(0, 47, 0), "tooth right": Vector3(14, 47, 0),
	"roof": Vector3(0, 59, 0), "door": Vector3(0, 9, 9), "window": Vector3(0, 25.5, 9),
	"step": Vector3(0, 2, 12), "extra": Vector3(0, -1.5, 0)}
## Each piece's (back, thickness) on the reveal's stand, in the parts' order.
const BACK_THICK: Array[Vector2] = [Vector2(-4.5, 10), Vector2(-4.5, 11), Vector2(-4.5, 11), Vector2(-4.5, 10),
	Vector2(-4.5, 10), Vector2(-4.5, 10), Vector2(-4.5, 9), Vector2(6.8, 3.2), Vector2(6.8, 3.0), Vector2(7.0, 5.0),
	Vector2.ZERO]

## Nothing turns here. Without a winner the trophy's pennant is tucked at hub - axle * 8, which this puts in the body.
const HUB := Vector3(0.0, 24.0, 8.0)
## The stand holds the toy in the middle of the stage, as high as the windmill's.
const PIVOT := Vector3(0.0, 2.6, 0.0)
const GROUND := -28.0
const BASE_HEIGHT := 4.6
## The tower is drawn at the puzzle's measures and then made this much smaller, so that the roof's tip stays near 63.
const SIZE := 0.9
## Half the width of the box around the toy, and its height.
const REACH := 26.0
const HEIGHT := 74.0
## The light in the window, and the fainter one that keeps the banners bright, by day and at dusk.
const WINDOW_DAY := 0.35
const WINDOW_DUSK := 1.0
const FAINT_DAY := 0.1
const FAINT_DUSK := 0.6
## The stones' unevenness comes from this seed, so that every tower is the same.
const DICE_SEED := 7


static func build() -> ModelData:
	var out := ModelData.new()
	out.arrays = _sized(_mesh_arrays())
	var corners: PackedInt32Array = out.arrays[Mesh.ARRAY_INDEX]
	out.triangles = int(corners.size() / 3.0)
	for id in PARTS:
		out.parts.append(id)
		out.middles.append(PARTS[id] * SIZE)
	out.back_thick = PackedVector2Array(BACK_THICK)
	out.pivot = PIVOT
	out.ground = GROUND
	out.base_height = BASE_HEIGHT * SIZE
	out.bounds = AABB(Vector3(-REACH, -BASE_HEIGHT, -REACH) * SIZE, Vector3(REACH * 2.0, HEIGHT, REACH * 2.0) * SIZE)
	out.hub = HUB * SIZE
	out.window_day = WINDOW_DAY
	out.window_dusk = WINDOW_DUSK
	out.cloth_day = FAINT_DAY
	out.cloth_dusk = FAINT_DUSK
	return out


## The corners scaled about the stand's top; the normals stay right under an even scale.
static func _sized(arrays: Array) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		points[i] *= SIZE
	arrays[Mesh.ARRAY_VERTEX] = points
	return arrays


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = DICE_SEED
	m.part = BODY
	_body(m, dice)
	m.part = BAND_LEFT
	_band(m, -1.0, 19.5, Palette.SLATE)
	m.part = BAND_RIGHT
	_band(m, 1.0, 19.0, Palette.BLUE)
	for i in 3:
		m.part = TOOTH_LEFT + i
		_tooth(m, 14.0 * (i - 1))
	# Only on a trophy: a pennant on the right battlement.
	m.part = TOOTH_RIGHT
	Props.pennant(m, Vector3(14.0, 0, 0), Vector2(53.0, 67.0), PackedVector4Array([
		Vector4(0.3, 66.6, 59.0, 0.0), Vector4(3.6, 65.8, 59.8, 0.8), Vector4(7.0, 64.4, 61.2, -0.5),
		Vector4(10.4, 62.8, 62.6, 0.4)]), Palette.TEAL)
	m.part = ROOF
	_roof(m)
	m.part = DOOR
	_door(m)
	m.part = WINDOW
	_window(m)
	m.part = STEP
	_step(m)
	m.part = EXTRA
	_base(m)
	return m.arrays(_shade)


## The baked soft shade: darker at the foot, under the wide top and on the grass around the tower.
static func _shade(at: Vector3, normal: Vector3, of: int) -> float:
	match of:
		BODY:
			var under := 1.0 - 0.25 * smoothstep(23.0, 32.0, at.y)
			return lerpf(0.8, 1.0, smoothstep(0.4, 7.0, at.y)) * under
		DOOR:
			return lerpf(0.84, 1.0, smoothstep(2.2, 7.0, at.y))
		EXTRA:
			if normal.y > 0.7 and at.y > 0.3:
				return lerpf(0.72, 1.0, smoothstep(9.0, 17.0, Vector2(at.x, at.z).length()))
	return 1.0


## The slightly tapering shaft on a darker foot, with courses of carved stones round the door and the window.
static func _body(m: Mesher, dice: RandomNumberGenerator) -> void:
	m.prism([Vector2(-11.0, 0.4), Vector2(11.0, 0.4), Vector2(10.0, 32.4), Vector2(-10.0, 32.4)],
		Vector3(-8.0, 7.4, 0.6), STONES[1], true)
	Shapes.box(m, Vector4(-12.0, 12.0, 0.4, 3.0), Vector2(-9.0, 8.2), STONES[1].darkened(0.2))
	var tone := 0
	for row in 7:
		var low := 3.4 + 4.1 * row
		var edge := 10.6 - 0.14 * row
		var x := -edge - (0.0 if row % 2 == 0 else 2.0)
		while x < edge:
			var to := x + dice.randf_range(4.2, 6.2)
			tone += dice.randi_range(1, 2)
			var from := maxf(x, -edge)
			var end := minf(to, edge)
			if end - from > 1.5 and not _covered(Vector2((from + end) * 0.5, low + 1.9)):
				Shapes.relief(m, Vector4(from + 0.2, end - 0.2, low + 0.2, low + 3.8),
					Vector2(7.2, 7.9 + dice.randf_range(0.0, 0.5)), STONES[tone % 3])
			x = to
	_far_stones(m, dice)


## Scattered stones on the sides and the back, and an arrow slit in each, so that no side is bare.
static func _far_stones(m: Mesher, dice: RandomNumberGenerator) -> void:
	for quarter: int in [1, 2, 3]:
		m.place = Transform3D(Basis(Vector3.UP, quarter * PI / 2.0), Vector3.ZERO)
		var wall := 7.9 if quarter == 2 else 9.9
		for i in 6:
			var y := 4.4 + 4.6 * i
			var x := dice.randf_range(1.6, 4.6) * (1.0 if i % 2 == 0 else -1.0)
			Shapes.relief(m, Vector4(x - 2.6, x + 2.6, y, y + 2.8), Vector2(wall, wall + 1.2), STONES[i % 3])
		Shapes.relief(m, Vector4(-1.9, 1.9, 15.0, 26.0), Vector2(wall, wall + 1.3), STONES[2])
		Shapes.relief(m, Vector4(-0.8, 0.8, 16.2, 24.8), Vector2(wall + 0.8, wall + 1.7), Palette.IRON.darkened(0.3))
	m.place = Transform3D.IDENTITY


## True where the door or the window stands in front of the shaft.
static func _covered(at: Vector2) -> bool:
	return absf(at.x) < 6.0 and (at.y < 17.0 or (at.y > 18.0 and at.y < 32.0))


## One half of the wide top: a timber ledge, carved blocks, a brace below and a banner in the winner's color.
static func _band(m: Mesher, side: float, wide: float, color: Color) -> void:
	_mirrored_box(m, side, Vector4(0.0, wide, 32.0, 40.0), Vector2(-10.0, 10.0), color)
	_mirrored_box(m, side, Vector4(0.0, wide + 0.6, 39.0, 40.6), Vector2(-10.8, 10.8), color.lightened(0.18))
	for i in 3:
		var x := 0.5 + 6.2 * i
		_mirrored_box(m, side, Vector4(x, x + 5.6, 33.0, 38.0), Vector2(9.4, 10.6), color.lightened(0.09 * (i % 2)))
	m.prism([Vector2(9.0 * side, 23.5), Vector2(17.6 * side, 32.4), Vector2(9.0 * side, 32.4)],
		Vector3(2.0, 7.0, 0.5), Palette.TIMBER, true)
	var at := 14.2 * side
	Shapes.box(m, Vector4(at - 4.0, at + 4.0, 35.8, 37.6), Vector2(10.4, 12.4), Palette.TIMBER)
	m.accent = 1.0
	m.prism([Vector2(at - 3.2, 36.0), Vector2(at - 3.2, 22.0), Vector2(at, 25.0), Vector2(at + 3.2, 22.0),
		Vector2(at + 3.2, 36.0)], Vector3(10.6, 11.8, 0.4), Palette.PINK, true)
	m.accent = 0.0
	m.prism(Mesher.ring_points(Vector2(at, 30.4), 2.0, 8), Vector3(11.4, 12.5, 0.3), Palette.CREAM)


## A box given for the right side, mirrored to the left when side is -1.
static func _mirrored_box(m: Mesher, side: float, at: Vector4, deep: Vector2, color: Color) -> void:
	var from := minf(at.x * side, at.y * side)
	var to := maxf(at.x * side, at.y * side)
	Shapes.box(m, Vector4(from, to, at.z, at.w), deep, color)


## A battlement at the front and one at the back, each with a cap and an arrow slit in front, joined at the sides.
static func _tooth(m: Mesher, x: float) -> void:
	for deep: Vector2 in [Vector2(4.6, 10.0), Vector2(-10.0, -4.6)]:
		Shapes.box(m, Vector4(x - 4.6, x + 4.6, 40.4, 51.4), deep, Palette.PURPLE)
		Shapes.box(m, Vector4(x - 5.3, x + 5.3, 51.0, 54.0), deep + Vector2(-0.6, 0.6), Palette.PURPLE.lightened(0.22))
	Shapes.relief(m, Vector4(x - 1.0, x + 1.0, 43.0, 49.0), Vector2(9.6, 10.5), Palette.PURPLE.darkened(0.45))
	if x != 0.0:
		var at := x + 2.4 * signf(x)
		Shapes.box(m, Vector4(at - 2.4, at + 2.4, 40.4, 45.6), Vector2(-4.8, 4.8), Palette.PURPLE.darkened(0.1))


## A sand turret behind the battlements and on it a four-sided roof of shingle tiers with a gold collar and ball.
static func _roof(m: Mesher) -> void:
	Shapes.box(m, Vector4(-8.0, 8.0, 40.4, 55.0), Vector2(-4.4, 4.0), STONES[2])
	m.accent = 1.0
	m.lathe([Vector2(11.0, 53.0), Vector2(17.0, 53.0), Vector2(16.6, 55.4), Vector2(11.0, 55.4)], [Palette.YELLOW], 4,
		true, PI / 4)
	m.accent = 0.0
	var tiers := 4
	var rise := (66.6 - 55.4) / tiers
	for i in tiers:
		var wide := 16.0 * (1.0 - float(i) / tiers)
		var next := 16.0 * (1.0 - float(i + 1) / tiers)
		var y := 55.4 + rise * i
		var tone := Palette.RED.lightened(0.03 * i + (0.12 if i % 2 == 0 else 0.0))
		m.lathe([Vector2(maxf(wide - 1.6, 0.0), y), Vector2(wide + 1.0, y - 0.9), Vector2(next, y + rise)],
			[Palette.RED.darkened(0.3), tone], 4, true, PI / 4)
	m.accent = 1.0
	Shapes.ball(m, Vector3(0, 67.2, 0), 2.0, Palette.YELLOW)
	m.accent = 0.0


## An arched plank door in a stone frame, with iron hinges and a gold knob.
static func _door(m: Mesher) -> void:
	m.prism(Towers.arch(7.2, 2.0, 17.4), Vector3(7.4, 9.4, 0.6), STONES[2].lightened(0.1))
	m.prism(Towers.arch(5.6, 2.2, 15.8), Vector3(8.6, 10.0, 0.4), DOOR_WOOD)
	for i in 4:
		var x := -5.2 + 2.65 * i
		var top := 13.6 if i == 1 or i == 2 else 10.8
		Shapes.relief(m, Vector4(x, x + 2.4, 2.4, top), Vector2(9.6, 10.5), DOOR_WOOD.lightened(0.1 + 0.04 * (i % 2)))
	for y: float in [4.4, 10.0]:
		Shapes.relief(m, Vector4(-5.4, -1.0, y, y + 1.0), Vector2(10.2, 11.0), Palette.IRON)
	m.accent = 1.0
	m.prism(Mesher.ring_points(Vector2(2.6, 8.0), 1.4, 8), Vector3(10.2, 11.8, 0.4), Palette.YELLOW)
	m.accent = 0.0


## The lit arched window in a timber frame with a cross and a stone sill.
static func _window(m: Mesher) -> void:
	m.prism(Towers.arch(7.0, 19.0, 32.2), Vector3(7.4, 9.4, 0.6), Palette.TIMBER)
	m.glow = 1.0
	m.prism(Towers.arch(5.3, 20.4, 30.6), Vector3(8.6, 9.9, 0.4), Palette.WARM)
	m.glow = 0.0
	Shapes.relief(m, Vector4(-0.55, 0.55, 20.4, 30.4), Vector2(9.6, 10.5), Palette.TIMBER)
	Shapes.relief(m, Vector4(-5.3, 5.3, 24.2, 25.3), Vector2(9.6, 10.5), Palette.TIMBER)
	Shapes.box(m, Vector4(-8.2, 8.2, 18.0, 19.8), Vector2(7.0, 11.4), STONES[2].lightened(0.15))


## Two silver steps in front of the door.
static func _step(m: Mesher) -> void:
	Shapes.box(m, Vector4(-8.4, 8.4, 0.4, 2.4), Vector2(7.6, 14.0), SILVER)
	Shapes.box(m, Vector4(-10.4, 10.4, 0.4, 1.3), Vector2(7.6, 16.8), SILVER.darkened(0.14))


## The round stand with its grass, bushes, daisies and stepping stones.
static func _base(m: Mesher) -> void:
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	for side: float in [-1.0, 1.0]:
		Shapes.ball(m, Vector3(13.2 * side, 2.8, 5.0), 3.6, Palette.GREEN)
		Shapes.ball(m, Vector3(17.4 * side, 1.9, 1.6), 2.6, Palette.GREEN.darkened(0.12))
		Props.daisy(m, Vector2(13.0 * side, 13.6))
		Props.daisy(m, Vector2(19.0 * side, 8.0))
	for i in 3:
		var z := 16.4 + 2.2 * i
		var skew := 0.7 if i % 2 == 0 else -0.7
		var half := 2.8 + 0.3 * i
		Shapes.box(m, Vector4(skew - half, skew + half, 0.3, 0.95), Vector2(z, z + 2.0), STONES[2])
