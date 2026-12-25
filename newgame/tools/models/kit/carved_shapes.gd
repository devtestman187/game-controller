## The soft shapes an animal's skin is carved from: limbs and eggs with flat sides, and the seams between them cut off
## at an angle. far() is how far outside them a point is (below 0: inside). carved_skin.gd lays the faces.
extends RefCounted


class Cut:
	## The flat sides look these ways: six straight ones, twelve over the edges, eight over the corners.
	static var ways := PackedVector3Array()
	var a := Vector3.ZERO
	var along := Vector3.ZERO
	var radii := Vector2.ZERO
	var frame := Basis.IDENTITY
	var reach := PackedFloat32Array()
	var bound := 0.0
	var color := Color.WHITE

	static func _static_init() -> void:
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					if x != 0 or y != 0 or z != 0:
						ways.append(Vector3(x, y, z).normalized())

	func near(p: Vector3) -> float:
		return (p - a - along * 0.5).length() - bound

	func far(p: Vector3) -> float:
		var out := -1000.0
		if not reach.is_empty():
			var q := frame * (p - a)
			for i in ways.size():
				out = maxf(out, ways[i].dot(q) - reach[i])
			return out
		var t := clampf((p - a).dot(along) / along.length_squared(), 0.0, 1.0)
		var v := frame * (p - a - along * t)
		for way in ways:
			out = maxf(out, way.dot(v))
		return out - lerpf(radii.x, radii.y, t)


## How far the seam between two shapes is cut off.
var seam := 1.3
var _cuts: Array[Cut] = []


## A limb from a to b with its radius at each end.
func limb(a: Vector3, b: Vector3, radii: Vector2, color: Color) -> void:
	var c := Cut.new()
	c.a = a
	c.along = b - a
	c.radii = radii * 0.97
	c.bound = c.along.length() * 0.5 + maxf(radii.x, radii.y) * 1.2
	c.frame = Basis(Quaternion(Vector3.UP, c.along.normalized())).transposed()
	c.color = color
	_cuts.append(c)


func egg(at: Vector3, radii: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
	var c := Cut.new()
	c.a = at
	c.frame = turn.transposed()
	c.bound = maxf(radii.x, maxf(radii.y, radii.z)) * 1.25
	c.color = color
	for way in Cut.ways:
		# The straight sides are cut a little deeper, so they are the largest.
		var straight := absf(way.x) + absf(way.y) + absf(way.z) < 1.1
		c.reach.append((way * radii).length() * (0.93 if straight else 0.985))
	_cuts.append(c)


func far(p: Vector3) -> float:
	var out := 1000.0
	for c in _cuts:
		if c.near(p) > out + seam * 2.0:
			continue
		var d := c.far(p)
		out = minf(minf(out, d), (out + d) * 0.7071 - seam * 0.7071)
	return out


func normal(p: Vector3) -> Vector3:
	var e := 0.15
	return Vector3(far(p + Vector3(e, 0, 0)) - far(p - Vector3(e, 0, 0)),
		far(p + Vector3(0, e, 0)) - far(p - Vector3(0, e, 0)),
		far(p + Vector3(0, 0, e)) - far(p - Vector3(0, 0, e))).normalized()


## Where a look from outside along "way" meets the skin: z points out of it, y as far up as it can.
func touch(from: Vector3, way: Vector3) -> Transform3D:
	var p := from
	for i in 60:
		var d := far(p)
		if d < 0.02:
			break
		p += way.normalized() * d * 0.8
	var z := normal(p)
	var x := Vector3.UP.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), p)


## The color of the shape a point is nearest to.
func color_at(p: Vector3) -> Color:
	var best := 1000.0
	var out := Color.WHITE
	for c in _cuts:
		var d := c.far(p)
		if d < best:
			best = d
			out = c.color
	return out
