## The builder of the finished dinosaur of Shape Race: a happy green dinosaur walking to the right, long and low, one
## front foot lifted, the neck stretched forward, its head seen from the side and its tail straight out.
## tools/build_model.gd saves what build() gives as data/shape/models/dinosaur.res; this file is not in the app.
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
const DARK := Color("#2B2233")
const MOUTH := Color("#8E2F3F")
const CHEEK := Color("#FF8FA6")
const NOSTRIL := Color("#1F6B3C")

## The head's middle, and its turn from the front toward its snout's side: 25 degrees short of a pure side view.
const HEAD_AT := Vector3(18.5, 34.0, 2.5)
const HEAD_TURN_RAD := 1.134
## The skin's measure: the box around every limb, the grid's cell and the faces kept. A prize keeps three in ten of its
## own number, which is higher, or its thin legs and tail would leave holes.
const SKIN_LOW := Vector3(-39, -3, -18)
const SKIN_HIGH := Vector3(36, 49, 20)
const CELL := 2.0
const SKIN_FACES := 405
const SKIN_FACES_TINY := 560
## The cream belly is a skin of its own, slimmer than the green and sunk down and forward, so that only its under side
## shows, with a clean edge. Its path, throat to hind legs: each a middle and the radius of the green around it.
const BELLY_SUNK := Vector3(0.0, -3.2, 0.9)
const BELLY_SLIM := 0.87
const BELLY_FACES := 120
const BELLY_PATH: Array[Vector4] = [Vector4(17.0, 31.5, 2.5, 5.6), Vector4(10.5, 25.5, 1.6, 6.4),
	Vector4(4.0, 20.0, 0.6, 9.2), Vector4(-4.0, 19.3, 0.0, 9.6), Vector4(-10.0, 19.0, 0.0, 8.4)]
## A rib keeps this far out of the green skin: further than its own radius of 0.45.
const RIB_CLEAR := 0.5
## A plate's corners: a thick shield with a blunt tip.
const PLATE: Array[Vector2] = [Vector2(-0.7, -1.0), Vector2(0.7, -1.0), Vector2(1.0, 0.0), Vector2(0.35, 1.0),
	Vector2(-0.35, 1.0), Vector2(-1.0, 0.0)]
## The winner's color is shaded a little lighter on every second plate, so that they still differ on a trophy.
const PLATE_ACCENTS: Array[float] = [1.0, 1.18]
const NEST_AT := Vector3(-18.0, 0.4, 14.2)

const PIVOT := Vector3(-1.5, 2.6, 0.0)
const GROUND := -28.0
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy (the tail and the snout reach past the ring), and its height.
const REACH := 40.0
const HEIGHT := 70.0
## Nothing turns: what only a trophy has would be tucked here, inside the chest.
const HUB := Vector3(0.0, 19.0, 4.0)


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
	skin.most_faces = SKIN_FACES_TINY if Mesher.tiny else SKIN_FACES
	skin.lay(m, SKIN_LOW, SKIN_HIGH, CELL)
	belly_skin().lay(m, SKIN_LOW, SKIN_HIGH, CELL)
	for points in ([] as Array[PackedVector3Array]) if Mesher.tiny else rib_lines():
		m.rod(points, 0.45, BELLY.darkened(0.2), 4)
	_face(m, skin, Transform3D(Basis(Vector3.UP, HEAD_TURN_RAD), HEAD_AT))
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


## A leg from the hip over the knee to a broad foot; the foot's middle is at "foot".
static func _leg(skin: Carved, hip: Vector3, knee: Vector3, foot: Vector3, thick: float) -> void:
	skin.limb(hip, knee, Vector2(thick, thick * 0.78), GREEN)
	skin.limb(knee, foot + Vector3(-0.6, 1.0, 0), Vector2(thick * 0.78, thick * 0.74), GREEN)
	skin.egg(foot, Vector3(4.6, 2.7, 4.4), GREEN)


## The skin without the cream belly: the level body, the neck stretched forward and up, the tail straight out behind
## with a light swing, four legs in a walk (the near front one lifted and bent) and the head.
static func green_skin() -> Carved:
	var skin := Carved.new()
	skin.egg(Vector3(-5.0, 19.3, 0), Vector3(12.0, 9.2, 9.6), GREEN)
	skin.egg(Vector3(3.5, 20.0, 0.6), Vector3(8.5, 9.2, 9.0), GREEN)
	skin.limb(Vector3(5.0, 22.0, 1.0), HEAD_AT - Vector3(1.5, 1.5, 0.5), Vector2(7.2, 4.8), GREEN)
	var tail: Array[Vector3] = [Vector3(-13, 20, 0), Vector3(-20.5, 18, -0.5), Vector3(-27.5, 17.5, 0.5),
		Vector3(-33, 19, 2), Vector3(-36.5, 22, 3)]
	var thick: Array[float] = [7.2, 4.9, 3.3, 2.0, 0.9]
	for i in 4:
		skin.limb(tail[i], tail[i + 1], Vector2(thick[i], thick[i + 1]), GREEN)
	_leg(skin, Vector3(4.5, 17.0, 7.0), Vector3(12.6, 14.6, 9.4), Vector3(13.6, 9.0, 10.0), 4.5)
	_leg(skin, Vector3(3.5, 16.0, -6.0), Vector3(2.4, 9.0, -7.0), Vector3(3.2, 2.6, -6.8), 4.2)
	skin.egg(Vector3(-10.0, 15.5, 7.0), Vector3(6.4, 7.6, 4.4), GREEN)
	_leg(skin, Vector3(-9.5, 13.0, 8.0), Vector3(-13.0, 8.0, 9.0), Vector3(-11.8, 2.6, 9.4), 4.4)
	skin.egg(Vector3(-7.0, 15.0, -6.5), Vector3(6.0, 7.2, 4.2), GREEN)
	_leg(skin, Vector3(-6.0, 13.0, -7.0), Vector3(-6.5, 8.0, -7.4), Vector3(-3.6, 2.6, -7.4), 4.2)
	var turn := Basis(Vector3.UP, HEAD_TURN_RAD)
	skin.egg(HEAD_AT + Vector3(0, 0.8, 0), Vector3(8.4, 8.6, 8.4), GREEN, turn)
	skin.egg(HEAD_AT + turn * Vector3(0, -1.8, 7.4), Vector3(5.8, 4.8, 7.4), GREEN, turn)
	skin.egg(HEAD_AT + turn * Vector3(0, -4.8, 4.6), Vector3(4.8, 3.0, 7.0), GREEN.lerp(YELLOW, 0.35), turn)
	return skin


static func belly_skin() -> Carved:
	var skin := Carved.new()
	skin.most_faces = BELLY_FACES
	for i in BELLY_PATH.size() - 1:
		var a := BELLY_PATH[i]
		var b := BELLY_PATH[i + 1]
		skin.limb(Vector3(a.x, a.y, a.z) + BELLY_SUNK, Vector3(b.x, b.y, b.z) + BELLY_SUNK,
			Vector2(a.w, b.w) * BELLY_SLIM, BELLY)
	return skin


## The carved ribs across the belly, each an arc round its under side, square to the way the belly runs; a rib stops
## where a leg or the green stands before it. Each is placed by (which stretch of the path, how far along it).
static func rib_lines() -> Array[PackedVector3Array]:
	var belly := belly_skin()
	var green := green_skin()
	var lines: Array[PackedVector3Array] = []
	for rib: Vector2 in [Vector2(0, 0.55), Vector2(1, 0.2), Vector2(1, 0.8), Vector2(2, 0.45), Vector2(2, 0.95),
			Vector2(3, 0.55)]:
		var a := BELLY_PATH[int(rib.x)]
		var b := BELLY_PATH[int(rib.x) + 1]
		var middle := Vector3(a.x, a.y, a.z).lerp(Vector3(b.x, b.y, b.z), rib.y) + BELLY_SUNK
		var along := Vector3(a.x - b.x, a.y - b.y, a.z - b.z).normalized()
		var down := (Vector3.DOWN - along * along.dot(Vector3.DOWN)).normalized()
		var front := along.cross(down)
		front *= signf(front.z)
		var line := PackedVector3Array()
		for i in 13:
			var angle := lerpf(-0.1, 1.5, i / 12.0)
			var way := down * cos(angle) + front * sin(angle)
			var spot := belly.touch(middle + way * 24.0, -way)
			var point := spot.origin + spot.basis.z * 0.45
			if green.far(point) >= RIB_CLEAR:
				line.append(point)
				continue
			if line.size() > 1:
				lines.append(line)
			line = PackedVector3Array()
		if line.size() > 1:
			lines.append(line)
	return lines


## A calm eye under a lid, a nostril, a rosy cheek and a long closed smile along the snout, on both sides of the head:
## all painted last.
static func _face(m: Mesher, skin: Carved, head: Transform3D) -> void:
	m.face = true
	for side: float in [1.0, -1.0]:
		# A look at the head's side; "ahead" is the way to the snout along its x.
		var look := head * Transform3D(Basis(Vector3.UP, PI / 2.0 * side), Vector3.ZERO)
		var ahead := -side
		_eye(m, _on(skin, look, Vector2(ahead * 2.2, 1.9)), ahead)
		Bits.mark(m, _on(skin, look, Vector2(ahead * 11.8, 0.4)), 0.8, NOSTRIL, 7)
		Bits.mark(m, _on(skin, look, Vector2(ahead * -0.4, -2.6)), 1.7, CHEEK, 9)
		var smile := PackedVector3Array()
		for i in 9:
			var t := i / 8.0
			var at := _on(skin, look, Vector2(ahead * lerpf(12.6, 1.8, t), -2.6 - 2.9 * sin(PI * minf(t * 0.8, 1.0))))
			smile.append(at.origin + at.basis.z * 0.45)
		m.rod(smile, 0.45, MOUTH, 4)
	m.face = false


static func _on(skin: Carved, look: Transform3D, at: Vector2) -> Transform3D:
	return skin.touch(look * Vector3(at.x, at.y, 40.0), -look.basis.z)


## An open white eye with a big dark middle looking ahead, under a soft green lid; no lash on a prize, where it would hang.
static func _eye(m: Mesher, at: Transform3D, ahead: float) -> void:
	m.place = Transform3D(at.basis, at.origin - at.basis.z * 1.6)
	m.prism(Mesher.ring_points(Vector2.ZERO, 3.9, 14), Vector3(-0.5, 2.1, 0.6), Color.WHITE)
	m.prism(Mesher.ring_points(Vector2(ahead * 0.9, -0.2), 2.6, 12), Vector3(1.7, 2.6, 0.4), DARK)
	m.prism(Mesher.ring_points(Vector2(ahead * 1.6, 0.7), 0.9, 7), Vector3(2.4, 3.1, 0.2), Color.WHITE)
	var lid := PackedVector2Array()
	for i in 9:
		lid.append(Vector2(0, 2.0) + Vector2.from_angle(PI * i / 8.0) * Vector2(4.0, 2.5))
	for i in range(1, 4):
		lid.append(Vector2(-4.0 + 2.0 * i, 2.0 + [0.8, 1.1, 0.8][i - 1]))
	m.prism(lid, Vector3(0.0, 3.2, 0.3), GREEN.darkened(0.08))
	if not Mesher.tiny:
		m.rod([Vector3(-3.9, 1.9, 3.0), Vector3(0, 3.1, 3.3), Vector3(3.9, 1.9, 3.0)], 0.3, DARK, 4)
	m.place = Transform3D.IDENTITY


## Thick plates from the back of the head along the neck, the level back and the tail, purple and red in turn, in the
## winner's color.
static func _plates(m: Mesher, skin: Carved) -> void:
	# Each is (x, y it is seen from above, lean to the left in radians, size).
	var plates: Array[Vector4] = [Vector4(17.0, 36.0, 0.25, 1.9), Vector4(13.0, 33.0, 0.6, 2.5),
		Vector4(9.0, 27.0, 0.75, 3.1), Vector4(4.0, 22.0, 0.35, 4.2), Vector4(-3.5, 21.0, 0.0, 4.6),
		Vector4(-11.0, 20.0, -0.1, 4.0), Vector4(-19.0, 18.0, -0.1, 2.9), Vector4(-25.5, 17.5, -0.1, 2.0)]
	for i in plates.size():
		var up := Vector3(-sin(plates[i].z), cos(plates[i].z), 0)
		var size := plates[i].w
		var at := _plate_at(skin, Vector3(plates[i].x, plates[i].y, 0.6), up)
		m.accent = PLATE_ACCENTS[i % 2]
		Bits.leaf(m, at.translated_local(Vector3(0, size * 0.65, 0)), Vector3(size * 0.95, size * 1.1, 1.5), PLATE,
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
	for spot: Vector3 in [Vector3(-9.5, 23.0, 2.2), Vector3(-3.0, 24.4, 1.6), Vector3(-10.5, 17.0, 1.5)]:
		Bits.mark(m, _on(skin, Transform3D(Basis.IDENTITY, Vector3(spot.x, spot.y, 0)), Vector2.ZERO), spot.z, SPOT)


## A blue neckerchief: a roll around the neck and a pointed cloth hanging from it in front.
static func _neckerchief(m: Mesher) -> void:
	Bits.collar(m, Transform3D(Basis(Vector3.BACK, -0.85), Vector3(11.8, 27.4, 2.0)), 7.2, 2.3, BLUE)
	m.prism([Vector2(7.6, 31.6), Vector2(17.6, 23.2), Vector2(17.0, 21.4), Vector2(11.0, 19.4)],
		Vector3(9.4, 11.0, 0.5), BLUE.lightened(0.1), true)


## Three cream claws on each foot that shows them; the lifted foot's are off the ground.
static func _claws(m: Mesher) -> void:
	for foot: Vector3 in [Vector3(14.8, 8.0, 11.0), Vector3(4.0, 1.9, -5.8), Vector3(-11.0, 1.9, 10.6)]:
		Bits.claws(m, foot, Vector2(0.75, 0.66), 1.3, CREAM)


## The stand with its grass, the nest, a few stones and daisies.
static func _base(m: Mesher) -> void:
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	_nest(m)
	for at: Vector2 in [Vector2(20.0, 8.0), Vector2(1.0, 19.0), Vector2(-6.0, -18.0)]:
		Props.daisy(m, at)
	for stone: Vector3 in [Vector3(17.0, 2.0, -10.0), Vector3(12.0, 1.5, 17.0)]:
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
