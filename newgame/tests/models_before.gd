## The shapes of models.gd as they were worked out before its corners were shared (each corner anew for each triangle),
## to hold the new ones against, corner by corner. It goes with the next change that is meant to be seen.
extends RefCounted

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()


func tri(p: PackedVector3Array, color: Color, n: PackedVector3Array) -> void:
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


func _add(p: Vector3, n: Vector3, color: Color) -> void:
	points.append(p)
	normals.append(n)
	colors.append(color)
