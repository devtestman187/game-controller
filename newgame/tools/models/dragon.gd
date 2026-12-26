## The builder of the finished dragon of Shape Race: a friendly blue dragon rearing up on its hind legs, both front paws
## lifted, its purple wings spread wide, the tail curled round in front, the head high and turned to us with a happy smile;
## golden horns and a scarf in the winner's color. tools/build_model.gd saves what build() gives as
## data/shape/models/dragon.res; this file is not in the app.
## One unit is one unit of the puzzle: the picture is centered on x = 0 with its foot at y = 0, the front is +z, so
## that every part of the toy stands near where its piece lies (piece_split.gd).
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
const DragonMouth := preload("res://tools/models/dragon_mouth.gd")

const BLUE := Color("#3F9BDC")
const BELLY := Color("#FFE3A6")
const PURPLE := Color("#A66CFF")
const YELLOW := Color("#F7C21E")
const ORANGE := Color("#F08A3C")
const RED := Color("#D8432F")
const CREAM := Color("#FFF6E3")
const IRIS := Color("#E09A16")
const BROW := Color("#1C4E78")
const CHEEK := Color("#FF8FA6")
const NOSTRIL := Color("#1F5A86")
## The mouth and its tongue, as the face kit paints them.
const MOUTH := Face.MOUTH
const TONGUE := Face.TONGUE

## The head's middle, high at the right, and how far it turns from the front toward the right.
const HEAD_AT := Vector3(15.5, 44.0, 3.5)
const HEAD_TURN_RAD := 0.2
## The chin's faces: lower than this from the head's middle, and no further than this from the lower jaw.
const CHIN_UNDER := -5.5
const CHIN_NEAR := 1.0
## The skin's measure: the corners of the box around every limb, the grid's cell, and the faces the big size keeps.
const SKIN_LOW := Vector3(-33, -3, -18)
const SKIN_HIGH := Vector3(30, 61, 24)
const CELL := 2.0
const SKIN_FACES := 324
## The cream belly is a skin of its own, slimmer than the blue and sunk toward us, so that only its front shows, with a
## clean edge. Its path, throat to between the legs: each a middle and the radius of the blue around it.
const BELLY_SUNK := Vector3(0.4, -1.0, 2.8)
const BELLY_SLIM := 0.8
const BELLY_FACES := 84
const BELLY_PATH: Array[Vector4] = [Vector4(13.0, 40.0, 4.0, 5.4), Vector4(8.0, 33.0, 2.5, 6.2),
	Vector4(2.0, 26.0, 1.5, 9.4), Vector4(-4.0, 18.0, 0.5, 9.8), Vector4(-6.5, 11.0, 0.0, 8.0)]
## A rib keeps this far out of the blue skin: further than its own radius of 0.45.
const RIB_CLEAR := 0.5
## A leaf's corners, for the ears and the tail's tip.
const LEAF: Array[Vector2] = [Vector2(-0.6, -1.0), Vector2(0.6, -1.0), Vector2(1.0, -0.1), Vector2(0.45, 0.75),
	Vector2(-0.1, 1.0), Vector2(-0.8, 0.4), Vector2(-1.0, -0.3)]
## Where each wing grows out of the back, and a wing's wrist and finger tips from there, for the left one.
const WING_ROOT := Vector3(4.0, 29.0, -6.0)
const WRIST := Vector2(-13.0, 24.0)
const TIPS: Array[Vector2] = [Vector2(-26.5, 35.0), Vector2(-27.0, 20.0), Vector2(-21.0, 7.0)]

## The tail lies at the picture's left end, which the stand's first turn swings back: with the kit's deeper back it
## would dip through the board while the pieces thicken.
const TAIL_BACK_THICK := Vector2(-2.0, 8.0)
## The stand and the stage, as the house's.
const PIVOT := Vector3(0.0, 2.6, 0.0)
const GROUND := -28.0
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy (the wings reach past the ring), and its height.
const REACH := 40.0
const HEIGHT := 72.0
## Nothing turns: what only a trophy has would be tucked here, inside the chest.
const HUB := Vector3(0.0, 22.0, 4.0)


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
	for points in rib_lines():
		m.rod(points, 0.45, BELLY.darkened(0.2), 4)
	var head := Transform3D(Basis(Vector3.UP, HEAD_TURN_RAD), HEAD_AT)
	_face(m, skin, head)
	_horns_and_ears(m, head)
	_spikes(m, skin)
	_scarf(m)
	_claws(m)
	split.split(m, 0)
	_chin_to_jaw(m, puzzle, split)
	# Both wings grow out of the one wing piece; by their places the right one would go to the head and the neck.
	for i in puzzle.pieces.size():
		if puzzle.pieces[i].id == "wing":
			m.part = i
	for side: float in [-1.0, 1.0]:
		_wing(m, side)
	m.part = puzzle.pieces.size()
	_base(m)
	return m.arrays(_shade.bind(m.part))


## The chin goes with the jaw piece: by their places alone its faces would go to the muzzle's pieces.
static func _chin_to_jaw(m: Mesher, puzzle: Puzzle, split: Split) -> void:
	var jaw := 0
	for i in puzzle.pieces.size():
		if puzzle.pieces[i].id == "jaw":
			jaw = i
	var chin := jaw_skin()
	var back := Basis(Vector3.UP, HEAD_TURN_RAD).inverse()
	m.part_by_face(0, func(at: Vector3) -> int:
		var low := (back * (at - HEAD_AT)).y < CHIN_UNDER
		return jaw if low and chin.far(at) < CHIN_NEAR else split.part_at(at))


## The baked soft shade: darker toward the feet, and on the grass under the dragon.
static func _shade(at: Vector3, normal: Vector3, of: int, stand: int) -> float:
	if of != stand:
		return lerpf(0.82, 1.0, smoothstep(0.4, 9.0, at.y))
	if normal.y > 0.7 and at.y > 0.3 and at.y < 0.7:
		return lerpf(0.72, 1.0, smoothstep(8.0, 20.0, Vector2(at.x, at.z).length()))
	return 1.0


## The hips low at the left and the chest up to the right, the hind legs, the two front paws held up and the tail
## curled round in front.
static func _body(skin: Carved) -> void:
	skin.egg(Vector3(-7.0, 13.5, -1.0), Vector3(10.0, 9.5, 9.5), BLUE)
	skin.limb(Vector3(-6.0, 15.0, -0.5), Vector3(2.0, 27.0, 1.5), Vector2(9.8, 9.2), BLUE)
	skin.limb(Vector3(3.0, 28.0, 1.5), HEAD_AT + Vector3(-1.0, -5.0, -1.5), Vector2(7.4, 5.4), BLUE)
	for side: float in [1.0, -1.0]:
		var hip := Vector3(-6.0 + 6.0 * side - 3.0, 12.0, 7.6 * side)
		skin.egg(hip, Vector3(6.4, 8.0, 5.0), BLUE)
		skin.limb(hip + Vector3(0, -3.0, 1.0), hip + Vector3(1.5, -9.0, 2.0), Vector2(4.4, 3.6), BLUE)
		skin.egg(hip + Vector3(4.0, -9.4, 2.4), Vector3(6.4, 2.7, 4.8), BLUE)
		# The paws are held up at both sides of the belly.
		var shoulder := Vector3(2.0 + 7.0 * side, 29.0, 4.0)
		var elbow := Vector3(3.0 + 12.0 * side, 22.0, 9.0)
		var paw := Vector3(3.0 + 11.5 * side, 23.5, 13.5)
		skin.limb(shoulder, elbow, Vector2(3.9, 3.0), BLUE)
		skin.limb(elbow, paw, Vector2(3.0, 2.8), BLUE)
		skin.egg(paw, Vector3(4.4, 3.8, 3.8), BLUE.lightened(0.14))
	var tail: Array[Vector3] = [Vector3(-12, 11, -2), Vector3(-21, 6, -1), Vector3(-22, 3.5, 9),
		Vector3(-18, 2.8, 15), Vector3(-12, 2.5, 17), Vector3(-7, 2.5, 17.5)]
	var thick: Array[float] = [6.0, 4.6, 3.8, 3.0, 2.3, 1.5]
	for i in 5:
		skin.limb(tail[i], tail[i + 1], Vector2(thick[i], thick[i + 1]), BLUE)


## The skin without the cream belly: the body and the head's skull, upper muzzle and, close under it for the open mouth,
## lower jaw.
static func blue_skin() -> Carved:
	var skin := Carved.new()
	_body(skin)
	_skull(skin)
	_muzzle(skin)
	_jaw(skin)
	return skin


## The head alone, its muzzle alone and its lower jaw alone, so that they can be measured.
static func head_skin() -> Carved:
	var skin := Carved.new()
	_skull(skin)
	_muzzle(skin)
	_jaw(skin)
	return skin


static func muzzle_skin() -> Carved:
	var skin := Carved.new()
	_muzzle(skin)
	return skin


static func jaw_skin() -> Carved:
	var skin := Carved.new()
	_jaw(skin)
	return skin


static func _skull(skin: Carved) -> void:
	var turn := Basis(Vector3.UP, HEAD_TURN_RAD)
	skin.egg(HEAD_AT + Vector3(0, 1.5, 0), Vector3(10.6, 9.6, 9.4), BLUE, turn)


static func _muzzle(skin: Carved) -> void:
	var turn := Basis(Vector3.UP, HEAD_TURN_RAD)
	skin.egg(HEAD_AT + turn * Vector3(0, -2.6, 7.0), Vector3(7.8, 4.4, 6.0), BLUE.lightened(0.07), turn)


## Shallow and close under the muzzle, its front rounding into it.
static func _jaw(skin: Carved) -> void:
	var turn := Basis(Vector3.UP, HEAD_TURN_RAD)
	skin.egg(HEAD_AT + turn * Vector3(0, -6.6, 6.0), Vector3(6.0, 2.5, 5.6), BLUE, turn)


## The cream belly alone.
static func belly_skin() -> Carved:
	var skin := Carved.new()
	skin.most_faces = BELLY_FACES
	for i in BELLY_PATH.size() - 1:
		var a := BELLY_PATH[i]
		var b := BELLY_PATH[i + 1]
		skin.limb(Vector3(a.x, a.y, a.z) + BELLY_SUNK, Vector3(b.x, b.y, b.z) + BELLY_SUNK,
			Vector2(a.w, b.w) * BELLY_SLIM, BELLY)
	return skin


## The carved ribs across the belly, each an arc over its front, square to the way the body rises; a rib stops where a
## paw or the blue stands before it. Each is placed by (which stretch of the path, how far along it).
static func rib_lines() -> Array[PackedVector3Array]:
	var belly := belly_skin()
	var blue := blue_skin()
	var lines: Array[PackedVector3Array] = []
	for rib: Vector2 in [Vector2(0, 0.6), Vector2(1, 0.3), Vector2(1, 0.9), Vector2(2, 0.45), Vector2(2, 0.95),
			Vector2(3, 0.5)]:
		var a := BELLY_PATH[int(rib.x)]
		var b := BELLY_PATH[int(rib.x) + 1]
		var middle := Vector3(a.x, a.y, a.z).lerp(Vector3(b.x, b.y, b.z), rib.y) + BELLY_SUNK
		var along := Vector3(a.x - b.x, a.y - b.y, a.z - b.z).normalized()
		var front := (Vector3.BACK - along * along.dot(Vector3.BACK)).normalized()
		var aside := along.cross(front)
		var line := PackedVector3Array()
		for i in 13:
			var angle := lerpf(-0.8, 0.8, i / 12.0)
			var way := front * cos(angle) + aside * sin(angle)
			var spot := belly.touch(middle + way * 24.0, -way)
			var point := spot.origin + spot.basis.z * 0.45
			if blue.far(point) >= RIB_CLEAR:
				line.append(point)
				continue
			if line.size() > 1:
				lines.append(line)
			line = PackedVector3Array()
		if line.size() > 1:
			lines.append(line)
	return lines


## Big golden eyes under raised brows, two nostrils, rosy cheeks and a small open smile with a tongue and no teeth: all
## painted last.
static func _face(m: Mesher, skin: Carved, head: Transform3D) -> void:
	for side: float in [1.0, -1.0]:
		Face.eye(m, Face.on(skin, head, Vector2(4.9 * side, 3.6)), head.basis, side, IRIS)
		m.face = true
		var brow := PackedVector3Array()
		for at: Vector2 in [Vector2(2.2, 9.0), Vector2(4.6, 9.2), Vector2(6.8, 8.2)]:
			var spot := Face.on(skin, head, Vector2(at.x * side, at.y))
			brow.append(spot.origin + spot.basis.z * 0.7)
		m.rod(brow, 0.6, BROW, 4)
		Bits.mark(m, Face.on(skin, head, Vector2(2.0 * side, -0.8)), 0.8, NOSTRIL, 7)
		Bits.mark(m, Face.on(skin, head, Vector2(8.0 * side, -2.4)), 1.7, CHEEK, 9)
		m.face = false
	DragonMouth.lay(m, skin, head)


## Two golden horns with a ring at the foot, and two purple ears.
static func _horns_and_ears(m: Mesher, head: Transform3D) -> void:
	for side: float in [1.0, -1.0]:
		var foot := head * Vector3(5.4 * side, 8.6, -0.5)
		var way := head.basis * Vector3(2.4 * side, 8.6, 0.0)
		Bits.horn(m, foot, way, 3.0, YELLOW)
		Bits.horn(m, foot + way * 0.12, way * 0.22, 3.2, YELLOW.darkened(0.16))
		var ear := head * Transform3D(Basis(Vector3.BACK, -0.9 * side), Vector3(11.4 * side, 3.0, -1.5))
		Bits.leaf(m, ear, Vector3(3.0 * side, 4.8, 1.2), LEAF, PURPLE)


## A wing spread out and up from the back: thick flat cloth between an arm and three fingers of square wood.
static func _wing(m: Mesher, side: float) -> void:
	var mirror := Vector2(-side, 1.0)
	m.place = Transform3D(Basis(Vector3.UP, -0.16 * side), Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z))
	var wrist := WRIST * mirror
	var line := PackedVector2Array([Vector2.ZERO, wrist, TIPS[0] * mirror])
	for i in 3:
		var next := TIPS[i + 1] * mirror if i < 2 else Vector2(0, -4.0)
		line.append(((TIPS[i] * mirror + next) * 0.5).lerp(wrist, 0.24))
		line.append(next)
	m.prism(line, Vector3(-0.6, 0.6, 0.4), PURPLE.lightened(0.28), true)
	m.accent = 1.0
	_bone(m, Vector2(0, -2.0), wrist, 3.4)
	for tip in TIPS:
		_bone(m, wrist, tip * mirror, 2.4)
	Bits.stone(m, Transform3D(Basis.IDENTITY, Vector3(wrist.x, wrist.y, 0)), Vector3(2.1, 2.1, 1.9), PURPLE, 6)
	m.accent = 0.0
	Bits.horn(m, Vector3(wrist.x, wrist.y + 1.2, 0), Vector3(side * 1.0, 3.6, 0), 1.1, CREAM)
	m.place = Transform3D.IDENTITY


static func _bone(m: Mesher, a: Vector2, b: Vector2, wide: float) -> void:
	var across := (b - a).normalized().orthogonal() * wide * 0.5
	m.prism([a + across, b + across * 0.55, b - across * 0.55, a - across], Vector3(-1.3, 1.3, 0.5), PURPLE, true)


## Orange spikes down the back of the head, the neck and the back, and the leaf at the tail's end.
static func _spikes(m: Mesher, skin: Carved) -> void:
	# Each is (from x, from y, way's lean to the left in radians, size), looking from outside toward that point.
	for spike: Vector4 in [Vector4(9, 47, 1.0, 2.5), Vector4(8, 37, 1.1, 2.5), Vector4(1, 28, 0.95, 2.7),
			Vector4(-6, 17, 0.85, 2.6), Vector4(-10, 12, 1.0, 2.2)]:
		var way := Vector3(-sin(spike.z), cos(spike.z), 0)
		var at := skin.touch(Vector3(spike.x, spike.y, -1.0) + way * 30.0, -way)
		Bits.horn(m, at.origin, way * spike.w * 1.9, spike.w, ORANGE)
	Bits.leaf(m, Transform3D(Basis(Vector3.BACK, -1.4), Vector3(-4.6, 2.9, 17.6)), Vector3(2.5, 3.4, 1.4), LEAF,
		ORANGE)


## The scarf around the neck, low enough for air under the chin, its knot and two hanging ends, in the winner's color.
static func _scarf(m: Mesher) -> void:
	m.accent = 1.0
	Bits.collar(m, Transform3D(Basis(Vector3.BACK, -0.6), Vector3(8.4, 33.3, 4.7)), 7.9, 2.8, RED)
	Bits.stone(m, Transform3D(Basis.IDENTITY, Vector3(7.0, 30.5, 11.0)), Vector3(2.7, 2.5, 2.2), RED, 6)
	for end: Vector2 in [Vector2(0.2, 9.4), Vector2(-0.55, 11.8)]:
		m.place = Transform3D(Basis(Vector3.BACK, end.x), Vector3(7.0, 30.1, 13.0 + end.x))
		m.prism([Vector2(-1.4, 0), Vector2(1.4, 0), Vector2(2.4, -end.y), Vector2(-2.0, 0.6 - end.y)],
			Vector3(-0.8, 0.9, 0.5), RED, true)
	m.place = Transform3D.IDENTITY
	m.accent = 0.0


## Three cream claws on each foot and on each lifted paw.
static func _claws(m: Mesher) -> void:
	for foot: Vector3 in [Vector3(2.4, 1.9, 11.0), Vector3(-9.6, 1.9, -4.2)]:
		Bits.claws(m, foot, Vector2(0.75, 0.66), 1.3, CREAM)
	for side: float in [1.0, -1.0]:
		Bits.claws(m, Vector3(3.0 + 11.5 * side, 21.4, 15.3), Vector2(0.2 * side, 1.0), 1.1, CREAM)


## The stand with its grass, a few stones and daisies.
static func _base(m: Mesher) -> void:
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	for at: Vector2 in [Vector2(20.5, 2.0), Vector2(15.0, 13.0), Vector2(-6.0, -18.0)]:
		Props.daisy(m, at)
	for stone: Vector3 in [Vector3(17.0, 2.2, -10.0), Vector3(19.0, 1.6, 8.0)]:
		Bits.stone(m, Transform3D(Basis(Vector3.UP, stone.x), Vector3(stone.x, 0.9, stone.z)),
			Vector3(stone.y, stone.y * 0.7, stone.y), Palette.SAND)
