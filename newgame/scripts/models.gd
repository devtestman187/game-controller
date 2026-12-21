## Low-shape meshes built in code, colored by vertex. One Mesher collects shapes into one surface (one draw).
extends RefCounted


class Mesher:
	var _points := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _colors := PackedColorArray()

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

	## One triangle facing the side its normals point to, whatever order the corners come in.
	func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, na: Vector3, nb: Vector3, nc: Vector3) -> void:
		# Godot's front faces are clockwise.
		if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
			_add(a, na, color)
			_add(c, nc, color)
			_add(b, nb, color)
		else:
			_add(a, na, color)
			_add(b, nb, color)
			_add(c, nc, color)

	func flat(a: Vector3, b: Vector3, c: Vector3, color: Color, out: Vector3) -> void:
		var n := (b - a).cross(c - a).normalized()
		if n.dot(out) < 0.0:
			n = -n
		tri(a, b, c, color, n, n, n)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, out := Vector3.UP) -> void:
		flat(a, b, c, color, out)
		flat(a, c, d, color, out)

	func box(center: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
		for axis in 3:
			for side: float in [-1.0, 1.0]:
				var out := Vector3.ZERO
				out[axis] = side
				var u := Vector3.ZERO
				u[(axis + 1) % 3] = 1.0
				var v := Vector3.ZERO
				v[(axis + 2) % 3] = 1.0
				var corners: Array[Vector3] = []
				for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					corners.append(center + turn * ((out + u * k.x + v * k.y) * size * 0.5))
				quad(corners[0], corners[1], corners[2], corners[3], color, turn * out)

	## A round side from radius r0 (bottom) to r1 (top) along the turned Y axis, with flat ends.
	func cylinder(center: Vector3, r0: float, r1: float, height: float, color: Color, segments := 10,
			turn := Basis.IDENTITY) -> void:
		var up := turn * Vector3.UP
		var low := center - up * height * 0.5
		var high := center + up * height * 0.5
		for i in segments:
			var a := turn * Vector3(cos(TAU * i / segments), 0, sin(TAU * i / segments))
			var b := turn * Vector3(cos(TAU * (i + 1) / segments), 0, sin(TAU * (i + 1) / segments))
			var slope := (r0 - r1) / height
			var na := (a + up * slope).normalized()
			var nb := (b + up * slope).normalized()
			tri(low + a * r0, low + b * r0, high + b * r1, color, na, nb, nb)
			if r1 > 0.0:
				tri(low + a * r0, high + b * r1, high + a * r1, color, na, nb, na)
				tri(high, high + a * r1, high + b * r1, color, up, up, up)
			tri(low, low + a * r0, low + b * r0, color, -up, -up, -up)

	## A smooth ball or egg. from_ring cuts off the bottom, for caps and domes.
	func ball(center: Vector3, radii: Vector3, color: Color, segments := 10, rings := 6, turn := Basis.IDENTITY,
			to_angle := PI) -> void:
		for r in rings:
			for s in segments:
				var p: Array[Vector3] = []
				var n: Array[Vector3] = []
				for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var down := to_angle * (r + k.y) / rings
					var round := TAU * (s + k.x) / segments
					var unit := Vector3(sin(down) * cos(round), cos(down), sin(down) * sin(round))
					p.append(center + turn * (unit * radii))
					n.append((turn * (unit / radii)).normalized())
				if r > 0:
					tri(p[0], p[1], p[2], color, n[0], n[1], n[2])
				if r < rings - 1 or to_angle < PI:
					tri(p[0], p[2], p[3], color, n[0], n[2], n[3])

	## A rounded-rectangle block from y0 to y1, with a soft top edge: the toy shape of car bodies and walls.
	func block(center: Vector3, size: Vector2, y0: float, y1: float, corner: float, bevel: float, color: Color) -> void:
		var rim := _rounded(size, corner)
		var inner := _rounded(size - Vector2.ONE * bevel * 2.0, maxf(corner - bevel, 0.02))
		var count := rim.size()
		var top := center + Vector3(0, y1, 0)
		for i in count:
			var j := (i + 1) % count
			var a := center + Vector3(rim[i].x, y0, rim[i].y)
			var b := center + Vector3(rim[j].x, y0, rim[j].y)
			var c := center + Vector3(rim[j].x, y1 - bevel, rim[j].y)
			var d := center + Vector3(rim[i].x, y1 - bevel, rim[i].y)
			var out := Vector3(rim[i].x + rim[j].x, 0, rim[i].y + rim[j].y)
			quad(a, b, c, d, color, out)
			var e := center + Vector3(inner[i].x, y1, inner[i].y)
			var f := center + Vector3(inner[j].x, y1, inner[j].y)
			quad(d, c, f, e, color, out + Vector3.UP)
			flat(top, e, f, color, Vector3.UP)

	## A flat disc or ellipse lying on the ground: baked shade, the plaza.
	func disc(center: Vector3, radius: Vector2, color: Color, segments := 12) -> void:
		for i in segments:
			var a := TAU * i / segments
			var b := TAU * (i + 1) / segments
			flat(center, center + Vector3(cos(a) * radius.x, 0, sin(a) * radius.y),
				center + Vector3(cos(b) * radius.x, 0, sin(b) * radius.y), color, Vector3.UP)

	func _add(p: Vector3, n: Vector3, color: Color) -> void:
		_points.append(p)
		_normals.append(n)
		_colors.append(color)

	static func _rounded(size: Vector2, corner: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		var half := size * 0.5 - Vector2.ONE * corner
		var centers := [Vector2(half.x, half.y), Vector2(-half.x, half.y), Vector2(-half.x, -half.y),
			Vector2(half.x, -half.y)]
		for q in 4:
			for i in 4:
				var a := PI / 2.0 * (q + i / 3.0)
				out.append(centers[q] + Vector2(cos(a), sin(a)) * corner)
		return out
