## The show's effects: the prize that flies in as the new floor with a trail of stars, and the confetti over the winner.
## All of it is placed from the acts and the clock: no tween and no particle system.
extends Node3D

const Kit := preload("res://scripts/speed_kit.gd")
const Models := preload("res://scripts/models.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const Limits := preload("res://scripts/limits.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Step := preload("res://scripts/town/town_step.gd")
const TitleActs := preload("res://scripts/title/title_acts.gd")

const SPARKS := 16
const TRAIL := 8
const CONFETTI := 24
## How large the prize starts, in units, and the share of its floor's height it ends at.
const BIG := 5.2
const INTO_FLOOR := 0.8
const CONFETTI_S := 1.8
const SPARK_COLOR := Color("#fff3a0")

var _kit := Kit.new()
var _puzzle := ""
var _ink := Color.WHITE
var _flyer := Node3D.new()
var _sparks: MultiMeshInstance3D
## Some spark had a size when they were last placed.
var _sparkling := false
var _confetti: MultiMeshInstance3D
var _bits: Array[Vector3] = []
var _speeds := PackedFloat32Array()


## In the tree from the start: a street left before its last step frees it too.
func _init() -> void:
	_flyer.name = "Flyer"
	_flyer.visible = false
	add_child(_flyer)


## Set before steps(): which prize flies and in whose color.
func configure(puzzle: String, ink: Color) -> void:
	_puzzle = puzzle
	_ink = ink


func steps() -> Array[Step]:
	return [Step.new("flying prize", _build_flyer), Step.new("sparks", _build_specks)]


## `goal` is the middle of the new floor, `high` its height, `head` the winner's toy.
func pose(acts: TitleActs, time_s: float, goal: Vector3, high: float, head: Vector3) -> void:
	_pose_flyer(acts, goal, high)
	_pose_sparks(acts, time_s, goal)
	_pose_confetti(acts, head)


## Where the prize is at `share` of its way: from off the right edge, in one high arc, into the floor.
static func way(share: float, goal: Vector3) -> Vector3:
	var go := smoothstep(0.0, 1.0, share)
	var from := Vector3(24.0, 6.0, 9.0)
	var over := Vector3(goal.x + 9.0, goal.y + 5.5, 10.0)
	return from.lerp(over, go).lerp(over.lerp(goal, go), go)


func _pose_flyer(acts: TitleActs, goal: Vector3, high: float) -> void:
	_flyer.visible = acts.fly >= 0.0
	if not _flyer.visible:
		return
	var go := smoothstep(0.0, 1.0, acts.fly)
	var size := lerpf(BIG, high * INTO_FLOOR, smoothstep(0.55, 1.0, acts.fly))
	var turn := Basis(Vector3.UP, -0.9 * (1.0 - go)) * Basis(Vector3.BACK, 0.18 * sin(acts.fly * PI))
	_flyer.transform = Transform3D(turn.scaled(Vector3.ONE * size), way(acts.fly, goal))


# The first TRAIL sparks follow the prize; the rest open in a ring where it lands.
func _pose_sparks(acts: TitleActs, time_s: float, goal: Vector3) -> void:
	var ring := acts.cheer_s / 0.55
	var seen := acts.fly >= 0.0 or (acts.cheer_s >= 0.0 and ring < 1.0)
	# They stay in the picture, without a size, so that their shader is there when the prize comes.
	if not seen and not _sparkling:
		return
	_sparkling = seen
	for i in SPARKS:
		var at := Vector3.ZERO
		var size := 0.0
		if i < TRAIL:
			var back := acts.fly - 0.07 * (i + 1)
			if acts.fly >= 0.0 and back > 0.0:
				at = way(back, goal) + Vector3(sin(i * 3.7) * 0.9, cos(i * 2.9) * 0.9, 0.5)
				size = 0.65 * (1.0 - i / (TRAIL + 1.0))
		elif acts.cheer_s >= 0.0 and ring < 1.0:
			var a := TAU * (i - TRAIL) / (SPARKS - TRAIL)
			at = goal + Vector3(cos(a) * (1.6 + ring * 2.8), sin(a) * (1.2 + ring * 2.0), 1.2)
			size = 0.75 * (1.0 - ring)
		var turn := Basis(Vector3.BACK, time_s * 3.0 + i).scaled_local(Vector3.ONE * size)
		_sparks.multimesh.set_instance_transform(i, Transform3D(turn, at))


func _pose_confetti(acts: TitleActs, head: Vector3) -> void:
	var age := acts.cheer_s
	_confetti.visible = age >= 0.0 and age < CONFETTI_S
	if not _confetti.visible:
		return
	var from := head + Vector3(0, 2.8, 0.6)
	var flight := (1.0 - exp(-age * 1.7)) / 1.7
	for i in CONFETTI:
		var way_out := _bits[i]
		var at := from + way_out * _speeds[i] * flight + Vector3(0, -0.8 * age * age, 0)
		var size := 1.0 - smoothstep(CONFETTI_S - 0.6, CONFETTI_S, age)
		var turn := Basis(way_out.normalized(), age * 7.0 + i).scaled(Vector3.ONE * size)
		_confetti.multimesh.set_instance_transform(i, Transform3D(turn, at))


func _build_flyer() -> void:
	var statue := HouseStatue.of(_puzzle, _ink)
	if statue == null:
		return
	var box := statue.bounds
	var arrays := statue.arrays.duplicate()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _kit.material)
	var model := _kit.instance(mesh, "Prize", false, _flyer)
	# One unit large, with its middle at the node's origin.
	var one := 1.0 / maxf(box.size.x, box.size.y)
	model.transform = Transform3D(Basis.from_scale(Vector3.ONE * one), -box.get_center() * one)


func _build_specks() -> void:
	var star := Models.Mesher.new()
	for i in 4:
		var a := TAU * i / 4.0
		var tip := Vector3(cos(a), sin(a), 0)
		var left := Vector3(cos(a + PI / 4.0), sin(a + PI / 4.0), 0) * 0.34
		var right := Vector3(cos(a - PI / 4.0), sin(a - PI / 4.0), 0) * 0.34
		star.flat(Vector3.ZERO, right, tip, Color.WHITE, Vector3.BACK)
		star.flat(Vector3.ZERO, tip, left, Color.WHITE, Vector3.BACK)
	_sparks = _many("Sparks", star.mesh(null), SPARKS, SPARK_COLOR)
	var quad := Models.Mesher.new()
	quad.quad([Vector3(-0.24, -0.15, 0), Vector3(0.24, -0.15, 0), Vector3(0.24, 0.15, 0), Vector3(-0.24, 0.15, 0)],
		Color.WHITE, Vector3.BACK)
	_confetti = _many("Confetti", quad.mesh(null), CONFETTI, Color.WHITE)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for i in CONFETTI:
		_confetti.multimesh.set_instance_color(i, PlayerColors.of(i % Limits.PLAYER_COLORS))
		_bits.append(Vector3(random.randf_range(-1.2, 1.2), random.randf_range(0.1, 0.8), random.randf_range(-0.3, 0.3)))
		_speeds.append(random.randf_range(4.0, 7.0))
	_confetti.visible = false


func _many(node_name: String, mesh: ArrayMesh, count: int, color: Color) -> MultiMeshInstance3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = color
	paint.vertex_color_use_as_albedo = true
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = node_name == "Confetti"
	many.mesh = mesh
	many.instance_count = count
	for i in count:
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var out := MultiMeshInstance3D.new()
	out.name = node_name
	out.multimesh = many
	out.material_override = paint
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.custom_aabb = AABB(Vector3(-50, -5, -20), Vector3(100, 45, 50))
	add_child(out)
	return out
