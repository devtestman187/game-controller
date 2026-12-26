## A smooth surface through rings of corners, added to a Mesher: cones, tufts, locks, peaks. Every corner has one
## normal for all its triangles, so that an ink outline pushed out along the normals stays even.
extends RefCounted

const Models := preload("res://scripts/models.gd")


## `sides` corners round `middle`: `across` to each side, `front` one way out of that line and `back` the other.
static func oval(middle: Vector3, across: Vector3, front: Vector3, back: Vector3, sides: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in sides:
		var a := TAU * i / sides
		out.append(middle + across * cos(a) + (front if sin(a) >= 0.0 else -back) * sin(a))
	return out


## The skin over the rings, each of the same number of corners going round the same way. A ring of one place closes
## the surface there.
static func skin(m: Models.Mesher, rings: Array[PackedVector3Array], color: Color) -> void:
	var normals := _normals(rings)
	var sides := rings[0].size()
	for i in rings.size() - 1:
		for j in sides:
			var k := (j + 1) % sides
			_triangle(m, [rings[i][j], rings[i][k], rings[i + 1][k]], color,
				[normals[i][j], normals[i][k], normals[i + 1][k]])
			_triangle(m, [rings[i][j], rings[i + 1][k], rings[i + 1][j]], color,
				[normals[i][j], normals[i + 1][k], normals[i + 1][j]])


## Nothing where two corners fall together, as at a closed end.
static func _triangle(m: Models.Mesher, p: PackedVector3Array, color: Color, n: PackedVector3Array) -> void:
	if p[0].is_equal_approx(p[1]) or p[1].is_equal_approx(p[2]) or p[2].is_equal_approx(p[0]):
		return
	m.tri(p, color, n)


static func _middle(ring: PackedVector3Array) -> Vector3:
	var out := Vector3.ZERO
	for p in ring:
		out += p / ring.size()
	return out


## Each corner's way out, from the corners beside it round its ring and along the rings.
static func _normals(rings: Array[PackedVector3Array]) -> Array[PackedVector3Array]:
	var sides := rings[0].size()
	var last := rings.size() - 1
	var out: Array[PackedVector3Array] = []
	var volume := 0.0
	var centre := Vector3.ZERO
	for ring in rings:
		centre += _middle(ring) / rings.size()
	for i in rings.size():
		var here := PackedVector3Array()
		var closed := rings[i][0].is_equal_approx(rings[i][sides / 2])
		for j in sides:
			var round_way := rings[i][(j + 1) % sides] - rings[i][(j + sides - 1) % sides]
			var along := rings[mini(i + 1, last)][j] - rings[maxi(i - 1, 0)][j]
			here.append(round_way.cross(along).normalized())
			if i < last:
				var a := rings[i][j] - centre
				var b := rings[i][(j + 1) % sides] - centre
				var c := rings[i + 1][(j + 1) % sides] - centre
				var d := rings[i + 1][j] - centre
				volume += a.dot(b.cross(c)) + a.dot(c.cross(d))
		if closed:
			var from := _middle(rings[i + 1 if i == 0 else i - 1])
			here.fill((_middle(rings[i]) - from).normalized())
		out.append(here)
	if volume < 0.0:
		for i in rings.size():
			if not rings[i][0].is_equal_approx(rings[i][sides / 2]):
				for j in sides:
					out[i][j] = -out[i][j]
	return out
