## The builder of the finished fish of Shape Race: a carved, smiling orange fish that leaps on a splash out of a
## little pond and looks at you, with rayed fins, scales in the winner's color, water plants, a lily and a coral.
## tools/build_model.gd saves what build() gives as data/shape/models/fish.res for the game; this file is not in it.
## One unit is one unit of the puzzle; y = 0 is the top of the stand, the front is +z. The fish leaps above the pond,
## so the puzzle's picture is moved up to it by SHIFT (piece_split.gd).
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Carved := preload("res://tools/models/kit/carved_skin.gd")
const Split := preload("res://tools/models/kit/piece_split.gd")
const Bits := preload("res://tools/models/kit/carved_bits.gd")
const Face := preload("res://tools/models/kit/face_bits.gd")

const ORANGE := Color("#F58A3C")
const LIGHT := Color("#FFC46B")
const CREAM := Color("#FFE9B8")
const RED := Color("#E2503F")
const BLUE := Color("#3F9BDC")
const SKY := Color("#8CCBF0")
const IRIS := Color("#F2B41E")
const CHEEK := Color("#FF7A8A")
const WATER := Color("#4FB4DE")
const FOAM := Color("#DDF3FC")
const LEAF := Color("#27AE60")
const CORAL := Color("#FF7A8A")

## The fish's middle, its turn to the right, and where its tail begins, seen from the middle.
const AT := Vector3(6.0, 36.0, 2.0)
const TURN_RAD := 0.86
const TAIL_AT := Vector3(-7.5, 2.0, -18.0)
## How far the puzzle's picture is moved so that its body lies on the fish's.
const SHIFT := Vector2(1.0, 16.0)
## The skin's measure: the corners of the box around it, the grid's cell, and the faces the big size keeps.
const SKIN_LOW := Vector3(-28, 16, -26)
const SKIN_HIGH := Vector3(30, 56, 26)
const CELL := 2.2
const SKIN_FACES := 290
## The cream belly is a skin of its own that swells out under the chin, so that its edge stays clean.
const BELLY_AT := Vector3(0.0, -7.0, 3.2)
const BELLY_RADII := Vector3(10.2, 7.4, 11.4)
const BELLY_FACES := 56

## A fin's outline, its root at the left; and the tail's, with its two round lobes.
const FIN: Array[Vector2] = [Vector2(-1.0, -0.5), Vector2(0.4, -1.0), Vector2(1.0, -0.5), Vector2(0.9, 0.5),
	Vector2(0.2, 1.0), Vector2(-1.0, 0.6)]
const TAIL: Array[Vector2] = [Vector2(-1.0, -0.25), Vector2(0.15, -0.95), Vector2(0.65, -1.0), Vector2(1.0, -0.7),
	Vector2(0.62, 0.0), Vector2(1.0, 0.7), Vector2(0.65, 1.0), Vector2(0.15, 0.95), Vector2(-1.0, 0.25)]
## Where the rays of a fin and of the tail end, as shares of its half length and half height.
const FIN_RAYS: Array[Vector2] = [Vector2(0.62, -0.55), Vector2(0.68, 0.0), Vector2(0.3, 0.6)]
const TAIL_RAYS: Array[Vector2] = [Vector2(0.55, -0.72), Vector2(0.38, -0.33), Vector2(0.38, 0.33),
	Vector2(0.55, 0.72)]
## One flank's scales: (toward the head, up, radius).
const SCALES: Array[Vector3] = [Vector3(-4.2, 7.2, 3.0), Vector3(-4.6, 1.8, 3.1), Vector3(-9.0, 4.8, 2.9),
	Vector3(-9.4, -0.2, 2.7), Vector3(-13.4, 2.4, 2.4)]

## The stand and the stage, as the house's; half the width of the box around the toy, and its height.
const PIVOT := Vector3(0.0, 2.6, 0.0)
const GROUND := -28.0
const BASE_HEIGHT := 4.6
const REACH := 32.0
const HEIGHT := 64.0


static func build() -> ModelData:
	var puzzle := Loader.new().load_puzzle("fish")
	var split := Split.new(puzzle, SHIFT)
	var out := ModelData.new()
	out.arrays = _mesh_arrays(puzzle, split)
	var corners: PackedInt32Array = out.arrays[Mesh.ARRAY_INDEX]
	out.triangles = int(corners.size() / 3.0)
	split.parts_into(out)
	out.from_piece_colors = true
	out.pivot = PIVOT
	out.ground = GROUND
	out.base_height = BASE_HEIGHT
	out.bounds = AABB(Vector3(-REACH, -BASE_HEIGHT, -REACH), Vector3(REACH * 2.0, HEIGHT, REACH * 2.0))
	# Nothing turns: what only a trophy has would be tucked inside the fish.
	out.hub = AT
	return out


static func _mesh_arrays(puzzle: Puzzle, split: Split) -> Array:
	var m := Mesher.new()
	var skin := orange_skin()
	skin.most_faces = SKIN_FACES
	skin.lay(m, SKIN_LOW, SKIN_HIGH, CELL)
	belly_skin().lay(m, SKIN_LOW, SKIN_HIGH, CELL)
	_face(m, whole_skin())
	for points in gill_lines():
		m.rod(points, 0.55, ORANGE.darkened(0.25), 4)
	_scales(m)
	_fins(m)
	split.split(m, 0)
	m.part = puzzle.pieces.size()
	Stand.ring_and_grass(m)
	_pond(m)
	_splash(m)
	_plants(m)
	_lily(m)
	_coral(m)
	return m.arrays(_shade.bind(m.part))


static func _shade(at: Vector3, _normal: Vector3, of: int, stand: int) -> float:
	return lerpf(0.86, 1.0, smoothstep(22.0, 36.0, at.y)) if of != stand else 1.0


## The body, the chin and the root of the tail, without the cream belly.
static func orange_skin() -> Carved:
	var turn := Basis(Vector3.UP, TURN_RAD)
	var skin := Carved.new()
	skin.egg(AT, Vector3(12.4, 12.8, 14.0), ORANGE, turn)
	skin.egg(AT + turn * Vector3(0, -3.6, 5.6), Vector3(9.8, 7.6, 9.6), ORANGE.lerp(LIGHT, 0.3), turn)
	skin.limb(AT + turn * Vector3(0, 0.5, -8.0), AT + turn * TAIL_AT, Vector2(8.6, 3.0), ORANGE)
	return skin


## The cream belly alone.
static func belly_skin() -> Carved:
	var skin := Carved.new()
	skin.most_faces = BELLY_FACES
	_belly(skin)
	return skin


## Both skins as one, to find the outermost spot for what lies on the fish.
static func whole_skin() -> Carved:
	var skin := orange_skin()
	_belly(skin)
	return skin


static func _belly(skin: Carved) -> void:
	var turn := Basis(Vector3.UP, TURN_RAD)
	skin.egg(AT + turn * BELLY_AT, BELLY_RADII, CREAM, turn)


## A look at one flank: its z points out of it, side -1 is the flank that faces us.
static func _flank(side: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, TURN_RAD + side * PI / 2.0), AT)


## The curved carved line of the gills on each flank.
static func gill_lines() -> Array[PackedVector3Array]:
	var skin := whole_skin()
	var lines: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		for i in 10:
			var up := lerpf(-6.0, 8.0, i / 9.0)
			var ahead := -0.6 + 2.8 * pow((up - 1.0) / 7.0, 2.0)
			var spot := Face.on(skin, _flank(side), Vector2(-side * ahead, up))
			line.append(spot.origin + spot.basis.z * 0.95)
		lines.append(line)
	return lines


## Big golden eyes, rosy cheeks and an open smile: all painted last.
static func _face(m: Mesher, skin: Carved) -> void:
	var head := Transform3D(Basis(Vector3.UP, TURN_RAD), AT)
	for side: float in [1.0, -1.0]:
		Face.eye(m, Face.on(skin, head, Vector2(5.8 * side, 2.8)), head.basis, side, IRIS)
		m.face = true
		Bits.mark(m, Face.on(skin, head, Vector2(8.6 * side, -3.4)), 1.9, CHEEK, 9)
		m.face = false
	Face.smile(m, skin, head, Vector2(4.8, -3.2), 3.4)


## Where each scale lies, on both flanks, z out of the skin; its radius is the matching entry of SCALES.
static func scale_spots() -> Array[Transform3D]:
	var skin := whole_skin()
	var spots: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for scale: Vector3 in SCALES:
			spots.append(Face.on(skin, _flank(side), Vector2(-side * scale.x, scale.y)))
	return spots


## Carved crescent scales in the winner's color, well proud: flat faces lie up to a unit outside the measured shape.
static func _scales(m: Mesher) -> void:
	var spots := scale_spots()
	m.accent = 1.2
	for i in spots.size():
		var side := -1.0 if i < SCALES.size() else 1.0
		var radius := SCALES[i % SCALES.size()].z
		# A half circle toward the tail, and back through one point that hollows it into a crescent.
		var line := PackedVector2Array([Vector2(side * radius * 0.4, 0)])
		for k in 6:
			var a := PI * 0.5 + PI * k / 5.0
			line.append(Vector2(cos(a) * radius * -side, sin(a) * radius))
		m.place = spots[i]
		m.prism(line, Vector3(-1.0, 1.9, 0.0), LIGHT)
	m.place = Transform3D.IDENTITY
	m.accent = 0.0


## A thick fin with a cut edge and, in the big size, darker rays on both of its faces.
static func _fin(m: Mesher, at: Transform3D, size: Vector3, color: Color, tail := false) -> void:
	Bits.leaf(m, at, size, TAIL if tail else FIN, color)
	if Mesher.small:
		return
	var was := m.place
	m.place = was * at
	for end: Vector2 in (TAIL_RAYS if tail else FIN_RAYS):
		for face: float in [1.0, -1.0]:
			var z := size.z * face
			m.rod([Vector3(-size.x * 0.7, end.y * size.y * 0.15, z), Vector3(end.x * size.x, end.y * size.y, z)],
				0.45, color.darkened(0.22), 4)
	m.place = was


## The tail, the fin on top, the one below and the two at the sides, which wear the winner's color.
static func _fins(m: Mesher) -> void:
	var head := Transform3D(Basis(Vector3.UP, TURN_RAD), AT)
	# Each fin's length runs backward along the fish: its x is the way to the tail.
	var back := Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0))
	var tail := Basis(Vector3.UP, 0.45) * back
	_fin(m, head * Transform3D(tail, TAIL_AT + Vector3(-2.6, 0, -5.0)), Vector3(7.6, 11.0, 1.5), RED, true)
	_fin(m, head * Transform3D(back * Basis(Vector3.BACK, 0.75), Vector3(0, 13.4, -1.6)), Vector3(6.8, 5.0, 1.4), BLUE)
	_fin(m, head * Transform3D(back * Basis(Vector3.BACK, -0.75), Vector3(0, -12.0, -6.0)), Vector3(5.4, 4.0, 1.3), SKY)
	m.accent = 1.0
	for side: float in [1.0, -1.0]:
		var spread := Basis(Vector3.UP, -0.6 * side) * back * Basis(Vector3.BACK, -0.4)
		_fin(m, head * Transform3D(spread, Vector3(13.4 * side, -3.8, -2.6)), Vector3(5.2, 3.8, 1.0), RED)
	m.accent = 0.0


## The pond with a ripple on it and a rim of round stones, fewer in the small size.
static func _pond(m: Mesher) -> void:
	var stones := 7 if Mesher.small else 11
	m.lathe([Vector2(17.5, 0.4), Vector2(17.0, 2.0), Vector2(14.5, 2.2), Vector2(0.0, 2.4)],
		[WATER.darkened(0.15), WATER.lightened(0.25), WATER], 18, true)
	m.lathe([Vector2(12.6, 2.2), Vector2(11.9, 2.65), Vector2(11.2, 2.2)], [FOAM.darkened(0.08)], 18)
	for i in stones:
		var a := TAU * i / stones + 0.2
		var stone := Color("#B8B4AC") if i % 3 else Color("#D8CFC0")
		Bits.stone(m, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 17.8, 1.3, cos(a) * 16.6)),
			Vector3(3.6, 1.9 + 0.3 * (i % 2), 2.6), stone, 6)


## The spout that holds the fish up, with drops curling off it; the small size leaves out the drops' beads.
static func _splash(m: Mesher) -> void:
	m.lathe([Vector2(9.0, 2.0), Vector2(4.8, 5.0), Vector2(3.6, 14.0), Vector2(5.6, 19.0), Vector2(8.8, 23.0),
		Vector2(4.0, 25.0), Vector2(0.0, 25.5)], [WATER, WATER, WATER.lightened(0.15), FOAM, FOAM], 10, true)
	for i in 7:
		var a := TAU * i / 7.0
		var out := Vector3(sin(a), 0, cos(a))
		var high := 10.0 if i % 2 == 0 else 6.5
		m.rod([out * 6.5 + Vector3(0, 2, 0), out * 9.5 + Vector3(0, high, 0), out * 11.8 + Vector3(0, high, 0)],
			1.0, WATER.lightened(0.2), 5)
		if not Mesher.small:
			var bead := Transform3D(Basis.IDENTITY, out * 12.2 + Vector3(0, high - 0.4, 0))
			Bits.stone(m, bead, Vector3(1.6, 2.0, 1.6), FOAM, 5)


## Water grass with cattails at the back and the sides, their heads in the winner's color.
static func _plants(m: Mesher) -> void:
	for blade: Vector4 in [Vector4(-19, -4, 26, -4), Vector4(-22, 3, 16, -3), Vector4(-14, -11, 19, 3),
			Vector4(21, -8, 17, 3)]:
		var path := PackedVector3Array()
		for i in 5:
			var t := i / 4.0
			path.append(Vector3(blade.x + sin(t * 5.0) * 1.4 + blade.w * t, 0.5 + blade.z * t, blade.y))
		m.rod(path, 1.0, LEAF, 5)
		m.accent = 1.12
		var tip := Transform3D(Basis.IDENTITY, path[4] + Vector3(0, 1, 0))
		Bits.stone(m, tip, Vector3(1.8, 3.4, 1.8), LEAF.lightened(0.1), 5)
		m.accent = 0.0


## A lily pad with a flower on the near side of the pond.
static func _lily(m: Mesher) -> void:
	var at := Vector3(8.5, 2.5, 13.0)
	var pad := PackedVector2Array([Vector2.ZERO])
	for i in 11:
		pad.append(Vector2.from_angle(0.5 + i * (TAU - 1.0) / 10.0) * 4.8)
	m.place = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), at)
	m.prism(pad, Vector3(-0.3, 0.5, 0.3), LEAF.lightened(0.12))
	m.place = Transform3D.IDENTITY
	var bloom := at + Vector3(-0.8, 1.4, 0.0)
	for i in 6:
		var turn := Basis(Vector3.UP, TAU * i / 6.0) * Basis(Vector3.RIGHT, -0.45)
		Bits.stone(m, Transform3D(turn, bloom + turn.z * 1.7), Vector3(1.0, 0.55, 1.9), Color("#FFD9E4"), 5)
	Bits.stone(m, Transform3D(Basis.IDENTITY, bloom + Vector3(0, 0.6, 0)), Vector3.ONE, IRIS, 6)


## A branching coral beside the pond, in the winner's color.
static func _coral(m: Mesher) -> void:
	m.accent = 1.0
	var root := Vector3(22.0, 0.5, 4.0)
	m.rod([root, root + Vector3(0, 6, 0), root + Vector3(0.8, 13, 0)], 1.8, CORAL, 6)
	m.rod([root + Vector3(0, 4, 0), root + Vector3(-3.6, 7, 1), root + Vector3(-4.0, 11, 1)], 1.4, CORAL, 5)
	m.rod([root + Vector3(0, 6, 0), root + Vector3(3.4, 9, -1), root + Vector3(3.8, 13, -1)], 1.4, CORAL, 5)
	for tip: Vector3 in [Vector3(0.8, 13, 0), Vector3(-4.0, 11, 1), Vector3(3.8, 13, -1)]:
		Bits.stone(m, Transform3D(Basis.IDENTITY, root + tip), Vector3(2.0, 2.0, 2.0), CORAL.lightened(0.15), 6)
	m.accent = 0.0
