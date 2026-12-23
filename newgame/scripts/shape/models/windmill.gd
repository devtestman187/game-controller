## The finished windmill of Shape Race as a carved toy, built in two halves:
##   Windmill.build_arrays()            plain arrays; safe on a worker thread (no node, mesh or material)
##   Windmill.new(arrays)               main thread: the model in the puzzle's own colors
##   Windmill.new(arrays, color)        the trophy: the same model with accents in the winner's color, and a flag
## Each puzzle piece has a child node with the piece's id, at the piece's own middle; what belongs to no piece hangs on
## "extra". Move, turn or scale such a node and call place_parts(): that part of the model goes with it. All of it is
## one mesh and one draw.
extends Node3D

const Plan := preload("res://scripts/shape/models/windmill_plan.gd")
const Mesher := preload("res://scripts/shape/models/block_mesher.gd")
const ModelArrays := preload("res://scripts/shape/models/model_arrays.gd")
const Tower := preload("res://scripts/shape/models/windmill_tower.gd")
const Walls := preload("res://scripts/shape/models/windmill_walls.gd")
const Door := preload("res://scripts/shape/models/windmill_door.gd")
const Roof := preload("res://scripts/shape/models/windmill_roof.gd")
const Sails := preload("res://scripts/shape/models/windmill_sails.gd")
const Garden := preload("res://scripts/shape/models/windmill_garden.gd")
const TOY_SHADER := preload("res://scripts/shape/models/toy.gdshader")
const Glow := preload("res://scripts/shape/shape_glow.gd")
const Light := preload("res://scripts/speed_view.gd")

## The mesh's y = 0 is the top of the round base; the node's origin is this far lower, at the base's foot.
const BASE_HEIGHT := Plan.BASE_HEIGHT
## One whole turn of the sails.
const SAIL_TURN_S := 12.0
## Half the width of the box around the toy at every angle of the sails, and its height.
const REACH := 40.0
const HEIGHT := 76.0
## The stones' and shingles' unevenness comes from this seed, so that every windmill is the same.
const DICE_SEED := 11
## The toy's own light at dusk (linear luminance): a floor and a share of each paint's own, a fifth of the pieces'.
## More makes it as bright as by day and its lit windows are lost in the walls.
const OWN_LEAST := Glow.LEAST_LIGHT * 0.2
const OWN_SHARE := Glow.OWN_LIGHT * 0.2

## Turns of the sails, in radians, clockwise from the front.
var sail_angle := 0.0: set = _set_sail_angle
var turns_by_itself := true
var material := ShaderMaterial.new()
var _parts: Array[Node3D] = []
var _triangles := 0


static func build_arrays() -> ModelArrays:
	var m := Mesher.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = DICE_SEED
	Tower.stones(m, dice)
	Tower.balcony(m)
	Walls.upper_walls(m)
	Roof.roof(m, dice)
	Sails.sails(m)
	Sails.hub(m)
	Door.door(m)
	Garden.sun(m)
	Garden.meadow_left(m)
	Garden.meadow_right(m)
	Garden.base(m)
	Roof.flag(m)
	var out := ModelArrays.new()
	out.arrays = m.arrays(_shade)
	var corners: PackedInt32Array = out.arrays[Mesh.ARRAY_INDEX]
	out.triangles = int(corners.size() / 3.0)
	return out


## One triangle with the model's shader and corner format. Drawing it once, inside the camera's view, compiles the
## shader before the model is needed; it needs no built arrays. The caller owns the node.
static func warm_up_node() -> MeshInstance3D:
	var m := Mesher.new()
	m.tri([Vector3.ZERO, Vector3.RIGHT, Vector3.UP], Vector3.FORWARD, Plan.SAND)
	var small := ModelArrays.new()
	small.arrays = m.arrays(_shade)
	var out := MeshInstance3D.new()
	out.name = "WarmUp"
	out.mesh = small.mesh()
	var paint := _paint(Color(0, 0, 0, 0))
	var rows := PackedVector4Array()
	for i in Plan.PARTS.size():
		rows.append_array([Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0)])
	paint.set_shader_parameter("rows", rows)
	out.material_override = paint
	return out


static func _paint(winner: Color) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = TOY_SHADER
	out.set_shader_parameter("hub", Plan.HUB)
	out.set_shader_parameter("axle", Vector3.BACK.rotated(Vector3.RIGHT, deg_to_rad(-Plan.LEAN_DEG)))
	out.set_shader_parameter("winner", Vector4(winner.r, winner.g, winner.b, winner.a))
	out.set_shader_parameter("window_light", 0.35)
	out.set_shader_parameter("cloth_light", 0.35)
	out.set_shader_parameter("own_light", 0.0)
	out.set_shader_parameter("window_paint", 1.0)
	out.set_shader_parameter("own_least", OWN_LEAST)
	out.set_shader_parameter("own_share", OWN_SHARE)
	out.set_shader_parameter("sun_to", -Light.SUN.normalized())
	return out


func _init(data: ModelArrays, winner := Color(0, 0, 0, 0)) -> void:
	material = _paint(winner)
	_triangles = data.triangles
	var toy := MeshInstance3D.new()
	toy.name = "Toy"
	toy.mesh = data.mesh()
	toy.material_override = material
	toy.position.y = BASE_HEIGHT
	# The shader moves the parts, so the box around the toy is given for every angle.
	toy.custom_aabb = AABB(Vector3(-REACH, -BASE_HEIGHT, -REACH), Vector3(REACH * 2.0, HEIGHT, REACH * 2.0))
	add_child(toy)
	for id in Plan.PARTS:
		var piece := Node3D.new()
		piece.name = id
		piece.position = Plan.PARTS[id] + Vector3.UP * BASE_HEIGHT
		add_child(piece)
		_parts.append(piece)
	place_parts()


func _process(delta: float) -> void:
	if turns_by_itself:
		sail_angle = fposmod(sail_angle + TAU * delta / SAIL_TURN_S, TAU)


## The part's number in the mesh, or -1.
func part_index(id: String) -> int:
	return Plan.PARTS.keys().find(id)


## The part's node, or null for an id the model lacks.
func part(id: String) -> Node3D:
	var index := part_index(id)
	return _parts[index] if index >= 0 else null


## Call after moving part nodes: hands their places to the shader.
func place_parts() -> void:
	var rows := PackedVector4Array()
	var up := Vector3.UP * BASE_HEIGHT
	for i in _parts.size():
		var middle: Vector3 = Plan.PARTS.values()[i]
		var to := Transform3D(Basis.IDENTITY, -up) * _parts[i].transform * Transform3D(Basis.IDENTITY, -middle)
		for row in 3:
			rows.append(Vector4(to.basis.x[row], to.basis.y[row], to.basis.z[row], to.origin[row]))
	material.set_shader_parameter("rows", rows)


## How bright the windows and the sails' cloth shine; 0.35 each by day.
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


func triangle_count() -> int:
	return _triangles


func _set_sail_angle(to: float) -> void:
	sail_angle = to
	material.set_shader_parameter("sail_angle", -to)


## The baked soft shade: darker where the standing parts meet, and toward the hub on the sails.
static func _shade(at: Vector3, normal: Vector3, of: int) -> float:
	match of:
		Plan.TOWER:
			if at.y <= Plan.STONE_TOP:
				return lerpf(0.74, 1.0, smoothstep(0.4, 5.0, at.y)) * lerpf(1.0, 0.74, smoothstep(11.0, 15.4, at.y))
			return lerpf(1.0, 0.7, smoothstep(23.0, 28.0, at.y))
		Plan.SAIL_UP, Plan.SAIL_DOWN, Plan.SAIL_RIGHT, Plan.SAIL_LEFT:
			return lerpf(0.78, 1.0, smoothstep(6.0, 10.5, at.distance_to(Plan.HUB)))
		Plan.MEADOW_LEFT, Plan.MEADOW_RIGHT:
			return lerpf(0.78, 1.0, smoothstep(0.3, 4.0, at.y))
		Plan.DOOR:
			return lerpf(0.84, 1.0, smoothstep(0.4, 5.0, at.y))
		Plan.EXTRA:
			if normal.y > 0.7 and at.y > 0.3 and at.y < 0.6:
				return lerpf(0.66, 1.0, smoothstep(9.0, 20.0, Vector2(at.x, at.z).length()))
	return 1.0
