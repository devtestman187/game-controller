## A finished model as a carved toy, made on the main thread from its data (model_data.gd):
##   ToyModel.new(data)          the model in the puzzle's own colors
##   ToyModel.new(data, color)   the trophy: the same model with accents in the winner's color, and what only it has
## Each part of the data has a child node with the part's id, at the part's own middle. Move, turn or scale such a node
## and call place_parts(): that part of the model goes with it. All of it is one mesh and one draw.
extends Node3D

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const TOY_SHADER := preload("res://scripts/shape/models/toy.gdshader")
const Glow := preload("res://scripts/shape/shape_glow.gd")
const Light := preload("res://scripts/speed_view.gd")

## The toy's own light at dusk (linear luminance): a floor and a share of each paint's own, a fifth of the pieces'.
## More makes it as bright as by day and its lit windows are lost in the walls.
const OWN_LEAST := Glow.LEAST_LIGHT * 0.2
const OWN_SHARE := Glow.OWN_LIGHT * 0.2
## The light in windows and cloth until set_lights() says otherwise.
const DAY_LIGHT := 0.35
## The soft edge of a one-color animal's running paint, in model units: wide enough to read as wet paint on a part a
## dozen units high, not as a line.
const RUN_SOFT := 4.0

## Turns of the spinning parts, in radians, clockwise from the front.
var sail_angle := 0.0: set = _set_sail_angle
var turns_by_itself := true
var data: ModelData
var material: ShaderMaterial
var _parts: Array[Node3D] = []
## A one-color animal: each part's piece color and paint height as the shader takes them, and the lowest and highest
## corner of each part, between which the paint runs.
var _paint_rows := PackedVector4Array()
var _spans := PackedVector2Array()


## One triangle with the model's shader and corner format. Drawing it once, inside the camera's view, compiles the
## shader before a model is needed; it needs no data. The caller owns the node.
static func warm_up_node() -> MeshInstance3D:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	arrays[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var small := ModelData.new()
	small.arrays = arrays
	var out := MeshInstance3D.new()
	out.name = "WarmUp"
	out.mesh = small.mesh()
	var paint := _paint(small, Color(0, 0, 0, 0))
	var rows := PackedVector4Array()
	for i in ModelData.MOST_PARTS:
		rows.append_array([Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0)])
	paint.set_shader_parameter("rows", rows)
	out.material_override = paint
	return out


static func _paint(of: ModelData, winner: Color) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = TOY_SHADER
	out.set_shader_parameter("hub", of.hub)
	out.set_shader_parameter("axle", of.axle)
	out.set_shader_parameter("spin_parts", of.spin_parts)
	out.set_shader_parameter("paint_parts", 0)
	out.set_shader_parameter("winner", Vector4(winner.r, winner.g, winner.b, winner.a))
	out.set_shader_parameter("window_light", DAY_LIGHT)
	out.set_shader_parameter("cloth_light", DAY_LIGHT)
	out.set_shader_parameter("own_light", 0.0)
	out.set_shader_parameter("window_paint", 1.0)
	out.set_shader_parameter("own_least", OWN_LEAST)
	out.set_shader_parameter("own_share", OWN_SHARE)
	out.set_shader_parameter("sun_to", -Light.SUN.normalized())
	return out


func _init(from: ModelData, winner := Color(0, 0, 0, 0)) -> void:
	data = from
	material = _paint(data, winner)
	var toy := MeshInstance3D.new()
	toy.name = "Toy"
	toy.mesh = data.mesh()
	toy.material_override = material
	toy.position.y = data.base_height
	# The shader moves the parts, so the box around the toy is given for every pose.
	toy.custom_aabb = data.bounds
	add_child(toy)
	for i in data.parts.size():
		var piece := Node3D.new()
		piece.name = data.parts[i]
		piece.position = data.middles[i] + Vector3.UP * data.base_height
		add_child(piece)
		_parts.append(piece)
	place_parts()


func _process(delta: float) -> void:
	if turns_by_itself and data.spin_turn_s > 0.0:
		sail_angle = fposmod(sail_angle + TAU * delta / data.spin_turn_s, TAU)


## For a one-color animal: each part's piece color, by part number; an alpha of 0 leaves a part in its own paint. The
## others and the face show their piece's color until set_paint().
func set_piece_colors(colors: Array[Color]) -> void:
	_find_spans()
	var painted := 0
	_paint_rows.resize(ModelData.MOST_PARTS)
	for i in colors.size():
		if colors[i].a > 0.0:
			painted |= 1 << i
			_paint_rows[i] = Vector4(colors[i].r, colors[i].g, colors[i].b, 0.0)
	material.set_shader_parameter("paint_parts", painted)
	material.set_shader_parameter("run_soft", RUN_SOFT)
	var none := PackedFloat32Array()
	none.resize(_spans.size())
	set_paint(none, 0.0)


## After set_piece_colors(): how far the own paint has run down each part, by part number, and how far the face has
## taken its paint; 0 to 1.
func set_paint(runs: PackedFloat32Array, face: float) -> void:
	for i in _spans.size():
		_paint_rows[i].w = lerpf(_spans[i].y + RUN_SOFT * 0.5, _spans[i].x - RUN_SOFT * 0.5, runs[i])
	material.set_shader_parameter("part_paint", _paint_rows)
	material.set_shader_parameter("face_paint", face)


func _find_spans() -> void:
	_spans.resize(data.parts.size())
	_spans.fill(Vector2(INF, -INF))
	var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
	for i in points.size():
		var k := int(marks[i].x + 0.5)
		_spans[k] = Vector2(minf(_spans[k].x, points[i].y), maxf(_spans[k].y, points[i].y))


## The part's number in the mesh, or -1.
func part_index(id: String) -> int:
	return data.parts.find(id)


## The part's node, or null for an id the model lacks.
func part(id: String) -> Node3D:
	var index := part_index(id)
	return _parts[index] if index >= 0 else null


## Call after moving part nodes: hands their places to the shader, which has room for MOST_PARTS.
func place_parts() -> void:
	var rows := PackedVector4Array()
	var up := Vector3.UP * data.base_height
	for i in _parts.size():
		var to := Transform3D(Basis.IDENTITY, -up) * _parts[i].transform \
			* Transform3D(Basis.IDENTITY, -data.middles[i])
		for row in 3:
			rows.append(Vector4(to.basis.x[row], to.basis.y[row], to.basis.z[row], to.origin[row]))
	material.set_shader_parameter("rows", rows)


## How bright the windows and the cloth shine; DAY_LIGHT each until then.
func set_lights(window: float, cloth: float) -> void:
	material.set_shader_parameter("window_light", window)
	material.set_shader_parameter("cloth_light", cloth)


## dark: 0 day to 1 dusk. The toy shines a little by itself; its windows lose their daylight color as they light up,
## or the two together would pale them to white.
func set_own_light(dark: float) -> void:
	material.set_shader_parameter("own_light", dark)
	material.set_shader_parameter("window_paint", 1.0 - dark)


## The evening's passes (shape_evening.gd), for the mobile renderer.
func set_passes(passes: PackedVector3Array) -> void:
	material.set_shader_parameter("passes", passes)


## The linear factor on the paint under the daylight and the sky light, to stay readable at dusk; white by day.
func set_dusk_lift(lift: Color) -> void:
	# Compatibility takes ALBEDO as sRGB and makes it linear afterward, so the factor goes in as sRGB too.
	var on_paint := lift.linear_to_srgb()
	material.set_shader_parameter("dusk_lift", Vector3(on_paint.r, on_paint.g, on_paint.b))


func _set_sail_angle(to: float) -> void:
	sail_angle = to
	material.set_shader_parameter("sail_angle", -to)
