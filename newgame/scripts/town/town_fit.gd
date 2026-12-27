## How large a reward is drawn. A statue first: every finished model is brought to one stand width, and to a greatest
## height, whatever size its data is drawn at. Then, on its lot, one too wide to stay between the two fences (a
## dragon's wings, a windmill's flag) is drawn smaller. Both are measured from the drawn corners.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Stand := preload("res://scripts/town/town_stand.gd")

## A statue's windmill sails stand as a cross.
const SAILS := PI / 4.0
## A statue's own stand comes as wide as the round stand under the other rewards, in the stand's units.
const STATUE_STAND_WIDE := Stand.RADIUS * 2.0
## The greatest height of a statue from its foot, in the stand's units: just over the tallest of the first three
## models (the windmill, 72.6), so that they look as they did.
const STATUE_HIGHEST := 74.0
## A corner lower than this, in model units under the stand's top (y = 0), is a corner of the model's stand.
const UNDER_STAND_TOP := -1.0

## Each model's size, by its light data: measured once.
static var _statues: Dictionary[ModelData, float] = {}

## Kept free inside a fence line, in the world's units: the outer fences stand 0.12 in from the lot's edge, and a
## picket is 0.13 deep.
const FENCE_CLEAR := 0.2

## On a mesh: how far it reaches to the left and right of its reward's foot, in the reward's own units. A mesh is
## shared by all its rewards and always stands the same way, so it is measured once; on the mesh, so that it goes when
## the mesh does.
const REACH := &"town_reach"


## What the model of `data` (a light size's own data) is drawn at as a statue, in the stand's units.
static func statue_size(data: ModelData) -> float:
	if not _statues.has(data):
		_statues[data] = _measure_statue(data)
	return _statues[data]


# From the corners as they are drawn: the spinning parts turned as the statue holds them.
static func _measure_statue(data: ModelData) -> float:
	var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
	var left := INF
	var right := -INF
	var high := 0.0
	for i in points.size():
		var at := points[i]
		# The shader turns the other way round from ToyModel.sail_angle.
		if (data.spin_parts >> int(marks[i].x + 0.5)) & 1 == 1:
			at = data.hub + (at - data.hub).rotated(data.axle.normalized(), -SAILS)
		if at.y < UNDER_STAND_TOP:
			left = minf(left, at.x)
			right = maxf(right, at.x)
		high = maxf(high, at.y)
	var out := STATUE_HIGHEST / (high + data.base_height)
	# Data with no stand is sized by its height alone.
	if right > left:
		out = minf(out, STATUE_STAND_WIDE / (right - left))
	return out


## The size for `reward` standing at `x` on the lot with this middle, `apart` wide: `size` or less.
static func size_on_lot(reward: Node3D, x: float, size: float, middle_x: float, apart: float) -> float:
	var reach := _reach(reward, Transform3D.IDENTITY)
	var half := apart * 0.5 - FENCE_CLEAR
	var out := size
	if reach.x > 0.0:
		out = minf(out, (x - middle_x + half) / reach.x)
	if reach.y > 0.0:
		out = minf(out, (middle_x + half - x) / reach.y)
	return out


# Left (x) and right (y) of the foot, for all meshes under `node`.
static func _reach(node: Node3D, place: Transform3D) -> Vector2:
	var out := Vector2.ZERO
	var part := node as MeshInstance3D
	if part != null:
		if not part.mesh.has_meta(REACH):
			part.mesh.set_meta(REACH, _measure(part, place))
		out = part.mesh.get_meta(REACH)
	for child in node.get_children():
		var below := child as Node3D
		if below != null:
			out = out.max(_reach(below, place * below.transform))
	return out


static func _measure(part: MeshInstance3D, place: Transform3D) -> Vector2:
	var out := Vector2.ZERO
	var paint := part.material_override as ShaderMaterial
	for surface in part.mesh.get_surface_count():
		var arrays := part.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if paint != null:
			points = _sails_turned(points, arrays[Mesh.ARRAY_TEX_UV], paint)
		for point in points:
			var x := (place * point).x
			out = out.max(Vector2(-x, x))
	return out


# The model's shader turns the spinning parts, so their corners are turned here the same way.
static func _sails_turned(points: PackedVector3Array, marks: PackedVector2Array,
		paint: ShaderMaterial) -> PackedVector3Array:
	var spins: int = paint.get_shader_parameter("spin_parts")
	var hub: Vector3 = paint.get_shader_parameter("hub")
	var axle: Vector3 = paint.get_shader_parameter("axle")
	var turn: float = paint.get_shader_parameter("sail_angle")
	var out := points.duplicate()
	for i in out.size():
		if (spins >> int(marks[i].x + 0.5)) & 1 == 1:
			out[i] = hub + (out[i] - hub).rotated(axle.normalized(), turn)
	return out
