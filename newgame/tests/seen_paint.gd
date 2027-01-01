## How much of what is seen of a mesh is in one player's color: the mesh is drawn with a depth buffer, with no
## perspective, from the sides a race and its pictures look from, and the pixels that show the color are counted.
extends RefCounted

## The size of a pixel on the model, in car units.
const PIXEL := 0.05
## The ways to the eye: the TV's look from above, three quarters front and back, and the side.
const VIEWS: Array[Vector3] = [Vector3(0, 0.82, 0.57), Vector3(0.68, 0.41, -0.61), Vector3(-0.68, 0.41, 0.61),
	Vector3(1, 0.1, 0)]
## A shade of the color counts, down to this much of its strength.
const DEEPEST := 0.6


static func share(mesh: ArrayMesh, ink: Color) -> float:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var seen := 0
	var inked := 0
	for view in VIEWS:
		var drawn := _drawn(points, view.normalized())
		for corner: int in drawn.values():
			seen += 1
			inked += 1 if _shade_of(colors[corner], ink) else 0
	return float(inked) / maxf(seen, 1)


# Whether `color` is the ink, or the ink made darker.
static func _shade_of(color: Color, ink: Color) -> bool:
	var strongest := maxf(ink.r, maxf(ink.g, ink.b))
	var strength := maxf(color.r, maxf(color.g, color.b)) / strongest
	if strength < DEEPEST or strength > 1.02:
		return false
	var off := Vector3(color.r, color.g, color.b) - Vector3(ink.r, ink.g, ink.b) * strength
	return off.length() < 0.03


# Each covered pixel's nearest triangle, as that triangle's first corner.
static func _drawn(points: PackedVector3Array, to_eye: Vector3) -> Dictionary[Vector2i, int]:
	var right := Vector3.UP.cross(to_eye).normalized()
	var up := to_eye.cross(right)
	var near: Dictionary[Vector2i, float] = {}
	var out: Dictionary[Vector2i, int] = {}
	for first in range(0, points.size(), 3):
		var flat := PackedVector2Array()
		var deep := PackedFloat32Array()
		for i in 3:
			var p := points[first + i]
			flat.append(Vector2(p.dot(right), p.dot(up)) / PIXEL)
			deep.append(p.dot(to_eye))
		var area := (flat[1] - flat[0]).cross(flat[2] - flat[0])
		if absf(area) < 0.001:
			continue
		var low := flat[0].min(flat[1]).min(flat[2]).floor()
		var high := flat[0].max(flat[1]).max(flat[2]).ceil()
		for x in range(int(low.x), int(high.x)):
			for y in range(int(low.y), int(high.y)):
				var at := Vector2(x + 0.5, y + 0.5)
				var a := (flat[1] - at).cross(flat[2] - at) / area
				var b := (flat[2] - at).cross(flat[0] - at) / area
				if a < 0.0 or b < 0.0 or a + b > 1.0:
					continue
				var pixel := Vector2i(x, y)
				var depth := a * deep[0] + b * deep[1] + (1.0 - a - b) * deep[2]
				if not near.has(pixel) or depth > near[pixel]:
					near[pixel] = depth
					out[pixel] = first
	return out
