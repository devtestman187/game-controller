## A model's mesh seen straight from the front, drawn without a window into a grid: in each cell the color of the face
## that lies furthest forward, or nothing. It lets a test measure what a child sees (a silhouette, the rings of a lens).
extends RefCounted

var low := Vector2.ZERO
var cells := Vector2i.ZERO
## Cells to one model unit.
var fine := 1.0
var _paint := PackedColorArray()
var _depth := PackedFloat32Array()


## Draws the triangles of the mesh arrays whose part is in "parts"; per_unit is the grid's fineness.
func _init(arrays: Array, parts: PackedInt32Array, per_unit: float) -> void:
	fine = per_unit
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	var high := Vector2(-INF, -INF)
	low = Vector2(INF, INF)
	for i in range(0, index.size(), 3):
		if not parts.has(int(marks[index[i]].x + 0.5)):
			continue
		kept.append(i)
		for k in 3:
			var p := points[index[i + k]]
			low = low.min(Vector2(p.x, p.y))
			high = high.max(Vector2(p.x, p.y))
	if kept.is_empty():
		return
	cells = Vector2i(((high - low) * fine).ceil())
	_paint.resize(cells.x * cells.y)
	_depth.resize(cells.x * cells.y)
	_depth.fill(-INF)
	for i in kept:
		_draw([points[index[i]], points[index[i + 1]], points[index[i + 2]]], colors[index[i]])


func _draw(p: Array[Vector3], color: Color) -> void:
	var s: Array[Vector2] = []
	for k in 3:
		s.append((Vector2(p[k].x, p[k].y) - low) * fine)
	var area := (s[1] - s[0]).cross(s[2] - s[0])
	if absf(area) < 1e-6:
		return
	var from := Vector2i(s[0].min(s[1]).min(s[2]).floor()).max(Vector2i.ZERO)
	var to := Vector2i(s[0].max(s[1]).max(s[2]).ceil()).min(cells)
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			var m := Vector2(x + 0.5, y + 0.5)
			var a := (s[2] - s[1]).cross(m - s[1]) / area
			var b := (s[0] - s[2]).cross(m - s[2]) / area
			if a < 0.0 or b < 0.0 or a + b > 1.0:
				continue
			var depth := a * p[0].z + b * p[1].z + (1.0 - a - b) * p[2].z
			var slot := y * cells.x + x
			if depth > _depth[slot]:
				_depth[slot] = depth
				_paint[slot] = Color(color.r, color.g, color.b)


## Whether a face covers the cell.
func seen(x: int, y: int) -> bool:
	return _depth[y * cells.x + x] > -INF


## The color at a model point, or one with alpha 0 where nothing is.
func at(point: Vector2) -> Color:
	var c := Vector2i(((point - low) * fine).floor())
	if c.x < 0 or c.y < 0 or c.x >= cells.x or c.y >= cells.y or not seen(c.x, c.y):
		return Color(0, 0, 0, 0)
	return _paint[c.y * cells.x + c.x]


## The nearest the viewer that anything comes (the largest z).
func front() -> float:
	var out := -INF
	for depth in _depth:
		out = maxf(out, depth)
	return out


## The silhouette's width over its height.
func width_to_height() -> float:
	return float(cells.x) / float(cells.y)


## The widest row, in model units, between two shares of the height (0 the foot, 1 the top).
func widest(from: float, to: float) -> float:
	var out := 0
	for y in range(int(from * cells.y), int(to * cells.y)):
		var first := -1
		var last := -1
		for x in cells.x:
			if seen(x, y):
				first = x if first < 0 else first
				last = x
		out = maxi(out, last - first + 1 if first >= 0 else 0)
	return out / fine
