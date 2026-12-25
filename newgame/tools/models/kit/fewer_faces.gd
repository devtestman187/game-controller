## Takes corners out of a closed mesh where they are missed least: flat parts become few large faces, ridges stay. Each
## corner remembers the planes around it and how far a new place would be from them ("quadric error").
extends RefCounted

## Each round the error that is let through grows by this much, from the first.
const FIRST_MISSED := 0.0005
const MISSED_GROWS := 1.7

var points := PackedVector3Array()
var _faces: Array[Vector3i] = []
var _alive: Array[bool] = []
var _count := 0
## The faces around each corner, and its planes: xx xy xz yy yz zz, x y z, and the rest.
var _around: Array[PackedInt32Array] = []
var _planes: Array[PackedFloat64Array] = []


func _init(at: PackedVector3Array, corners: PackedInt32Array) -> void:
	points = at.duplicate()
	for i in points.size():
		_around.append(PackedInt32Array())
		var none := PackedFloat64Array()
		none.resize(10)
		_planes.append(none)
	for i in range(0, corners.size(), 3):
		var f := Vector3i(corners[i], corners[i + 1], corners[i + 2])
		_faces.append(f)
		_alive.append(true)
		_count += 1
		for k in 3:
			_around[f[k]].append(_faces.size() - 1)
			_add_plane(f[k], f)


## Works from the least missed corners up, until so few faces are left or a corner would be missed more than "most".
func reduce(target: int, most: float) -> void:
	var limit := FIRST_MISSED
	while _count > target and limit < most:
		for f in _faces.size():
			if _count <= target:
				return
			for k in 3:
				if _alive[f] and _join(_faces[f][k], _faces[f][(k + 1) % 3], limit):
					break
		limit *= MISSED_GROWS


func living() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for f in _faces.size():
		if _alive[f]:
			out.append(_faces[f])
	return out


func out_of(f: Vector3i) -> Vector3:
	return (points[f.y] - points[f.x]).cross(points[f.z] - points[f.x]).normalized()


func _add_plane(i: int, f: Vector3i) -> void:
	var across := (points[f.y] - points[f.x]).cross(points[f.z] - points[f.x])
	var n := across.normalized()
	var d := -n.dot(points[f.x])
	var size := across.length() * 0.5
	var terms: Array[float] = [n.x * n.x, n.x * n.y, n.x * n.z, n.y * n.y, n.y * n.z, n.z * n.z, n.x * d, n.y * d,
		n.z * d, d * d]
	for k in 10:
		_planes[i][k] += terms[k] * size


static func _missed(q: PackedFloat64Array, p: Vector3) -> float:
	return q[0] * p.x * p.x + q[3] * p.y * p.y + q[5] * p.z * p.z + 2.0 * (q[1] * p.x * p.y + q[2] * p.x * p.z
		+ q[4] * p.y * p.z + q[6] * p.x + q[7] * p.y + q[8] * p.z) + q[9]


## Joins two neighbors into one corner at the best place, unless that is missed more than the limit or folds a face.
func _join(a: int, b: int, limit: float) -> bool:
	var q := _planes[a].duplicate()
	for k in 10:
		q[k] += _planes[b][k]
	var best := _best(q, points[a], points[b])
	if _missed(q, best) > limit or not _is_simple(a, b) or _folds(Vector2i(a, b), best) or _folds(Vector2i(b, a), best):
		return false
	points[a] = best
	_planes[a] = q
	for f in _around[b]:
		if not _alive[f]:
			continue
		var c := _faces[f]
		if c.x == a or c.y == a or c.z == a:
			_alive[f] = false
			_count -= 1
			continue
		for k in 3:
			if c[k] == b:
				c[k] = a
		_faces[f] = c
		_around[a].append(f)
	_around[b] = PackedInt32Array()
	return true


static func _best(q: PackedFloat64Array, a: Vector3, b: Vector3) -> Vector3:
	var all := Basis(Vector3(q[0], q[1], q[2]), Vector3(q[1], q[3], q[4]), Vector3(q[2], q[4], q[5]))
	var middle := (a + b) * 0.5
	var size := q[0] + q[3] + q[5]
	if absf(all.determinant()) > 0.0004 * size * size * size:
		var p := all.inverse() * -Vector3(q[6], q[7], q[8])
		if p.distance_to(middle) < a.distance_to(b) * 1.2:
			return p
	var out := middle
	for p: Vector3 in [a, b]:
		if _missed(q, p) < _missed(q, out):
			out = p
	return out


## Two corners may be joined only if exactly two others touch both; else the skin would pinch.
func _is_simple(a: int, b: int) -> bool:
	var beside: Dictionary[int, bool] = {}
	for f in _around[a]:
		if _alive[f]:
			for k in 3:
				beside[_faces[f][k]] = true
	var both: Dictionary[int, bool] = {}
	for f in _around[b]:
		if _alive[f]:
			for k in 3:
				var i := _faces[f][k]
				if i != a and i != b and beside.has(i):
					both[i] = true
	return both.size() == 2


## Whether a face around pair.x would turn over or become a sliver when that corner goes to "to" to join pair.y.
func _folds(pair: Vector2i, to: Vector3) -> bool:
	for f in _around[pair.x]:
		if not _alive[f]:
			continue
		var c := _faces[f]
		if c.x == pair.y or c.y == pair.y or c.z == pair.y:
			continue
		var p: Array[Vector3] = []
		for k in 3:
			p.append(to if c[k] == pair.x else points[c[k]])
		var new_out := (p[1] - p[0]).cross(p[2] - p[0])
		var long := maxf(p[0].distance_to(p[1]), maxf(p[1].distance_to(p[2]), p[2].distance_to(p[0])))
		if new_out.normalized().dot(out_of(c)) < 0.45 or new_out.length() < long * long * 0.06:
			return true
	return false
