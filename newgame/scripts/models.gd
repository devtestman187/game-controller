## Low-shape meshes built in code, colored by vertex. One Mesher collects shapes into one surface (one draw).
extends RefCounted


class Mesher:
	## A box of 2 round the origin: its corners, its six sides as corners in order around each, and the sides' ways out.
	const BOX_CORNERS: Array[Vector3] = [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1),
		Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(-1, 1, 1), Vector3(1, 1, 1)]
	const BOX_SIDES: Array[Vector4i] = [Vector4i(0, 2, 6, 4), Vector4i(1, 3, 7, 5), Vector4i(0, 4, 5, 1),
		Vector4i(2, 6, 7, 3), Vector4i(0, 1, 3, 2), Vector4i(4, 5, 7, 6)]
	const BOX_OUT: Array[Vector3] = [Vector3.LEFT, Vector3.RIGHT, Vector3.DOWN, Vector3.UP, Vector3.FORWARD, Vector3.BACK]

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

	## One triangle facing the side its normals point to, whatever order the corners come in: the corners `at` of p, with
	## the normals at the same places of n. A shape whose triangles share corners works each out once and names them.
	func tri(p: PackedVector3Array, color: Color, n: PackedVector3Array, at := Vector3i(0, 1, 2)) -> void:
		var a := p[at.x]
		# Godot's front faces are clockwise.
		var clockwise := (p[at.y] - a).cross(p[at.z] - a).dot(n[at.x] + n[at.y] + n[at.z]) <= 0.0
		var second := at.y if clockwise else at.z
		var third := at.z if clockwise else at.y
		_points.append(a)
		_points.append(p[second])
		_points.append(p[third])
		_normals.append(n[at.x])
		_normals.append(n[second])
		_normals.append(n[third])
		_colors.append(color)
		_colors.append(color)
		_colors.append(color)

	func flat(a: Vector3, b: Vector3, c: Vector3, color: Color, out: Vector3) -> void:
		var across := (b - a).cross(c - a)
		var n := across.normalized()
		if n.dot(out) < 0.0:
			n = -n
		var clockwise := across.dot(n) <= 0.0
		_points.append(a)
		_points.append(b if clockwise else c)
		_points.append(c if clockwise else b)
		_normals.append(n)
		_normals.append(n)
		_normals.append(n)
		_colors.append(color)
		_colors.append(color)
		_colors.append(color)

	## Four corners in order around the face.
	func quad(corners: PackedVector3Array, color: Color, out := Vector3.UP) -> void:
		flat(corners[0], corners[1], corners[2], color, out)
		flat(corners[0], corners[2], corners[3], color, out)

	func box(center: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
		var p := PackedVector3Array()
		for corner in BOX_CORNERS:
			p.append(center + turn * (corner * size * 0.5))
		for i in BOX_SIDES.size():
			var side := BOX_SIDES[i]
			var out := turn * BOX_OUT[i]
			flat(p[side.x], p[side.y], p[side.z], color, out)
			flat(p[side.x], p[side.z], p[side.w], color, out)

	## A round side along the turned Y axis, with flat ends. shape is (bottom radius, top radius, height).
	func cylinder(center: Vector3, shape: Vector3, color: Color, segments := 10, turn := Basis.IDENTITY) -> void:
		var up := turn * Vector3.UP
		var low := center - up * shape.z * 0.5
		var high := center + up * shape.z * 0.5
		var lean := up * ((shape.x - shape.y) / shape.z)
		# The two ends' middles, then four corners for each step round: the side's low and high one, and the same two
		# with the normals of the ends.
		var p: PackedVector3Array = [low, high]
		var n: PackedVector3Array = [-up, up]
		var ring := _ring(segments)
		for i in segments + 1:
			var a := turn * Vector3(ring[i * 2], 0, ring[i * 2 + 1])
			var low_rim := low + a * shape.x
			var high_rim := high + a * shape.y
			var out := (a + lean).normalized()
			p.append_array([low_rim, high_rim, low_rim, high_rim])
			n.append_array([out, out, -up, up])
		for i in segments:
			var at := 2 + i * 4
			tri(p, color, n, Vector3i(at, at + 4, at + 5))
			if shape.y > 0.0:
				tri(p, color, n, Vector3i(at, at + 5, at + 1))
				tri(p, color, n, Vector3i(1, at + 3, at + 7))
			tri(p, color, n, Vector3i(0, at + 2, at + 6))

	## A smooth ball or egg. detail is (segments, rings); to_angle cuts off the bottom, for caps and domes.
	func ball(center: Vector3, radii: Vector3, color: Color, detail := Vector2i(10, 6), to_angle := PI) -> void:
		# Every corner once, ring by ring from the top; a ring's first corner comes again as its last.
		var p := PackedVector3Array()
		var n := PackedVector3Array()
		var ring := _ring(detail.x)
		for r in detail.y + 1:
			var down := to_angle * r / detail.y
			var wide := sin(down)
			var high := cos(down)
			for s in detail.x + 1:
				var unit := Vector3(wide * ring[s * 2], high, wide * ring[s * 2 + 1])
				p.append(center + unit * radii)
				n.append((unit / radii).normalized())
		for r in detail.y:
			for s in detail.x:
				var at := r * (detail.x + 1) + s
				var under := at + detail.x + 1
				if r > 0:
					tri(p, color, n, Vector3i(at, at + 1, under + 1))
				if r < detail.y - 1 or to_angle < PI:
					tri(p, color, n, Vector3i(at, under + 1, under))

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

	# cos and sin of a circle's corners, from the first round to the first again, kept for each count of corners. Not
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

	## One corner, for a pen with colors of its own at each.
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
