## A finished puzzle's small statue for a floor of a trophy house, as plain arrays that join into the house's mesh in the
## town's own paint: the winner's color and the baked shade are already in the corner colors, the windmill's sails stand
## as a cross, and the stand's foot is at y = 0.
extends RefCounted

const HouseStatue := preload("res://scripts/house/house_statue.gd")
const Finished := preload("res://scripts/shape/shape_finished_models.gd")
const ModelData := preload("res://scripts/shape/models/model_data.gd")
const KeptFew := preload("res://scripts/kept_few.gd")

## A statue's windmill sails stand as a cross.
const SAILS := PI / 4.0
## A window shines by itself in the toy's shader; the town's paint has no such light, so it is this much paler.
const WINDOW_PALER := 0.15
## Glow above this is a window (toy.gdshader).
const WINDOW_GLOW := 0.9

static var _data: Dictionary[String, ModelData] = {}
## Statues made ahead, waiting for whoever asks next: about 60 kB each, so this holds some 8.
const AHEAD_BYTES := 500000

static var _ahead := KeptFew.new(AHEAD_BYTES)

## Mesh arrays (VERTEX, NORMAL, COLOR; three corners a triangle), in model units.
var arrays: Array = []
## The box around the corners; its foot is y = 0.
var bounds := AABB()


## The statue of the puzzle with the accents in the player's color, or null when the puzzle has no finished model.
## The first call for a puzzle reads its file. One made ahead is handed over, once.
static func of(puzzle: String, ink: Color) -> HouseStatue:
	var key := _name(puzzle, ink)
	if _ahead.has(key):
		var waiting: HouseStatue = _ahead.take(key)
		_ahead.drop(key)
		return waiting
	read(puzzle)
	return _made(_data[puzzle], ink) if _data.has(puzzle) else null


## Reads the puzzle's file, if it has a model: a step of its own.
static func read(puzzle: String) -> void:
	if not _data.has(puzzle):
		var loaded := Finished.load_data(puzzle)
		if loaded != null and loaded.tiny_arrays.size() == Mesh.ARRAY_MAX:
			_data[puzzle] = loaded


## Makes the statue for the next of(): a step of its own.
static func ahead(puzzle: String, ink: Color) -> void:
	var made := of(puzzle, ink)
	if made != null:
		var points: PackedVector3Array = made.arrays[Mesh.ARRAY_VERTEX]
		# A position and a normal of 12 bytes each and a color of 16 a corner.
		_ahead.put(_name(puzzle, ink), made, points.size() * 40)


static func _name(puzzle: String, ink: Color) -> String:
	return "%s %s" % [puzzle, ink.to_html()]


static func _made(data: ModelData, ink: Color) -> HouseStatue:
	var index: PackedInt32Array = data.tiny_arrays[Mesh.ARRAY_INDEX]
	var points: PackedVector3Array = data.tiny_arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data.tiny_arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = data.tiny_arrays[Mesh.ARRAY_COLOR]
	var marks: PackedVector2Array = data.tiny_arrays[Mesh.ARRAY_TEX_UV]
	var glows: PackedVector2Array = data.tiny_arrays[Mesh.ARRAY_TEX_UV2]
	var at := PackedVector3Array()
	var out_of := PackedVector3Array()
	var paint := PackedColorArray()
	var axle := data.axle.normalized()
	for i in index:
		var p := points[i]
		var n := normals[i]
		if (data.spin_parts >> int(marks[i].x + 0.5)) & 1 == 1:
			# The shader turns the other way round from ToyModel.sail_angle.
			p = data.hub + (p - data.hub).rotated(axle, -SAILS)
			n = n.rotated(axle, -SAILS)
		at.append(p + Vector3.UP * data.base_height)
		out_of.append(n)
		paint.append(_painted(colors[i], Vector2(marks[i].y, glows[i].y), ink))
	var out := HouseStatue.new()
	out.arrays.resize(Mesh.ARRAY_MAX)
	out.arrays[Mesh.ARRAY_VERTEX] = at
	out.arrays[Mesh.ARRAY_NORMAL] = out_of
	out.arrays[Mesh.ARRAY_COLOR] = paint
	out.bounds = box_of(at)
	return out


## The box around these corners.
static func box_of(points: PackedVector3Array) -> AABB:
	var out := AABB(points[0], Vector3.ZERO)
	for point in points:
		out = out.expand(point)
	return out


# As the toy's shader paints a trophy: paint (the accent in the winner's color) times the shade in the alpha.
# marks is (accent, glow).
static func _painted(baked: Color, marks: Vector2, ink: Color) -> Color:
	var paint := Color(baked.r, baked.g, baked.b)
	if marks.x > 1.0:
		paint = ink.lerp(Color.WHITE, marks.x - 1.0)
	elif marks.x > 0.0:
		paint = Color(ink.r * marks.x, ink.g * marks.x, ink.b * marks.x)
	if marks.y > WINDOW_GLOW:
		return paint.lightened(WINDOW_PALER)
	return Color(paint.r * baked.a, paint.g * baked.a, paint.b * baked.a)
