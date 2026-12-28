## Low-shape meshes built in code, colored by vertex. One Mesher collects shapes into one surface (one draw).
extends RefCounted


class Mesher:
	static var _rings: Dictionary[int, PackedFloat64Array] = {}

	var _points := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _colors := PackedColorArray()
	## The arrays of the meshes added so far: the mobile renderer fetches them from the graphics card, which takes long.
	var _read: Dictionary[ArrayMesh, Array] = {}

	func triangles() -> int:
		return _points.size() / 3

	func mesh(material: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_COLOR] = _colors
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(0, material)
		return out

	## Adds a finished mesh of a Mesher's, moved by `at`: turns, shifts and one size for all three ways, no mirroring.
	func add_mesh(from: ArrayMesh, at: Transform3D) -> void:
		if not _read.has(from):
			_read[from] = from.surface_get_arrays(0)
		var arrays: Array = _read[from]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		_points.append_array(at * points)
		_normals.append_array(Transform3D(at.basis.orthonormalized()) * normals)
		_colors.append_array(colors)

	## Takes over what another Mesher holds, moved by `by`: nothing is read back from the graphics card, which stalls.
	func add_shifted(from: Mesher, by: Vector3 = Vector3.ZERO) -> void:
		_points.append_array(Transform3D(Basis.IDENTITY, by) * from._points)
		_normals.append_array(from._normals)
		_colors.append_array(from._colors)

	## One triangle (3 corners, 3 normals) facing the side its normals point to, whatever order the corners come in.
	func tri(p: PackedVector3Array, color: Color, n: PackedVector3Array) -> void:
		# Godot's front faces are clockwise.
		var clockwise := (p[1] - p[0]).cross(p[2] - p[0]).dot(n[0] + n[1] + n[2]) <= 0.0
		var second := 1 if clockwise else 2
		_add(p[0], n[0], color)
		_add(p[second], n[second], color)
		_add(p[3 - second], n[3 - second], color)

	func flat(a: Vector3, b: Vector3, c: Vector3, color: Color, out: Vector3) -> void:
		var n := (b - a).cross(c - a).normalized()
		if n.dot(out) < 0.0:
			n = -n
		tri([a, b, c], color, [n, n, n])

	## Four corners in order around the face.
	func quad(corners: PackedVector3Array, color: Color, out := Vector3.UP) -> void:
		flat(corners[0], corners[1], corners[2], color, out)
		flat(corners[0], corners[2], corners[3], color, out)

	func box(center: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
		for axis in 3:
			for side: float in [-1.0, 1.0]:
				var out := Vector3.ZERO
				out[axis] = side
				var u := Vector3.ZERO
				u[(axis + 1) % 3] = 1.0
				var v := Vector3.ZERO
				v[(axis + 2) % 3] = 1.0
				var corners := PackedVector3Array()
				for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					corners.append(center + turn * ((out + u * k.x + v * k.y) * size * 0.5))
				quad(corners, color, turn * out)

	## A round side along the turned Y axis, with flat ends. shape is (bottom radius, top radius, height).
	func cylinder(center: Vector3, shape: Vector3, color: Color, segments := 10, turn := Basis.IDENTITY) -> void:
		var up := turn * Vector3.UP
		var low := center - up * shape.z * 0.5
		var high := center + up * shape.z * 0.5
		var r0 := shape.x
		var r1 := shape.y
		for i in segments:
			var a := turn * Vector3(cos(TAU * i / segments), 0, sin(TAU * i / segments))
			var b := turn * Vector3(cos(TAU * (i + 1) / segments), 0, sin(TAU * (i + 1) / segments))
			var slope := (r0 - r1) / shape.z
			var na := (a + up * slope).normalized()
			var nb := (b + up * slope).normalized()
			tri([low + a * r0, low + b * r0, high + b * r1], color, [na, nb, nb])
			if r1 > 0.0:
				tri([low + a * r0, high + b * r1, high + a * r1], color, [na, nb, na])
				tri([high, high + a * r1, high + b * r1], color, [up, up, up])
			tri([low, low + a * r0, low + b * r0], color, [-up, -up, -up])

	## A smooth ball or egg. detail is (segments, rings); to_angle cuts off the bottom, for caps and domes.
	func ball(center: Vector3, radii: Vector3, color: Color, detail := Vector2i(10, 6), to_angle := PI) -> void:
		for r in detail.y:
			for s in detail.x:
				var p := PackedVector3Array()
				var n := PackedVector3Array()
				for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var down := to_angle * (r + k.y) / detail.y
					var around := TAU * (s + k.x) / detail.x
					var unit := Vector3(sin(down) * cos(around), cos(down), sin(down) * sin(around))
					p.append(center + unit * radii)
					n.append((unit / radii).normalized())
				if r > 0:
					tri([p[0], p[1], p[2]], color, [n[0], n[1], n[2]])
				if r < detail.y - 1 or to_angle < PI:
					tri([p[0], p[2], p[3]], color, [n[0], n[2], n[3]])

	## A rounded-rectangle block with a soft top edge: the toy shape of car bodies and walls. span is (bottom y,
	## top y) and edge is (corner radius, bevel).
	func block(center: Vector3, size: Vector2, span: Vector2, edge: Vector2, color: Color) -> void:
		var bevel := edge.y
		var rim := _rounded(size, edge.x)
		var inner := _rounded(size - Vector2.ONE * bevel * 2.0, maxf(edge.x - bevel, 0.02))
		var count := rim.size()
		var top := center + Vector3(0, span.y, 0)
		for i in count:
			var j := (i + 1) % count
			var a := center + Vector3(rim[i].x, span.x, rim[i].y)
			var b := center + Vector3(rim[j].x, span.x, rim[j].y)
			var c := center + Vector3(rim[j].x, span.y - bevel, rim[j].y)
			var d := center + Vector3(rim[i].x, span.y - bevel, rim[i].y)
			var out := Vector3(rim[i].x + rim[j].x, 0, rim[i].y + rim[j].y)
			quad([a, b, c, d], color, out)
			var e := center + Vector3(inner[i].x, span.y, inner[i].y)
			var f := center + Vector3(inner[j].x, span.y, inner[j].y)
			quad([d, c, f, e], color, out + Vector3.UP)
			flat(top, e, f, color, Vector3.UP)

	## A flat disc or ellipse lying on the ground: baked shade, the plaza.
	func disc(center: Vector3, radius: Vector2, color: Color, segments := 12) -> void:
		var ring := _ring(segments)
		# One triangle a corner, the middle first, all facing up: no normal or winding to work out, unlike tri().
		# The corners run clockwise seen from above, unless one radius is negative.
		var second := 1 if radius.x * radius.y >= 0.0 else 2
		var at := _points.size()
		_points.resize(at + segments * 3)
		var last := center + Vector3(ring[0] * radius.x, 0, ring[1] * radius.y)
		for i in range(2, ring.size(), 2):
			var next := center + Vector3(ring[i] * radius.x, 0, ring[i + 1] * radius.y)
			_points[at] = center
			_points[at + second] = last
			_points[at + 3 - second] = next
			last = next
			at += 3
		var paint := PackedColorArray()
		paint.resize(segments * 3)
		paint.fill(color)
		_colors.append_array(paint)
		var up := PackedVector3Array()
		up.resize(segments * 3)
		up.fill(Vector3.UP)
		_normals.append_array(up)

	# cos and sin of a disc's corners, from the first round to the first again, kept for each count of corners. Not
	# Vector2s, which would round them.
	static func _ring(segments: int) -> PackedFloat64Array:
		if not _rings.has(segments):
			var ring := PackedFloat64Array()
			for i in segments + 1:
				var a := TAU * i / segments
				ring.append(cos(a))
				ring.append(sin(a))
			_rings[segments] = ring
		return _rings[segments]

	func _add(p: Vector3, n: Vector3, color: Color) -> void:
		_points.append(p)
		_normals.append(n)
		_colors.append(color)

	static func _rounded(size: Vector2, corner: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		var half := size * 0.5 - Vector2.ONE * corner
		var centers: Array[Vector2] = [Vector2(half.x, half.y), Vector2(-half.x, half.y), Vector2(-half.x, -half.y),
			Vector2(half.x, -half.y)]
		for q in 4:
			for i in 4:
				var a := PI / 2.0 * (q + i / 3.0)
				out.append(centers[q] + Vector2(cos(a), sin(a)) * corner)
		return out
