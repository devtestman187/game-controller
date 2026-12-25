## How small a reward must be drawn to stay between its lot's two fences: a wide model (a dragon's wings, a
## windmill's flag) is drawn smaller, one that fits keeps its size. Measured from the drawn corners.
extends RefCounted

## Kept free inside a fence line, in the world's units: the outer fences stand 0.12 in from the lot's edge, and a
## picket is 0.13 deep.
const FENCE_CLEAR := 0.2

## How far each mesh reaches to the left and right of its reward's foot, in the reward's own units. A mesh is shared
## by all its rewards and always stands the same way, so it is measured once.
static var _reaches: Dictionary[Mesh, Vector2] = {}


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
		if not _reaches.has(part.mesh):
			_reaches[part.mesh] = _measure(part, place)
		out = _reaches[part.mesh]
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
