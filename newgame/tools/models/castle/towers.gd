## The two towers of the finished castle and their roofs: the round brown one and the square slate one. castle.gd sets
## the mesher's part before each of them.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")

const STONES: Array[Color] = [Color("#CDBA94"), Color("#B3A285"), Color("#DCCBA6")]
## Where the towers stand, left and right of x = 0, and a little behind the wall's middle.
const TOWER_X := 22.0
const TOWER_Z := -1.0
## How far a tier's lip hangs out over the one below, so that the roof's shingle rows are seen.
const LIP_OUT := 1.0
const LIP_DOWN := 0.9


## The brown tower: eight sides, stones on its faces, two lit arched windows.
static func round_tower(m: Mesher, dice: RandomNumberGenerator) -> void:
	m.place = Transform3D(Basis.IDENTITY, Vector3(-TOWER_X, 0, TOWER_Z))
	var brown := Palette.BROWN
	# The stone feet start at the ring's top: the towers stand partly beyond the grass.
	m.lathe([Vector2(8.6, 0.0), Vector2(8.6, 2.6), Vector2(7.6, 3.2), Vector2(7.3, 27.0), Vector2(8.8, 28.6),
		Vector2(8.8, 31.0), Vector2(0.0, 31.0)], [STONES[1].darkened(0.2), STONES[1].darkened(0.1), brown,
		brown.lightened(0.1), brown.lightened(0.16), brown.lightened(0.2)], 8, true, PI / 8)
	for k: int in [-2, -1, 0, 1, 2]:
		m.place = Transform3D(Basis(Vector3.UP, k * PI / 4.0), Vector3(-TOWER_X, 0, TOWER_Z))
		for i in 3:
			var y := 5.0 + 7.6 * i + dice.randf_range(-0.6, 0.6) + (2.6 if k % 2 != 0 else 0.0)
			var x := dice.randf_range(-1.2, 1.2)
			if k != 0:
				Shapes.relief(m, Vector4(x - 1.8, x + 1.8, y, y + 2.4), Vector2(6.4, 7.6), brown.lightened(0.14))
	m.place = Transform3D(Basis.IDENTITY, Vector3(-TOWER_X, 0, 0))
	for y: float in [8.0, 18.0]:
		_arched_window(m, y, TOWER_Z + 6.6)
	m.place = Transform3D.IDENTITY


## A small lit arched window with a stone sill, its back at z = wall in the mesher's place.
static func _arched_window(m: Mesher, y: float, wall: float) -> void:
	m.prism(arch(2.6, y, y + 6.6), Vector3(wall, wall + 1.0, 0.35), Palette.CREAM)
	m.glow = 1.0
	m.prism(arch(1.8, y + 0.8, y + 5.8), Vector3(wall + 0.7, wall + 1.3, 0.2), Palette.WARM)
	m.glow = 0.0
	Shapes.relief(m, Vector4(-0.3, 0.3, y + 0.8, y + 5.8), Vector2(wall + 1.1, wall + 1.6), Palette.TIMBER)
	Shapes.box(m, Vector4(-3.2, 3.2, y - 1.2, y + 0.3), Vector2(wall - 0.4, wall + 2.0), STONES[2])


## An outline with a pointed round top, half wide, from low to top.
static func arch(half: float, low: float, top: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-half, low), Vector2(half, low), Vector2(half, top - half),
		Vector2(half * 0.55, top - half * 0.2), Vector2(0, top), Vector2(-half * 0.55, top - half * 0.2),
		Vector2(-half, top - half)])


## The slate tower: square, with merlons, stones, an arrow slit on each side and a round window.
static func square_tower(m: Mesher, dice: RandomNumberGenerator) -> void:
	var slate := Palette.SLATE
	m.place = Transform3D(Basis.IDENTITY, Vector3(TOWER_X, 0, TOWER_Z))
	Shapes.box(m, Vector4(-7.0, 7.0, 0.0, 3.2), Vector2(-7.0, 7.0), STONES[1].darkened(0.2))
	Shapes.box(m, Vector4(-6.4, 6.4, 3.0, 28.0), Vector2(-6.4, 6.4), slate)
	Shapes.box(m, Vector4(-7.6, 7.6, 27.0, 31.0), Vector2(-7.6, 7.6), slate.lightened(0.14))
	for side: float in [-5.6, 0.0, 5.6]:
		Shapes.box(m, Vector4(side - 1.8, side + 1.8, 30.8, 34.4), Vector2(4.2, 7.6), slate.lightened(0.08))
		Shapes.box(m, Vector4(side - 1.8, side + 1.8, 30.8, 34.4), Vector2(-7.6, -4.2), slate.lightened(0.08))
	for face: float in [0.0, -1.0, 1.0]:
		m.place = Transform3D(Basis(Vector3.UP, face * PI / 2.0), Vector3(TOWER_X, 0, TOWER_Z))
		for i in 4:
			var y := 4.6 + 6.0 * i
			var x := dice.randf_range(0.8, 2.8) * (1.0 if i % 2 == 0 else -1.0)
			if face != 0.0 or absf(y - 18.0) > 5.0:
				Shapes.relief(m, Vector4(x - 2.6, x + 2.6, y, y + 2.6), Vector2(5.9, 6.9), slate.lightened(0.1))
		if face != 0.0:
			Shapes.relief(m, Vector4(-0.7, 0.7, 14.0, 21.0), Vector2(6.4, 7.0), Palette.IRON.darkened(0.3))
	m.place = Transform3D(Basis.IDENTITY, Vector3(TOWER_X, 0, TOWER_Z))
	_round_window(m, 18.5, 6.4)
	m.place = Transform3D.IDENTITY


static func _round_window(m: Mesher, y: float, wall: float) -> void:
	m.prism(Mesher.ring_points(Vector2(0, y), 3.9, 8, PI / 8), Vector3(wall, wall + 1.1, 0.4), Palette.CREAM)
	m.glow = 1.0
	m.prism(Mesher.ring_points(Vector2(0, y), 2.7, 8, PI / 8), Vector3(wall + 0.8, wall + 1.4, 0.25), Palette.WARM)
	m.glow = 0.0
	Shapes.relief(m, Vector4(-0.35, 0.35, y - 2.6, y + 2.6), Vector2(wall + 1.2, wall + 1.7), Palette.TIMBER)
	Shapes.relief(m, Vector4(-2.6, 2.6, y - 0.35, y + 0.35), Vector2(wall + 1.2, wall + 1.7), Palette.TIMBER)


## A shingled roof of tiers, light and dark by turns, each on a lip that is closed from below. sides 8 is a cone, 4 a
## pyramid. size is (radius at the eave, eave's height, tip's height).
static func _tiers(m: Mesher, sides: int, size: Vector3, color: Color) -> void:
	var count := 4
	var rise := (size.z - size.y) / count
	for i in count:
		var wide := size.x * (1.0 - float(i) / count)
		var next := size.x * (1.0 - float(i + 1) / count)
		var y := size.y + rise * i
		var tone := color.lightened(0.03 * i + (0.11 if i % 2 == 0 else 0.0))
		m.lathe([Vector2(maxf(wide - 1.6, 0.0), y), Vector2(wide + LIP_OUT, y - LIP_DOWN), Vector2(next, y + rise)],
			[color.darkened(0.3), tone], sides, true, PI / sides)


## The red cone with its gold collar.
static func cone(m: Mesher) -> void:
	m.place = Transform3D(Basis.IDENTITY, Vector3(-TOWER_X, 0, TOWER_Z))
	m.accent = 1.0
	m.lathe([Vector2(7.0, 30.6), Vector2(9.8, 30.6), Vector2(9.6, 33.0), Vector2(7.0, 33.0)], [Palette.YELLOW], 8,
		true, PI / 8)
	m.accent = 0.0
	_tiers(m, 8, Vector3(9.6, 33.9, 49.0), Palette.RED)
	m.place = Transform3D.IDENTITY


## The orange pyramid with a gold ball on its tip.
static func pyramid(m: Mesher) -> void:
	m.place = Transform3D(Basis.IDENTITY, Vector3(TOWER_X, 0, TOWER_Z))
	m.accent = 1.0
	Shapes.box(m, Vector4(-6.2, 6.2, 31.0, 33.2), Vector2(-6.2, 6.2), Palette.YELLOW)
	m.accent = 0.0
	_tiers(m, 4, Vector3(9.0, 34.2, 48.0), Palette.ORANGE)
	Shapes.ball(m, Vector3(0, 49.2, 0), 1.8, Palette.YELLOW)
	m.place = Transform3D.IDENTITY
