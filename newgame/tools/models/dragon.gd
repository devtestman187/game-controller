## The builder of the finished dragon of Shape Race: a carved, friendly blue dragon with a large head that looks out of
## the picture, purple wings, golden horns and a scarf in the winner's color. tools/build_model.gd saves what build()
## gives as data/shape/models/dragon.res, which is what the game loads; this file is not in the app.
## One unit is one unit of the puzzle: the picture is centered on x = 0 with its foot at y = 0, the front is +z, so
## that every part of the toy stands where its piece lies (piece_split.gd).
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Props := preload("res://tools/models/kit/props.gd")
const Carved := preload("res://tools/models/kit/carved_skin.gd")
const Split := preload("res://tools/models/kit/piece_split.gd")
const Bits := preload("res://tools/models/kit/carved_bits.gd")
const Face := preload("res://tools/models/kit/face_bits.gd")

const BLUE := Color("#3F9BDC")
const BELLY := Color("#FFE3A6")
const PURPLE := Color("#A66CFF")
const YELLOW := Color("#F7C21E")
const ORANGE := Color("#F08A3C")
const RED := Color("#D8432F")
const CREAM := Color("#FFF6E3")
const IRIS := Color("#4FB56A")
const CHEEK := Color("#FF8FA6")
const NOSTRIL := Color("#1F5A86")

## The head's middle, high at the right as in the picture, and how far it turns from the front toward its snout's side.
const HEAD_AT := Vector3(20.0, 40.0, 3.0)
const HEAD_TURN_RAD := 0.42
## The skin's measure: the corners of the box around every limb, the grid's cell, and the faces the big size keeps.
const SKIN_LOW := Vector3(-36, -3, -22)
const SKIN_HIGH := Vector3(37, 56, 24)
const CELL := 2.2
const SKIN_FACES := 418
## The cream belly is a skin of its own that swells out of the chest, toward the front right: where it crosses the
## blue skin is its edge, clean however large the faces are. Colored as one skin, the edge broke into wedges.
const BELLY_AT := Vector3(6.6, 17.0, 4.4)
const BELLY_TURN_RAD := 0.45
const BELLY_RADII := Vector3(7.2, 10.0, 7.6)
const BELLY_FACES := 56
## A rib keeps this far out of the blue skin: further than its own radius of 0.45.
const RIB_CLEAR := 0.5
## How much further forward the near front leg stands than the far one.
const NEAR_STEP := 5.2
## A leaf's corners, for the ears and the tail's tip.
const LEAF: Array[Vector2] = [Vector2(-0.6, -1.0), Vector2(0.6, -1.0), Vector2(1.0, -0.1), Vector2(0.45, 0.75),
	Vector2(-0.1, 1.0), Vector2(-0.8, 0.4), Vector2(-1.0, -0.3)]

## The tail lies at the picture's left end, which the stand's first turn swings back: with the kit's deeper back it
## would dip through the board while the pieces thicken.
const TAIL_BACK_THICK := Vector2(-2.0, 8.0)
## The stand and the stage, as the house's.
const PIVOT := Vector3(0.0, 2.6, 0.0)
const GROUND := -28.0
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy (the tail and the ear reach past the ring), and its height.
const REACH := 40.0
const HEIGHT := 70.0
## Nothing turns: what only a trophy has would be tucked here, inside the chest.
const HUB := Vector3(0.0, 18.0, 8.0)


static func build() -> ModelData:
	var puzzle := Loader.new().load_puzzle("dragon")
	var split := Split.new(puzzle)
	var out := ModelData.new()
	out.arrays = _mesh_arrays(puzzle, split)
	var corners: PackedInt32Array = out.arrays[Mesh.ARRAY_INDEX]
	out.triangles = int(corners.size() / 3.0)
	split.parts_into(out)
	out.back_thick[out.parts.find("tail")] = TAIL_BACK_THICK
	out.from_piece_colors = true
	out.pivot = PIVOT
	out.ground = GROUND
	out.base_height = BASE_HEIGHT
	out.bounds = AABB(Vector3(-REACH, -BASE_HEIGHT, -REACH), Vector3(REACH * 2.0, HEIGHT, REACH * 2.0))
	out.hub = HUB
	return out


static func _mesh_arrays(puzzle: Puzzle, split: Split) -> Array:
	var m := Mesher.new()
	var skin := blue_skin()
	skin.most_faces = SKIN_FACES
	skin.lay(m, SKIN_LOW, SKIN_HIGH, CELL)
	belly_skin().lay(m, SKIN_LOW, SKIN_HIGH, CELL)
	_ribs(m)
	var head := Transform3D(Basis(Vector3.UP, HEAD_TURN_RAD), HEAD_AT)
	_face(m, skin, head)
	_horns_and_ears(m, head)
	for side: float in [1.0, -1.0]:
		_wing(m, side)
	_spikes(m, skin)
	_scarf(m)
	_claws(m)
	split.split(m, 0)
	m.part = puzzle.pieces.size()
	_base(m)
	return m.arrays(_shade.bind(m.part))


## The baked soft shade: darker toward the feet, and on the grass under the dragon.
static func _shade(at: Vector3, normal: Vector3, of: int, stand: int) -> float:
	if of != stand:
		return lerpf(0.82, 1.0, smoothstep(0.4, 9.0, at.y))
	if normal.y > 0.7 and at.y > 0.3 and at.y < 0.7:
		return lerpf(0.72, 1.0, smoothstep(8.0, 20.0, Vector2(at.x, at.z).length()))
	return 1.0


## The body, the chest, the neck, four legs and the tail that curls up at the left.
static func _body(skin: Carved) -> void:
	skin.egg(Vector3(-5.5, 17.0, 0), Vector3(11.5, 10.5, 10.0), BLUE)
	skin.egg(Vector3(4.0, 19.5, 1.5), Vector3(9.5, 11.5, 9.0), BLUE)
	skin.limb(Vector3(7.0, 23.0, 2.0), HEAD_AT - Vector3(1.5, 7.0, 1.0), Vector2(7.0, 5.8), BLUE)
	for side: float in [1.0, -1.0]:
		var z := 8.2 * side + (0.6 if side > 0.0 else 1.6)
		# The near leg steps further forward than the far one and stands beside the belly, so that it reads as a leg.
		var shoulder := Vector3(12.8, 13.0, z) if side > 0.0 else Vector3(7.0, 14.0, z * 0.8)
		var ahead := NEAR_STEP if side > 0.0 else 0.0
		skin.limb(shoulder, Vector3(8.5 + ahead, 3.6, z), Vector2(4.6, 3.9), BLUE)
		skin.egg(Vector3(9.8 + ahead, 2.6, z + 1.6), Vector3(4.8, 2.7, 4.8), BLUE)
		skin.egg(Vector3(-10.5, 12.0, 7.6 * side), Vector3(7.5, 8.2, 4.8), BLUE)
		skin.egg(Vector3(-9.5, 2.6, 9.4 * side), Vector3(5.2, 2.7, 5.4), BLUE)
	var tail: Array[Vector3] = [Vector3(-13, 14, -1), Vector3(-22, 9, -1), Vector3(-29, 10.5, 0),
		Vector3(-31.5, 17, 1), Vector3(-28, 23, 2)]
	var thick: Array[float] = [6.6, 4.9, 3.9, 3.2, 2.5]
	for i in 4:
		skin.limb(tail[i], tail[i + 1], Vector2(thick[i], thick[i + 1]), BLUE)


static func _head_skin(skin: Carved) -> void:
	var turn := Basis(Vector3.UP, HEAD_TURN_RAD)
	skin.egg(HEAD_AT + Vector3(0, 1.5, 0), Vector3(12.0, 10.8, 11.0), BLUE, turn)
	skin.egg(HEAD_AT + turn * Vector3(0, -4.2, 6.6), Vector3(8.6, 5.6, 7.0), BLUE.lightened(0.07), turn)
	for side: float in [1.0, -1.0]:
		skin.egg(HEAD_AT + turn * Vector3(7.0 * side, -3.6, 3.6), Vector3(4.8, 4.8, 5.0), BLUE, turn)


## The skin without the cream belly.
static func blue_skin() -> Carved:
	var skin := Carved.new()
	_body(skin)
	_head_skin(skin)
	return skin


## The cream belly alone.
static func belly_skin() -> Carved:
	var skin := Carved.new()
	skin.most_faces = BELLY_FACES
	skin.egg(BELLY_AT, BELLY_RADII, BELLY, Basis(Vector3.UP, BELLY_TURN_RAD))
	return skin


## The carved ribs across the belly, each a line of points that stops where the leg or the chest stands before it.
static func rib_lines() -> Array[PackedVector3Array]:
	var belly := belly_skin()
	var blue := blue_skin()
	var lines: Array[PackedVector3Array] = []
	for row: float in [-4.0, -0.5, 3.0]:
		var line := PackedVector3Array()
		for i in 13:
			var from := Basis(Vector3.UP, BELLY_TURN_RAD + lerpf(-0.55, 0.55, i / 12.0))
			var spot := belly.touch(BELLY_AT + Vector3(0, row, 0) + from.z * 24.0, -from.z)
			var point := spot.origin + spot.basis.z * 0.55
			if blue.far(point) >= RIB_CLEAR:
				line.append(point)
				continue
			if line.size() > 1:
				lines.append(line)
			line = PackedVector3Array()
		if line.size() > 1:
			lines.append(line)
	return lines


static func _ribs(m: Mesher) -> void:
	for points in rib_lines():
		m.rod(points, 0.45, BELLY.darkened(0.2), 4)


## Big eyes, two nostrils, rosy cheeks and an open smile: all painted last.
static func _face(m: Mesher, skin: Carved, head: Transform3D) -> void:
	for side: float in [1.0, -1.0]:
		Face.eye(m, Face.on(skin, head, Vector2(5.4 * side, 2.6)), head.basis, side, IRIS)
		m.face = true
		Bits.mark(m, Face.on(skin, head, Vector2(1.8 * side, -2.1)), 0.75, NOSTRIL, 7)
		Bits.mark(m, Face.on(skin, head, Vector2(8.3 * side, -3.6)), 1.8, CHEEK, 9)
		m.face = false
	Face.smile(m, skin, head, Vector2(4.8, -4.2), 3.0)


## Two golden horns with a ring at the foot, and two purple ears.
static func _horns_and_ears(m: Mesher, head: Transform3D) -> void:
	for side: float in [1.0, -1.0]:
		var foot := head * Vector3(6.4 * side, 9.2, -0.5)
		var way := head.basis * Vector3(3.0 * side, 9.8, 0.0)
		Bits.horn(m, foot, way, 3.3, YELLOW)
		Bits.horn(m, foot + way * 0.12, way * 0.22, 3.5, YELLOW.darkened(0.16))
		var ear := head * Transform3D(Basis(Vector3.BACK, 0.35 * side), Vector3(13.0 * side, 2.8, -1.5))
		Bits.leaf(m, ear, Vector3(3.6 * side, 3.0, 1.2), LEAF, PURPLE)


## A wing above the back: thick flat cloth between an arm and three fingers of square wood.
static func _wing(m: Mesher, side: float) -> void:
	m.place = Transform3D(Basis(Vector3.UP, 0.42 * side) * Basis(Vector3.RIGHT, 0.2 * side),
		Vector3(0.0, 23.0, 5.5 * side))
	var wrist := Vector2(-4.5, 18.0)
	var tips: Array[Vector2] = [Vector2(-20.0, 20.5), Vector2(-19.5, 9.5), Vector2(-13.0, 1.5)]
	var line := PackedVector2Array([Vector2.ZERO, wrist, tips[0]])
	for i in 3:
		var next := tips[i + 1] if i < 2 else Vector2.ZERO
		line.append(((tips[i] + next) * 0.5).lerp(wrist, 0.26))
		if i < 2:
			line.append(next)
	m.prism(line, Vector3(-0.6, 0.6, 0.4), PURPLE.lightened(0.28), true)
	m.accent = 1.0
	_bone(m, Vector2(0.6, -2.0), wrist, 3.2)
	for tip in tips:
		_bone(m, wrist, tip, 2.2)
	Bits.stone(m, Transform3D(Basis.IDENTITY, Vector3(wrist.x, wrist.y, 0)), Vector3(2.0, 2.0, 1.9), PURPLE, 6)
	m.accent = 0.0
	Bits.horn(m, Vector3(wrist.x, wrist.y + 1.2, 0), Vector3(1.2, 3.4, 0), 1.1, CREAM)
	m.place = Transform3D.IDENTITY


static func _bone(m: Mesher, a: Vector2, b: Vector2, wide: float) -> void:
	var across := (b - a).normalized().orthogonal() * wide * 0.5
	m.prism([a + across, b + across * 0.55, b - across * 0.55, a - across], Vector3(-1.3, 1.3, 0.5), PURPLE, true)


## Orange spikes over the head, down the neck and the back, and the leaf at the tail's end.
static func _spikes(m: Mesher, skin: Carved) -> void:
	# Each is (from x, from y, way's lean to the left in radians, size), looking from outside toward that point.
	for spike: Vector4 in [Vector4(20, 41.5, 0.3, 2.8), Vector4(20, 41.5, 0.85, 2.7), Vector4(20, 41.5, 1.4, 2.4),
			Vector4(11, 26, 0.75, 2.4), Vector4(-8, 18, 0.25, 2.6), Vector4(-13, 16, 0.55, 2.3),
			Vector4(-22, 9, 0.35, 1.8)]:
		var way := Vector3(-sin(spike.z), cos(spike.z), 0)
		var at := skin.touch(Vector3(spike.x, spike.y, 0) + way * 30.0, -way)
		Bits.horn(m, at.origin, way * spike.w * 1.9, spike.w, ORANGE)
	Bits.leaf(m, Transform3D(Basis(Vector3.BACK, -0.6), Vector3(-25.8, 26.0, 2.2)), Vector3(3.8, 4.8, 1.5), LEAF,
		ORANGE)


## The scarf around the neck, its knot and two hanging ends, in the winner's color.
static func _scarf(m: Mesher) -> void:
	m.accent = 1.0
	Bits.collar(m, Transform3D(Basis(Vector3.BACK, -0.6), Vector3(13.6, 29.6, 2.4)), 7.4, 2.1, RED)
	Bits.stone(m, Transform3D(Basis.IDENTITY, Vector3(16.0, 25.6, 9.8)), Vector3(2.7, 2.5, 2.2), RED, 6)
	for end: Vector2 in [Vector2(0.2, 8.8), Vector2(-0.5, 6.6)]:
		m.place = Transform3D(Basis(Vector3.UP, 0.55) * Basis(Vector3.BACK, end.x), Vector3(16.0, 25.0, 10.8 + end.x))
		m.prism([Vector2(-1.4, 0), Vector2(1.4, 0), Vector2(2.6, -end.y), Vector2(-2.2, 0.6 - end.y)],
			Vector3(-0.8, 0.9, 0.5), RED, true)
	m.place = Transform3D.IDENTITY
	m.accent = 0.0


## Three cream claws on each foot that shows them; the far hind foot is behind the body.
static func _claws(m: Mesher) -> void:
	for foot: Vector3 in [Vector3(9.4 + NEAR_STEP, 1.9, 11.0), Vector3(9.4, 1.9, -4.4), Vector3(-9.8, 1.9, 11.6)]:
		Bits.claws(m, foot, Vector2(0.8, 0.6), 1.3, CREAM)


## The stand with its grass, a few stones and daisies.
static func _base(m: Mesher) -> void:
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	for at: Vector2 in [Vector2(20.5, 2.0), Vector2(1.0, 18.0), Vector2(-6.0, -18.0)]:
		Props.daisy(m, at)
	for stone: Vector3 in [Vector3(-18.0, 2.2, 10.0), Vector3(16.0, 1.6, -12.0)]:
		Bits.stone(m, Transform3D(Basis(Vector3.UP, stone.x), Vector3(stone.x, 0.9, stone.z)),
			Vector3(stone.y, stone.y * 0.7, stone.y), Palette.SAND)
