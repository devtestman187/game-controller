## A skin cut from stone over carved_shapes.gd: measured on a grid ("surface nets"), thinned to few, large flat faces
## (fewer_faces.gd), each with a light edge at its ridges and a baked shade in the folds. In the light size the grid is
## the same, so that thin tips stay, but fewer faces are kept and no light edges are laid.
extends "res://tools/models/kit/carved_shapes.gd"

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Simpler := preload("res://tools/models/kit/fewer_faces.gd")
const CORNERS: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0),
	Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1)]
## How far out of the skin a fold is felt, and how dark a seam gets.
const FOLD := 3.2
const SEAM_SHADE := 0.74
## A ridge between two faces gets a light edge from this bend on (the cosine), this wide.
const RIDGE := 0.91
const EDGE_WIDE := 0.4
## How much lighter or darker one face may be than the next, as stones of one wall are.
const TONES := 0.035
## The light size keeps this share of the faces.
const LIGHT_SHARE := 0.6
## The tiny size keeps this share, but a small patch (a belly) not fewer than this, or its edge breaks into wedges.
const TINY_SHARE := 0.3
const TINY_FEWEST := 44
## Where the thinning gives up when no more corners can be joined. It is far above any real miss on purpose: the faces
## asked for decide how far a skin thins, the cheapest corners first. The miss grows with the fourth power of a shape's
## size, so a low limit stopped a large animal far above its faces.
const MOST_MISSED := 1.0e6

## How many faces the big size may keep.
var most_faces := 320
var _values := PackedFloat32Array()
var _size := Vector3i.ZERO
var _low := Vector3.ZERO
var _cell := 2.0
var _index := PackedInt32Array()
var _at := PackedVector3Array()
var _out := PackedVector3Array()
var _corners := PackedInt32Array()


## Lays the skin into m, measured with cells of this size between the two corners of a box around all shapes.
func lay(m: Mesher, low: Vector3, high: Vector3, cell: float) -> void:
	_measure(low, high, cell)
	var mesh := Simpler.new(_at, _corners)
	var keep := roundi(most_faces * (LIGHT_SHARE if Mesher.small else 1.0))
	if Mesher.tiny:
		keep = maxi(roundi(most_faces * TINY_SHARE), mini(most_faces, TINY_FEWEST))
	mesh.reduce(keep, MOST_MISSED)
	var faces := mesh.living()
	var outs: Array[Vector3] = []
	var beside: Dictionary[Vector2i, int] = {}
	for f in faces.size():
		outs.append(mesh.out_of(faces[f]))
		for k in 3:
			beside[Vector2i(faces[f][k], faces[f][(k + 1) % 3])] = f
	for f in faces.size():
		var p: Array[Vector3] = []
		var beyond: Array[Vector3] = []
		for k in 3:
			p.append(mesh.points[faces[f][k]])
			var other: int = beside.get(Vector2i(faces[f][(k + 1) % 3], faces[f][k]), f)
			beyond.append(outs[other])
		_carved(m, p, outs[f], beyond)


## Finds the skin's corners and faces on the grid.
func _measure(low: Vector3, high: Vector3, cell: float) -> void:
	_low = low
	_cell = cell
	_size = Vector3i(((high - low) / cell).ceil()) + Vector3i.ONE
	_values.resize(_size.x * _size.y * _size.z)
	for z in _size.z:
		for y in _size.y:
			for x in _size.x:
				_values[_slot(x, y, z)] = far(low + Vector3(x, y, z) * cell)
	_index.resize(_values.size())
	_index.fill(-1)
	_at.clear()
	_out.clear()
	_corners.clear()
	for z in _size.z - 1:
		for y in _size.y - 1:
			for x in _size.x - 1:
				_corner(Vector3i(x, y, z))
	for z in range(1, _size.z - 1):
		for y in range(1, _size.y - 1):
			for x in range(1, _size.x - 1):
				_faces(Vector3i(x, y, z))


func _slot(x: int, y: int, z: int) -> int:
	return x + _size.x * (y + _size.y * z)


## One corner of the skin in a cell it crosses, moved to where the flat sides around it meet.
func _corner(c: Vector3i) -> void:
	var on: Array[Vector3] = []
	for i in 8:
		for axis: int in [1, 2, 4]:
			if i & axis:
				continue
			var p := c + CORNERS[i]
			var q := c + CORNERS[i | axis]
			var a := _values[_slot(p.x, p.y, p.z)]
			var b := _values[_slot(q.x, q.y, q.z)]
			if (a < 0.0) != (b < 0.0):
				on.append(_low + Vector3(p).lerp(Vector3(q), a / (a - b)) * _cell)
	if on.is_empty():
		return
	var at := Vector3.ZERO
	var ways: Array[Vector3] = []
	for p in on:
		at += p / on.size()
		ways.append(normal(p))
	var start := at
	for step in 14:
		var push := Vector3.ZERO
		for i in on.size():
			push -= ways[i] * ways[i].dot(at - on[i])
		at += push / on.size() * 1.4
	if at.distance_to(start) > _cell:
		at = start
	_index[_slot(c.x, c.y, c.z)] = _at.size()
	_at.append(at)
	_out.append(normal(start))


## The up to three faces that cross the grid's edges from this point.
func _faces(c: Vector3i) -> void:
	var here := _values[_slot(c.x, c.y, c.z)] < 0.0
	for axis in 3:
		var step := Vector3i.ZERO
		step[axis] = 1
		var next := c + step
		if here == (_values[_slot(next.x, next.y, next.z)] < 0.0):
			continue
		var u := Vector3i.ZERO
		u[(axis + 1) % 3] = 1
		var v := Vector3i.ZERO
		v[(axis + 2) % 3] = 1
		var ids: Array[int] = []
		for k: Vector3i in [c, c - u, c - u - v, c - v]:
			ids.append(_index[_slot(k.x, k.y, k.z)])
		_keep(ids[0], ids[1], ids[2])
		_keep(ids[0], ids[2], ids[3])


## Keeps a face for later, its corners in the order that makes it look outward.
func _keep(a: int, b: int, c: int) -> void:
	var out := (_at[b] - _at[a]).cross(_at[c] - _at[a])
	if out.dot(_out[a] + _out[b] + _out[c]) < 0.0:
		_corners.append_array([a, c, b])
	else:
		_corners.append_array([a, b, c])


## A flat face in one color; at each ridge a light strip that looks halfway to the face beyond it.
func _carved(m: Mesher, p: Array[Vector3], out: Vector3, beyond: Array[Vector3]) -> void:
	var middle := (p[0] + p[1] + p[2]) / 3.0
	var color := color_at(middle)
	var tone := sin(out.x * 7.0 + out.y * 11.0 + out.z * 5.0) * TONES
	color = color.lightened(tone) if tone > 0.0 else color.darkened(-tone)
	var ridge: Array[float] = []
	for k in 3:
		var rises := beyond[k].dot(middle - p[k]) < 0.0
		ridge.append(EDGE_WIDE if not Mesher.small and rises and out.dot(beyond[k]) < RIDGE else 0.0)
	var inner := _drawn(p, ridge)
	if inner.is_empty():
		inner = p.duplicate()
		ridge = [0.0, 0.0, 0.0]
	m._tri(inner, [out, out, out], color, [_lit(inner[0], out), _lit(inner[1], out), _lit(inner[2], out)])
	for k in 3:
		if ridge[k] == 0.0:
			continue
		var j := (k + 1) % 3
		var way := (out + beyond[k]).normalized()
		var light := color.lightened(Mesher.EDGE_LIFT)
		m._tri([p[k], p[j], inner[j]], [way, way, way], light, [1.0, 1.0, 1.0])
		m._tri([p[k], inner[j], inner[k]], [way, way, way], light, [1.0, 1.0, 1.0])


## The triangle with each side moved inward by its own width; empty when it is too small for that.
static func _drawn(p: Array[Vector3], by: Array[float]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var twice := (p[1] - p[0]).cross(p[2] - p[0]).length()
	var taken := 0.0
	var high: Array[float] = []
	for k in 3:
		var long := p[k].distance_to(p[(k + 1) % 3])
		high.append(twice / maxf(long, 0.001))
		taken += by[k] / maxf(high[k], 0.001)
	if taken > 0.7:
		return out
	for k in 3:
		# Shares of the three corners: a corner lies as far from the side across from it as its share says.
		var share := Vector3.ZERO
		var before := (k + 2) % 3
		var next := (k + 1) % 3
		share[next] = by[before] / high[before]
		share[before] = by[k] / high[k]
		share[k] = 1.0 - share[next] - share[before]
		out.append(p[0] * share.x + p[1] * share.y + p[2] * share.z)
	return out


func _lit(p: Vector3, out: Vector3) -> float:
	return lerpf(SEAM_SHADE, 1.0, smoothstep(0.0, 0.85, far(p + out * FOLD) / FOLD))
