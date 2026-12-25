## The builder of the finished dinosaur of Shape Race: a carved, happy green dinosaur with a long neck, a large head
## that looks out of the picture, thick purple and red plates in the winner's color, a blue neckerchief and a nest of
## eggs beside it. tools/build_model.gd saves what build() gives as data/shape/models/dinosaur.res, which is what the
## game loads; this file is not in the app.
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

const GREEN := Color("#4CBF6B")
const SPOT := Color("#2F9E57")
const BELLY := Color("#FFE9B8")
const PURPLE := Color("#A66CFF")
const RED := Color("#E2503F")
const YELLOW := Color("#F7C21E")
const BLUE := Color("#2E86C1")
const BROWN := Color("#8E5B3A")
const SAND := Color("#C9B48E")
const CREAM := Color("#FFF6E3")
const IRIS := Color("#3F8FD6")
const CHEEK := Color("#FF8FA6")
const NOSTRIL := Color("#1F6B3C")

## The head's middle, high at the right as in the picture, and how far it turns from the front toward its snout's side.
const HEAD_AT := Vector3(18.0, 37.6, 3.5)
const HEAD_TURN_RAD := 0.42
## The skin's measure: the corners of the box around every limb, the grid's cell, and the faces the big size keeps.
const SKIN_LOW := Vector3(-35, -3, -22)
const SKIN_HIGH := Vector3(35, 55, 24)
const CELL := 2.2
const SKIN_FACES := 420
## The cream belly is a skin of its own that swells out of the chest, so that its edge stays clean.
const BELLY_AT := Vector3(2.8, 16.4, 4.2)
const BELLY_TURN_RAD := 0.42
const BELLY_RADII := Vector3(7.6, 10.2, 7.4)
const BELLY_FACES := 56
## A rib keeps this far out of the green skin: further than its own radius of 0.45.
const RIB_CLEAR := 0.5
## A plate's corners: a thick shield with a blunt tip.
const PLATE: Array[Vector2] = [Vector2(-0.7, -1.0), Vector2(0.7, -1.0), Vector2(1.0, 0.0), Vector2(0.35, 1.0),
	Vector2(-0.35, 1.0), Vector2(-1.0, 0.0)]
## The winner's color is shaded a little lighter on every second plate, so that they still differ on a trophy.
const PLATE_ACCENTS: Array[float] = [1.0, 1.18]
const NEST_AT := Vector3(-17.4, 0.4, 14.2)

## The stand and the stage, as the house's.
const PIVOT := Vector3(0.0, 2.6, 0.0)
const GROUND := -28.0
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy (the tail and the snout reach past the ring), and its height.
const REACH := 40.0
const HEIGHT := 70.0
## Nothing turns: what only a trophy has would be tucked here, inside the chest.
const HUB := Vector3(0.0, 18.0, 6.0)


static func build() -> ModelData:
	var puzzle := Loader.new().load_puzzle("dinosaur")
	var split := Split.new(puzzle)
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
	out.hub = HUB
	return out


static func _mesh_arrays(puzzle: Puzzle, split: Split) -> Array:
	var m := Mesher.new()
	var skin := green_skin()
	skin.most_faces = SKIN_FACES
	skin.lay(m, SKIN_LOW, SKIN_HIGH, CELL)
	belly_skin().lay(m, SKIN_LOW, SKIN_HIGH, CELL)
	_ribs(m)
	var head := Transform3D(Basis(Vector3.UP, HEAD_TURN_RAD), HEAD_AT)
	_face(m, skin, head)
	_plates(m, skin)
	_spots(m, skin)
	_neckerchief(m)
	_claws(m)
	split.split(m, 0)
	m.part = puzzle.pieces.size()
	_base(m)
	return m.arrays(_shade.bind(m.part))


## The baked soft shade: darker toward the feet, and on the grass under the dinosaur.
static func _shade(at: Vector3, normal: Vector3, of: int, stand: int) -> float:
	if of != stand:
		return lerpf(0.82, 1.0, smoothstep(0.4, 9.0, at.y))
	if normal.y > 0.7 and at.y > 0.3 and at.y < 0.7:
		return lerpf(0.72, 1.0, smoothstep(8.0, 20.0, Vector2(at.x, at.z).length()))
	return 1.0


## The body, the neck, four legs and the thick tail that curls up at the left.
static func _body(skin: Carved) -> void:
	skin.egg(Vector3(-5.0, 17.0, 0), Vector3(12.5, 11.2, 10.6), GREEN)
	skin.egg(Vector3(3.0, 18.0, 1.0), Vector3(9.0, 10.5, 9.0), GREEN)
	skin.limb(Vector3(5.0, 22.0, 2.0), HEAD_AT - Vector3(1.5, 6.0, 1.0), Vector2(7.4, 5.4), GREEN)
	# The near front leg stands beside the belly, not through it; the far one steps back.
	skin.limb(Vector3(10.0, 14.0, 7.6), Vector3(12.0, 3.6, 9.0), Vector2(4.6, 4.1), GREEN)
	skin.egg(Vector3(12.8, 2.6, 10.2), Vector3(4.8, 2.7, 4.8), GREEN)
	skin.limb(Vector3(4.0, 13.0, -6.2), Vector3(4.6, 3.6, -8.0), Vector2(4.6, 4.1), GREEN)
	skin.egg(Vector3(5.4, 2.6, -7.4), Vector3(4.8, 2.7, 4.8), GREEN)
	for side: float in [1.0, -1.0]:
		skin.egg(Vector3(-11.0, 12.0, 7.6 * side), Vector3(7.0, 8.2, 4.8), GREEN)
		skin.egg(Vector3(-10.0, 2.6, 9.2 * side), Vector3(5.2, 2.7, 5.2), GREEN)
	var tail: Array[Vector3] = [Vector3(-13, 14, -1), Vector3(-20, 10, -1), Vector3(-25.5, 11, 0),
		Vector3(-28, 16.5, 1), Vector3(-25.5, 22, 2)]
	var thick: Array[float] = [7.6, 5.4, 3.9, 2.8, 1.6]
	for i in 4:
		skin.limb(tail[i], tail[i + 1], Vector2(thick[i], thick[i + 1]), GREEN)


static func _head_skin(skin: Carved) -> void:
	var turn := Basis(Vector3.UP, HEAD_TURN_RAD)
	skin.egg(HEAD_AT + Vector3(0, 1.2, 0), Vector3(11.6, 10.5, 10.6), GREEN, turn)
	skin.egg(HEAD_AT + turn * Vector3(0, -4.4, 6.8), Vector3(8.8, 5.8, 7.2), GREEN.lerp(YELLOW, 0.3), turn)
	for side: float in [1.0, -1.0]:
		skin.egg(HEAD_AT + turn * Vector3(6.6 * side, -3.8, 3.4), Vector3(4.8, 4.8, 5.0), GREEN, turn)


## The skin without the cream belly.
static func green_skin() -> Carved:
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


## The carved ribs across the belly, each a line of points that stops where a leg or the chest stands before it.
static func rib_lines() -> Array[PackedVector3Array]:
	var belly := belly_skin()
	var green := green_skin()
	var lines: Array[PackedVector3Array] = []
	for row: float in [-4.4, -0.8, 2.8]:
		var line := PackedVector3Array()
		for i in 13:
			var from := Basis(Vector3.UP, BELLY_TURN_RAD + lerpf(-0.55, 0.55, i / 12.0))
			var spot := belly.touch(BELLY_AT + Vector3(0, row, 0) + from.z * 24.0, -from.z)
			var point := spot.origin + spot.basis.z * 0.55
			if green.far(point) >= RIB_CLEAR:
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
		Face.eye(m, Face.on(skin, head, Vector2(5.5 * side, 2.4)), head.basis, side, IRIS)
		m.face = true
		Bits.mark(m, Face.on(skin, head, Vector2(2.1 * side, -2.2)), 0.75, NOSTRIL, 7)
		Bits.mark(m, Face.on(skin, head, Vector2(8.4 * side, -3.8)), 1.8, CHEEK, 9)
		m.face = false
	Face.smile(m, skin, head, Vector2(4.8, -4.5), 3.0)


## Thick plates from the top of the head down to the tail, purple and red in turn, in the winner's color.
static func _plates(m: Mesher, skin: Carved) -> void:
	var places: Array[Transform3D] = []
	var sizes: Array[float] = []
	for over: Vector2 in [Vector2(0.25, 2.8), Vector2(0.9, 3.2)]:
		var up := Basis(Vector3.UP, HEAD_TURN_RAD) * Vector3(-0.25, cos(over.x), -sin(over.x))
		places.append(_plate_at(skin, HEAD_AT, up))
		sizes.append(over.y)
	for neck: Vector3 in [Vector3(13.0, 31.0, 3.8), Vector3(8.0, 25.0, 4.6)]:
		places.append(_plate_at(skin, Vector3(neck.x, neck.y, 0), Vector3(-0.72, 0.7, 0)))
		sizes.append(neck.z)
	for back: Vector2 in [Vector2(-4.5, 5.2), Vector2(-12.0, 4.4), Vector2(-18.5, 3.2)]:
		places.append(_plate_at(skin, Vector3(back.x, 14.0, -0.5), Vector3.UP))
		sizes.append(back.y)
	for i in places.size():
		m.accent = PLATE_ACCENTS[i % 2]
		var size := sizes[i]
		Bits.leaf(m, places[i].translated_local(Vector3(0, size * 0.65, 0)), Vector3(size * 0.95, size * 1.1, 1.5), PLATE,
			PURPLE if i % 2 == 0 else RED)
	m.accent = 0.0


## Where a plate stands: on the skin, seen from "up" toward this point, leaning as the skin does but flat to the front.
static func _plate_at(skin: Carved, toward: Vector3, up: Vector3) -> Transform3D:
	var spot := skin.touch(toward + up * 30.0, -up)
	var lean := spot.basis.z + up
	var y := Vector3(lean.x, lean.y, 0).normalized()
	return Transform3D(Basis(y.cross(Vector3.BACK), y, Vector3.BACK), spot.origin)


## Darker round spots on the flank that faces us.
static func _spots(m: Mesher, skin: Carved) -> void:
	for spot: Vector3 in [Vector3(-10.0, 21.5, 2.4), Vector3(-4.8, 24.0, 1.6), Vector3(-14.4, 16.0, 1.5)]:
		var from := Transform3D(Basis(Vector3.UP, -0.2), Vector3(spot.x, spot.y, 0))
		Bits.mark(m, Face.on(skin, from, Vector2.ZERO), spot.z, SPOT)


## A blue neckerchief: a roll around the neck and a pointed cloth in front.
static func _neckerchief(m: Mesher) -> void:
	Bits.collar(m, Transform3D(Basis(Vector3.BACK, -0.75), Vector3(10.8, 28.0, 2.8)), 7.0, 1.7, BLUE)
	m.place = Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, -0.12), Vector3(13.2, 26.0, 10.6))
	m.prism([Vector2(-4.6, 0.8), Vector2(4.6, 0.8), Vector2(0.9, -6.6), Vector2(-0.9, -6.6)], Vector3(-0.6, 1.1, 0.5),
		BLUE, true)
	m.place = Transform3D.IDENTITY


## Three cream claws on each foot that shows them; the far hind foot is behind the body.
static func _claws(m: Mesher) -> void:
	for foot: Vector3 in [Vector3(13.2, 1.9, 11.4), Vector3(5.8, 1.9, -6.4), Vector3(-9.6, 1.9, 11.4)]:
		Bits.claws(m, foot, Vector2(0.55, 0.84), 1.4, CREAM)


## The stand with its grass, the nest, a few stones and daisies.
static func _base(m: Mesher) -> void:
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	_nest(m)
	for at: Vector2 in [Vector2(21.0, 5.0), Vector2(1.0, 19.0), Vector2(-6.0, -18.0)]:
		Props.daisy(m, at)
	for stone: Vector3 in [Vector3(17.0, 2.0, -10.0), Vector3(14.0, 1.5, 15.0)]:
		Bits.stone(m, Transform3D(Basis(Vector3.UP, stone.x), Vector3(stone.x, 0.9, stone.z)),
			Vector3(stone.y, stone.y * 0.7, stone.y), Palette.SAND)


## A straw nest with two speckled eggs.
static func _nest(m: Mesher) -> void:
	m.place = Transform3D(Basis.IDENTITY, NEST_AT)
	m.lathe([Vector2(4.2, 0.0), Vector2(5.4, 1.8), Vector2(4.6, 3.1), Vector2(3.2, 2.0), Vector2(0.0, 1.6)],
		[BROWN, SAND, SAND.lightened(0.15), BROWN], 9, true)
	m.place = Transform3D.IDENTITY
	for egg: Vector3 in [Vector3(-1.9, 4.2, 0.2), Vector3(2.0, 3.7, -0.5)]:
		var shell := YELLOW.lightened(0.55) if egg.x < 0.0 else BLUE.lightened(0.6)
		var place := Transform3D(Basis(Vector3.BACK, -egg.x * 0.12), NEST_AT + egg)
		Bits.stone(m, place, Vector3(2.1, 2.9, 2.1), shell)
		for fleck: Vector2 in [Vector2(-0.4, 0.5), Vector2(0.45, 0.25), Vector2(0.0, -0.05)]:
			var out := Vector3(fleck.x, fleck.y, sqrt(1.0 - fleck.length_squared()))
			var spot := Transform3D(Basis(Quaternion(Vector3.BACK, out)), out * Vector3(1.95, 2.7, 1.95))
			Bits.mark(m, place * spot, 0.42, shell.darkened(0.4), 5)
