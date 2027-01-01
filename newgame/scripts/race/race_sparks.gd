## The sparks where two cars touch in a bump: short yellow rays with a dark edge, 14 to a burst. One MultiMesh holds every
## burst. Each burst is one triangle whose shader (race_spark.gdshader) draws the rays, so the race's triangle count barely
## moves, and nothing is drawn while no sparks fly.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const HitLook := preload("res://scripts/race/race_hit_look.gd")
const SHADER := preload("res://scripts/race/race_spark.gdshader")

const YELLOW := Color("#ffd23f")
## The corners of an equilateral triangle about the origin: the top one 2 up, the others 1 down and sqrt(3) to each
## side. Its inscribed circle has radius 1, the burst's radius in the shader, so the rays fit inside it.
const TOP := Vector3(0.0, 2.0, 0.0)
const LEFT := Vector3(-1.7320508, -1.0, 0.0)
const RIGHT := Vector3(1.7320508, -1.0, 0.0)
## The burst's middle is raised this far above the midpoint, and moved this far toward the camera; in car units.
const HEIGHT := 1.2
const TOWARD_CAMERA := 2.5
## The burst's radius in car units; it starts at half of it and grows to all of it.
const RADIUS := 3.2
const START_SHARE := 0.5
## Each burst slot is turned this many radians more than the one before, so two bursts do not look alike.
const ROLL_STEP := 0.9
## Numbers per instance in a MultiMesh buffer: three rows of four.
const FLOATS := 12

var _node: MultiMeshInstance3D
var _buffer := PackedFloat32Array()


## The one triangle, made once and kept (race_kept_meshes.gd). It is 1 triangle per burst.
static func mesh() -> ArrayMesh:
	return Kept.mesh(&"spark", _built)


## One burst drawn as it is, for the loading screen (race_loading.gd). The caller owns the node.
static func warm_up_node() -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh()
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	var out := MultiMeshInstance3D.new()
	out.name = "SparksWarmUp"
	out.multimesh = many
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


func _init(_kit: Kit, parent: Node) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh()
	many.instance_count = HitLook.MAX_BURSTS
	many.visible_instance_count = 0
	_buffer.resize(HitLook.MAX_BURSTS * FLOATS)
	_node = MultiMeshInstance3D.new()
	_node.name = "Sparks"
	_node.multimesh = many
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.visible = false
	parent.add_child(_node)


## Places every live burst of `hits` between its two cars, facing the camera, and hides the node when none is live. `cars`
## holds the cars by id; a burst whose car is not there is skipped.
func update(hits: HitLook, cars: Dictionary[String, Node3D], camera: Camera3D) -> void:
	if hits.bursts.is_empty() and not _node.visible:
		return
	var live := 0
	for i in hits.bursts.size():
		var burst: HitLook.Burst = hits.bursts[i]
		var age := hits.now_s - burst.start_s
		if age >= HitLook.SPARK_S or not cars.has(burst.a_id) or not cars.has(burst.b_id):
			continue
		_put(live, _place(burst, age, i, cars, camera))
		live += 1
	_node.multimesh.buffer = _buffer
	_node.multimesh.visible_instance_count = live
	_node.visible = live > 0


static func _built() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([TOP, LEFT, RIGHT])
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, _material())
	return made


static func _material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"yellow_color", YELLOW)
	material.set_shader_parameter(&"edge_color", Kit.INK)
	return material


func _place(burst: HitLook.Burst, age: float, slot: int, cars: Dictionary[String, Node3D],
		camera: Camera3D) -> Transform3D:
	var a := cars[burst.a_id]
	var car_scale := a.global_transform.basis.z.length()
	var middle := (a.global_position + cars[burst.b_id].global_position) * 0.5 + Vector3.UP * HEIGHT * car_scale
	var toward := (camera.global_position - middle).normalized()
	middle += toward * TOWARD_CAMERA * car_scale
	var turned := camera.global_transform.basis.orthonormalized() * Basis(Vector3.BACK, ROLL_STEP * slot)
	return Transform3D(turned.scaled(Vector3.ONE * RADIUS * car_scale * _grow(age)), middle)


## The size share at an age: half at the start, all of it at SPARK_S, with the fast part first.
static func _grow(age: float) -> float:
	var left := 1.0 - age / HitLook.SPARK_S
	return lerpf(START_SHARE, 1.0, 1.0 - left * left)


func _put(slot: int, t: Transform3D) -> void:
	var at := slot * FLOATS
	for row in 3:
		_buffer[at + row * 4] = t.basis.x[row]
		_buffer[at + row * 4 + 1] = t.basis.y[row]
		_buffer[at + row * 4 + 2] = t.basis.z[row]
		_buffer[at + row * 4 + 3] = t.origin[row]
