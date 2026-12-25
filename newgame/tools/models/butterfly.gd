## The builder of the finished butterfly of Shape Race: a carved, smiling yellow head, a striped honey body with a bow
## in the winner's color, four thick wings in their pieces' colors, two feelers, and the flower it rests on, whose
## petals wear the winner's color too. tools/build_model.gd saves what build() gives as
## data/shape/models/butterfly.res, which is what the game loads; this file is not in the app.
## One unit is one unit of the puzzle: the picture is centered on x = 0, the front is +z. The butterfly sits higher than
## its picture, by the room the flower needs under it.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Stand := preload("res://tools/models/kit/stand.gd")
const Props := preload("res://tools/models/kit/props.gd")
const Carved := preload("res://tools/models/kit/carved_skin.gd")
const Split := preload("res://tools/models/kit/piece_split.gd")
const Bits := preload("res://tools/models/kit/carved_bits.gd")
const Face := preload("res://tools/models/kit/face_bits.gd")

const HONEY := Color("#A8683E")
const LIGHT := Color("#F0C48A")
const YELLOW := Color("#F9CB32")
const PURPLE := Color("#A66CFF")
const ORANGE := Color("#F08A3C")
const GREEN := Color("#3DB868")
const BLUE := Color("#3F9BDC")
const RED := Color("#E2503F")
const SAND := Color("#C9B48E")
const PINK := Color("#FF6FA5")
const CREAM := Color("#FFF6E3")
const CHEEK := Color("#FF8FA6")

## The flower's height under the butterfly: the model stands this much above its puzzle picture.
const LIFT := Vector2(0, 14)
## The head's middle and how far it turns from the front.
const HEAD_AT := Vector3(0.0, 44.0, 3.0)
const HEAD_TURN_RAD := 0.2
const HEAD_RADII := Vector3(11.6, 10.8, 10.4)
const HEAD_FACES := 200
const BODY_FACES := 110
## The skins' grid cell.
const HEAD_CELL := 2.2
const BODY_CELL := 1.8
## The stripes' heights on the body, and the body's radius at its top and foot, over which the stripes lie.
const STRIPES_Y: Array[float] = [29.0, 24.4, 19.8]
const BODY_TOP_Y := 33.0
const BODY_FOOT_Y := 20.0
const BODY_RADII := Vector2(5.4, 6.4)

## A wing's outline, its root at the left, in shares of its half length and half height: full at the outer tip, with a
## scallop in the outer edge. The lower wings are the same turned upside down (a negative half height).
const WING: Array[Vector2] = [Vector2(-1.0, -0.4), Vector2(-0.45, -0.68), Vector2(0.15, -0.82), Vector2(0.66, -0.76),
	Vector2(0.92, -0.42), Vector2(0.82, 0.03), Vector2(1.0, 0.45), Vector2(0.88, 0.84), Vector2(0.45, 1.04),
	Vector2(-0.1, 0.95), Vector2(-0.62, 0.62), Vector2(-1.0, 0.12)]
## The cream dots along a wing's outer edge: where, and how large as a share of its half height.
const DOTS: Array[Vector3] = [Vector3(0.34, 0.84, 0.11), Vector3(0.7, 0.74, 0.14), Vector3(0.73, -0.55, 0.1)]
const WING_THICK := 1.7
## The lower wings lie this far behind the upper ones, so that the two never share a face where they overlap.
const UPPER_Z := 1.2
const LOWER_Z := 0.1

## The flower's middle, under the body.
const HEART := Vector3(0.0, 14.5, 2.0)
const PETALS := 9

## The stand and the stage, as the house's, but the ground higher: this picture is small, and a lower stand would
## reach past the screen's foot.
const PIVOT := Vector3(0.0, 2.6, 0.0)
const GROUND := -25.5
const BASE_HEIGHT := 4.6
## Half the width of the box around the toy (the wings reach past the ring), and its height.
const REACH := 35.0
const HEIGHT := 70.0
## Nothing turns: what only a trophy has would be tucked here, inside the body.
const HUB := Vector3(0.0, 28.0, 3.0)


static func build() -> ModelData:
	var puzzle := Loader.new().load_puzzle("butterfly")
	var split := Split.new(puzzle, LIFT)
	var out := ModelData.new()
	out.arrays = _mesh_arrays(puzzle)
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


## The parts' numbers are the pieces' order in butterfly.json, then the stand.
static func _mesh_arrays(puzzle: Puzzle) -> Array:
	var m := Mesher.new()
	var ids: Array[String] = []
	for piece in puzzle.pieces:
		ids.append(piece.id)
	m.part = ids.find("body")
	_body(m)
	m.part = ids.find("head")
	_head(m)
	m.part = ids.find("upper left")
	_wing(m, Vector3(-17.6, 37.0, -0.3), Vector3(-13.6, 10.6, UPPER_Z), PURPLE)
	m.part = ids.find("upper right")
	_wing(m, Vector3(17.6, 37.0, 0.3), Vector3(13.6, 10.6, UPPER_Z), ORANGE)
	m.part = ids.find("lower left")
	_wing(m, Vector3(-13.6, 23.6, 0.45), Vector3(-10.4, -8.2, LOWER_Z), GREEN)
	m.part = ids.find("lower right")
	_wing(m, Vector3(13.6, 23.6, -0.45), Vector3(10.4, -8.2, LOWER_Z), BLUE)
	m.part = ids.find("antenna left")
	_feeler(m, -1.0, RED)
	m.part = ids.find("antenna right")
	_feeler(m, 1.0, SAND)
	m.part = ids.size()
	_base(m)
	return m.arrays(_shade.bind(m.part))


## The baked soft shade: darker low on the butterfly and its flower, and on the grass under the flower.
static func _shade(at: Vector3, normal: Vector3, of: int, stand: int) -> float:
	if of != stand:
		return lerpf(0.86, 1.0, smoothstep(15.0, 32.0, at.y))
	if at.y > 1.5:
		return lerpf(0.84, 1.0, smoothstep(3.0, 15.0, at.y))
	if normal.y > 0.7 and at.y > 0.3 and at.y < 0.7:
		return lerpf(0.78, 1.0, smoothstep(6.0, 20.0, Vector2(at.x, at.z).length()))
	return 1.0


## A honey body with a round tail end, three carved stripes and the bow under the chin.
static func _body(m: Mesher) -> void:
	var skin := Carved.new()
	skin.most_faces = BODY_FACES
	skin.limb(Vector3(0, BODY_TOP_Y, 2.0), Vector3(0, BODY_FOOT_Y, 2.5), Vector2(BODY_RADII.x, BODY_RADII.y), HONEY)
	skin.egg(Vector3(0, BODY_FOOT_Y - 1.0, 2.5), Vector3(5.8, 4.6, 5.8), HONEY)
	skin.lay(m, Vector3(-11, 10, -9), Vector3(11, 43, 13), BODY_CELL)
	for y in STRIPES_Y:
		var radius := remap(y, BODY_TOP_Y, BODY_FOOT_Y, BODY_RADII.x, BODY_RADII.y) + 0.6
		if Mesher.tiny:
			_flat_stripe(m, y, radius)
		else:
			Bits.collar(m, Transform3D(Basis.IDENTITY, Vector3(0, y, 2.3)), radius, 1.2, LIGHT)
	_bow(m)


## By hand for the tiny size, where the rings are too fine to be kept: a flat band across the front.
static func _flat_stripe(m: Mesher, y: float, radius: float) -> void:
	var half := radius * 0.8
	m.prism([Vector2(-half, y - 1.1), Vector2(half, y - 1.1), Vector2(half, y + 1.1), Vector2(-half, y + 1.1)],
		Vector3(2.3 + radius - 1.0, 2.3 + radius + 0.4, 0.0), LIGHT)


## The bow is the winner's.
static func _bow(m: Mesher) -> void:
	m.accent = 1.0
	for side: float in [-1.0, 1.0]:
		m.prism([Vector2(0, 33.2), Vector2(6.8 * side, 36.4), Vector2(7.8 * side, 33.2), Vector2(6.8 * side, 29.6)],
			Vector3(7.4, 10.4, 0.7), PINK, true)
	Bits.stone(m, Transform3D(Basis.IDENTITY, Vector3(0, 33.2, 10.0)), Vector3(1.9, 2.0, 1.6), PINK.lightened(0.15), 6)
	m.accent = 0.0


## The big head with its eyes, rosy cheeks and open smile.
static func _head(m: Mesher) -> void:
	var turn := Basis(Vector3.UP, HEAD_TURN_RAD)
	var skin := Carved.new()
	skin.most_faces = HEAD_FACES
	skin.egg(HEAD_AT, HEAD_RADII, YELLOW, turn)
	skin.lay(m, Vector3(-15, 31, -10), Vector3(15, 58, 17), HEAD_CELL)
	var head := Transform3D(turn, HEAD_AT)
	for side: float in [1.0, -1.0]:
		Face.eye(m, Face.on(skin, head, Vector2(5.1 * side, 1.8)), turn, side, BLUE)
		m.face = true
		Bits.mark(m, Face.on(skin, head, Vector2(7.9 * side, -3.6)), 1.9, CHEEK, 9)
		m.face = false
	Face.smile(m, skin, head, Vector2(4.2, -4.0), 3.0)


## A thick wing whose root is at the left of its outline (at the right with a negative size.x). where is its middle and
## its roll; size is half its length, half its height and its z. On it: a raised panel, an oval eye spot and the dots.
static func _wing(m: Mesher, where: Vector3, size: Vector3, color: Color) -> void:
	var side := signf(size.x)
	var at := Transform3D(Basis(Vector3.UP, -side * 0.2) * Basis(Vector3.BACK, where.z), Vector3(where.x, where.y, size.z))
	Bits.leaf(m, at, Vector3(size.x, size.y, WING_THICK), WING, color)
	var panel := at.translated_local(Vector3(size.x * 0.06, 0, WING_THICK - 0.2))
	Bits.leaf(m, panel, Vector3(size.x * 0.7, size.y * 0.7, 0.7), WING, color.lightened(0.16))
	var high := absf(size.y)
	var spot := panel.translated_local(Vector3(size.x * 0.16, size.y * 0.08, 0.75))
	var oval := Transform3D(Basis.from_scale(Vector3(1.0, 1.22, 1.0)), Vector3.ZERO)
	Bits.mark(m, spot * oval, high * 0.37, CREAM, 10)
	var pupil := spot.translated_local(Vector3(side * high * 0.05, 0, 0.45))
	Bits.mark(m, pupil * oval, high * 0.24, color.darkened(0.45), 8)
	Bits.mark(m, pupil.translated_local(Vector3(high * 0.08, high * 0.1, 0.45)), high * 0.085, CREAM, 6)
	for dot in DOTS:
		var on := at.translated_local(Vector3(size.x * dot.x, size.y * dot.y, WING_THICK))
		Bits.mark(m, on, high * dot.z, color.lightened(0.7), 6)


## A feeler from the top of the head with a round knob.
static func _feeler(m: Mesher, side: float, color: Color) -> void:
	var head := Transform3D(Basis(Vector3.UP, HEAD_TURN_RAD), HEAD_AT)
	var path := PackedVector3Array([Vector3(3.6 * side, 8.6, 0), Vector3(4.8 * side, 12.2, 0.2),
		Vector3(7.0 * side, 14.0, 0.5), Vector3(9.8 * side, 14.3, 1.0)])
	m.rod(head * path, 1.15, color, 6)
	Bits.stone(m, head * Transform3D(Basis.IDENTITY, path[3]), Vector3.ONE * 2.8, color, 8)


## The stand with its grass, the flower the butterfly rests on and three daisies.
static func _base(m: Mesher) -> void:
	Stand.ring_and_grass(m)
	Stand.grass_middle(m)
	_flower(m)
	for at: Vector2 in [Vector2(-16.0, 9.5), Vector2(-7.5, 17.0), Vector2(15.5, 11.0)]:
		Props.daisy(m, at)


## A stem, two leaves on it, and a head of thick petals in the winner's color around a yellow middle.
static func _flower(m: Mesher) -> void:
	m.rod([Vector3(5, 0.4, -3), Vector3(5, 5, -2), Vector3(2.5, 9.5, 0), HEART - Vector3(0, 1, 0)], 1.7, GREEN, 6)
	for side: float in [-1.0, 1.0]:
		var leaf := Transform3D(Basis(Vector3.BACK, side * 0.45), Vector3(5.0 + side * 6.0, 5.5, -2.0))
		Bits.stone(m, leaf, Vector3(6.5, 1.4, 3.6), GREEN.lightened(0.12), 8)
		m.rod(leaf * PackedVector3Array([Vector3(-4.5, 1.3, 0.6), Vector3(4.5, 1.3, 0.6)]), 0.35, GREEN.darkened(0.15), 4)
	for i in PETALS:
		var way := TAU * i / PETALS + 0.17
		var out := Vector3(sin(way), 0, cos(way))
		var petal := Transform3D(Basis(Vector3.UP, way) * Basis(Vector3.RIGHT, -0.6), HEART + out * 11.0 + Vector3.UP)
		# Every second petal a little lighter, so that neighbors stay apart on a trophy too.
		m.accent = 1.0 if i % 2 == 0 else 1.14
		Bits.stone(m, petal, Vector3(3.9, 1.7, 5.8), PINK if i % 2 == 0 else PINK.lightened(0.14), 7)
	m.accent = 0.0
	m.lathe([Vector2(3.0, 12.5), Vector2(8.0, 14.5), Vector2(7.0, 16.6), Vector2(0.0, 17.6)],
		[GREEN.darkened(0.1), YELLOW.darkened(0.12), YELLOW.darkened(0.04)], 10, true)
