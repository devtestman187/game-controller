## The builder of the finished castle of Shape Race: a crenelled sand wall with a great door between a round brown tower
## and a square slate tower (castle/towers.gd), with a flag. tools/build_model.gd saves what build() gives as
## data/shape/models/castle.res, which is what the game loads; this file is not in the app.
## One unit is one unit of the puzzle: the castle stands at x = 0, its front is +z, and y = 0 is the top of the base.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")
const Props := preload("res://tools/models/kit/props.gd")
const Towers := preload("res://tools/models/castle/towers.gd")

const DOOR_WOOD := Color("#6D4C41")
const SKY := Color("#7FBCE3")
const STONES: Array[Color] = Towers.STONES
const TOWER_X := Towers.TOWER_X
const TOWER_Z := Towers.TOWER_Z
const WINDOW_X := 10.4

## The parts in the shader's order, and their ids and middles. All but "extra" are pieces of the puzzle.
enum {WALL, TOWER_LEFT, TOWER_RIGHT, ROOF_LEFT, ROOF_RIGHT, DOOR, WINDOW_LEFT, WINDOW_RIGHT, FLAG, EXTRA}
const PARTS: Dictionary[String, Vector3] = {"wall": Vector3(0, 14, 0),
	"tower left": Vector3(-TOWER_X, 17, 0), "tower right": Vector3(TOWER_X, 17, 0),
	"roof left": Vector3(-TOWER_X, 40, 0), "roof right": Vector3(TOWER_X, 40, 0),
	"door": Vector3(0, 9, 8), "window left": Vector3(-WINDOW_X, 15, 7), "window right": Vector3(WINDOW_X, 15, 7),
	"flag": Vector3(-TOWER_X + 5.5, 57, 0), "extra": Vector3(0, -1.5, 0)}
## Each piece's (back, thickness) on the reveal's stand, in the parts' order. A back further than 4.5 behind the middle
## would sink this wide picture's pieces into the board while the stand tips up.
const BACK_THICK: Array[Vector2] = [Vector2(-4.5, 10), Vector2(-4.5, 10), Vector2(-4.5, 10), Vector2(-4.5, 10),
	Vector2(-4.5, 10), Vector2(6.4, 3.2), Vector2(5.6, 2.8), Vector2(5.6, 2.8), Vector2(-1, 2), Vector2.ZERO]

## The round stand of the other models, made this much wider to hold both towers. No deeper: a deeper one would sink
## into the board while the stand tips up.
const STAND_WIDENING := 1.3
## Nothing turns here. Without a winner the trophy's pennant is tucked at hub - axle * 8, which this puts in the wall.
const HUB := Vector3(0.0, 12.0, 8.0)
## The stand holds the toy in the middle of the stage, as high as the windmill's.
const PIVOT := Vector3(0.0, 2.6, 0.0)
const GROUND := -28.0
const BASE_HEIGHT := 4.6
## The castle is drawn with the other models' measures and then made this much smaller: the puzzle's picture is wider,
## so it is shown closer, and at full size the flag and the stand would leave the screen.
const SIZE := 0.92
## Half the width of the box around the toy, and its height.
const REACH := 36.0
const HEIGHT := 74.0
## The light in the windows, and the fainter one that keeps the colored panes bright, by day and at dusk.
const WINDOW_DAY := 0.35
const WINDOW_DUSK := 1.0
const FAINT_DAY := 0.1
const FAINT_DUSK := 0.6
## The stones' unevenness comes from this seed, so that every castle is the same.
const DICE_SEED := 11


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
	m.part = WALL
	_wall(m)
	_wall_stones(m, dice)
	m.part = TOWER_LEFT
	Towers.round_tower(m, dice)
	m.part = TOWER_RIGHT
	Towers.square_tower(m, dice)
	m.part = ROOF_LEFT
	Towers.cone(m)
	m.part = ROOF_RIGHT
	Towers.pyramid(m)
	# Only on a trophy: a pennant on the slate tower.
	Props.pennant(m, Vector3(TOWER_X, 0, TOWER_Z), Vector2(50, 62.0), PackedVector4Array([
		Vector4(0.3, 61.6, 53.6, 0.0), Vector4(3.8, 60.8, 54.4, 0.8), Vector4(7.4, 59.4, 55.8, -0.5),
		Vector4(11.0, 57.8, 57.4, 0.4)]), Palette.TEAL)
	m.part = DOOR
	_door(m)
	m.part = WINDOW_LEFT
	_window(m, -WINDOW_X, Vector2(3.8, 3.4), SKY)
	m.part = WINDOW_RIGHT
	_window(m, WINDOW_X, Vector2(3.4, 3.8), Palette.BLUE)
	m.part = FLAG
	_flag(m)
	m.part = EXTRA
	_base(m)
	return m.arrays(_shade)


## The baked soft shade: darker at the foot, under the battlements and on the grass around the castle.
static func _shade(at: Vector3, normal: Vector3, of: int) -> float:
	match of:
		WALL:
			return lerpf(0.8, 1.0, smoothstep(0.4, 7.0, at.y))
		TOWER_LEFT, TOWER_RIGHT:
			var under := smoothstep(23.0, 29.0, at.y) * (1.0 - smoothstep(29.0, 30.0, at.y))
			return lerpf(0.8, 1.0, smoothstep(0.4, 8.0, at.y)) * lerpf(1.0, 0.8, under)
		DOOR:
			return lerpf(0.84, 1.0, smoothstep(0.4, 5.0, at.y))
		EXTRA:
			if normal.y > 0.7 and at.y > 0.3:
				return lerpf(0.7, 1.0, smoothstep(6.0, 14.0, absf(at.z)))
	return 1.0


## The wall's core, its walkway ledge and the merlons at the front and the back.
static func _wall(m: Mesher) -> void:
	Shapes.box(m, Vector4(-16.5, 16.5, 0.4, 25.0), Vector2(-7.0, 6.0), STONES[1])
	Shapes.box(m, Vector4(-17.0, 17.0, 24.0, 27.0), Vector2(-8.0, 7.4), STONES[2])
	for i in 4:
		var x := -11.1 + 7.4 * i
		for deep: Vector2 in [Vector2(3.6, 7.4), Vector2(-8.0, -4.2)]:
			Shapes.box(m, Vector4(x - 2.2, x + 2.2, 26.8, 30.8), deep, STONES[1].lightened(0.05))
			Shapes.box(m, Vector4(x - 2.5, x + 2.5, 30.4, 32.0), deep + Vector2(-0.3, 0.3), STONES[2])


## Courses of carved stones on the front, round the door and the windows.
static func _wall_stones(m: Mesher, dice: RandomNumberGenerator) -> void:
	var tone := 0
	for row in 6:
		var low := 0.6 + 3.9 * row
		var x := -16.0 - (0.0 if row % 2 == 0 else 2.0)
		while x < 16.0:
			var to := x + dice.randf_range(4.0, 6.0)
			tone += dice.randi_range(1, 2)
			var from := maxf(x, -16.2)
			var end := minf(to, 16.2)
			var mid := Vector2((from + end) * 0.5, low + 1.8)
			if end - from > 1.5 and not _covered(mid):
				var color := STONES[tone % 3].darkened(0.04 if row % 2 == 0 else 0.0)
				Shapes.relief(m, Vector4(from + 0.2, end - 0.2, low + 0.2, low + 3.6),
					Vector2(5.8, 6.4 + dice.randf_range(0.0, 0.5)), color)
			x = to


## True where the door or a window stands in front of the wall.
static func _covered(at: Vector2) -> bool:
	if absf(at.x) < 5.0 and at.y < 17.0:
		return true
	return absf(absf(at.x) - WINDOW_X) < 3.5 and at.y > 9.0 and at.y < 20.0


## A great plank door in a stone arch with gold bands, a round knob and a wooden drawbridge board in front.
static func _door(m: Mesher) -> void:
	m.prism(Towers.arch(6.2, 0.4, 20.0), Vector3(5.6, 7.6, 0.6), STONES[2])
	m.prism(Towers.arch(4.6, 0.4, 18.0), Vector3(6.8, 8.6, 0.4), DOOR_WOOD.darkened(0.25))
	for i in 4:
		var x := -4.2 + 2.1 * i
		var top := 16.6 if i == 1 or i == 2 else 14.0
		Shapes.relief(m, Vector4(x + 0.1, x + 2.0, 0.6, top), Vector2(8.2, 9.0), DOOR_WOOD.lightened(0.05 * i))
	m.accent = 1.0
	for y: float in [3.4, 11.0]:
		Shapes.relief(m, Vector4(-4.4, 4.4, y, y + 1.5), Vector2(8.8, 9.7), Palette.YELLOW)
	m.accent = 0.0
	m.prism(Mesher.ring_points(Vector2(2.1, 7.8), 1.3, 8), Vector3(9.4, 10.4, 0.3), Palette.HONEY)
	for i in 3:
		var z := 9.4 + 2.5 * i
		Shapes.box(m, Vector4(-5.4, 5.4, 0.4, 1.4), Vector2(z, z + 2.3), Palette.TIMBER.lightened(0.06 * (i % 2)))


## A window in a stone frame with a cross and a sill; half is (width, height) of the pane's halves.
static func _window(m: Mesher, x: float, half: Vector2, color: Color) -> void:
	var y := 15.0
	Shapes.box(m, Vector4(x - half.x - 1.2, x + half.x + 1.2, y - half.y - 1.2, y + half.y + 1.2),
		Vector2(5.6, 7.2), STONES[2])
	m.glow = 0.6
	Shapes.relief(m, Vector4(x - half.x, x + half.x, y - half.y, y + half.y), Vector2(6.8, 7.8), color)
	m.glow = 0.0
	Shapes.relief(m, Vector4(x - 0.45, x + 0.45, y - half.y, y + half.y), Vector2(7.6, 8.3), Palette.CREAM)
	Shapes.relief(m, Vector4(x - half.x, x + half.x, y - 0.45, y + 0.45), Vector2(7.6, 8.3), Palette.CREAM)
	var sill := y - half.y - 2.6
	Shapes.box(m, Vector4(x - half.x - 1.4, x + half.x + 1.4, sill, sill + 1.6), Vector2(5.6, 9.2), Palette.TIMBER)


## The flag on the round tower: a pole, a waving pennant seen from both sides and a gold ball.
static func _flag(m: Mesher) -> void:
	var at := Vector3(-TOWER_X, 0, TOWER_Z)
	m.rod(PackedVector3Array([at + Vector3(0, 47.0, 0), at + Vector3(0, 62.0, 0)]), 0.7, Palette.TIMBER, 6)
	var cloth: Array[Vector4] = [Vector4(0.5, 61.6, 52.4, 0.0), Vector4(4.4, 61.0, 53.2, 1.0),
		Vector4(8.6, 59.6, 55.0, -0.6), Vector4(13.0, 57.6, 56.8, 0.6)]
	m.accent = 1.0
	for face: float in [1.0, -1.0]:
		for i in 3:
			var from := cloth[i]
			var to := cloth[i + 1]
			var color := Palette.PURPLE.lightened(0.0 if i != 1 else 0.12)
			m.quad([at + Vector3(from.x, from.y, from.w), at + Vector3(to.x, to.y, to.w),
				at + Vector3(to.x, to.z, to.w), at + Vector3(from.x, from.z, from.w)],
				at + Vector3(0, from.y, -60.0 * face), color)
	m.accent = 0.0
	Shapes.ball(m, at + Vector3(0, 62.6, 0), 1.3, Palette.YELLOW)


## The stand, widened to hold both towers, with its grass, bushes, daisies and stepping stones.
static func _base(m: Mesher) -> void:
	m.place = Transform3D(Basis.from_scale(Vector3(STAND_WIDENING, 1.0, 1.0)), Vector3.ZERO)
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	m.place = Transform3D.IDENTITY
	for at: Vector3 in [Vector3(-14.4, 2.0, 8.6), Vector3(-25.6, 2.2, 7.4), Vector3(14.8, 2.2, 8.2),
			Vector3(26.0, 1.8, 6.6)]:
		Shapes.ball(m, at, at.y + 1.0, Palette.GREEN)
	for at: Vector2 in [Vector2(-19.0, 13.0), Vector2(-11.4, 16.8), Vector2(12.6, 16.0), Vector2(20.6, 11.6)]:
		Props.daisy(m, at)
	for i in 3:
		var y := 16.6 + 2.0 * i
		var half := 2.8 + 0.4 * i
		var skew := 0.7 if i % 2 == 0 else -0.7
		Shapes.box(m, Vector4(skew - half, skew + half, 0.3, 0.95), Vector2(y, y + 2.0), STONES[2])
