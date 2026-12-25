## Takes faces out of a model's mesh until it has few enough for a prize, judged by pictures from the front: a face that
## is never seen goes first, then the one whose loss changes the fewest pixels for its triangles. A face whose loss would
## leave a hole changes many, so it stays. Every part and every widely seen color keeps a face.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")

## The views: how far the statue may stand turned (degrees around Y) and how far one looks down on it.
const YAWS_DEG: Array[float] = [-24.0, -12.0, 0.0, 12.0]
const PITCHES_DEG: Array[float] = [3.0, 14.0]
## A picture's height in pixels.
const HIGH_PX := 110
## Faces within this angle of each other (cosine), sharing an edge and paint, are taken out together.
const SAME_WAY := 0.99
## What a pixel is worth that would show nothing at all without the face; else the colors' distance counts.
const HOLE_COST := 3.0
## A face this much further back (model units) is a step one sees even in the same color.
const DEEP_STEP := 5.0
const DEEP_COST := 0.25
## A color keeps a face when it fills this share of the pixels.
const COLOR_SHARE := 0.006
## Eyes and smiles are worth this many times more: a child looks there first.
const FACE_WORTH := 8.0
## The winner's color stands in with this one.
const STAND_IN := Color("#e84393")

var _arrays: Array
var _data: ModelData
## Each triangle's corners as the statue holds them.
var _posed := PackedVector3Array()
var _unit_of := PackedInt32Array()
var _members: Array[PackedInt32Array] = []
var _paint := PackedColorArray()
var _part := PackedInt32Array()
## Each pixel's faces, nearest first, and their depths.
var _stacks: Array[PackedInt32Array] = []
var _depths: Array[PackedFloat32Array] = []
var _pixels_of: Array[Dictionary] = []
var _alive: Array[bool] = []


func _init(data: ModelData) -> void:
	_data = data
	_arrays = data.arrays
	_pose()
	_group()
	for yaw in YAWS_DEG:
		for pitch in PITCHES_DEG:
			_look(Basis(Vector3.RIGHT, deg_to_rad(pitch)) * Basis(Vector3.UP, deg_to_rad(yaw)))


## The arrays in the same layout with at most `most` triangles.
func cut(most: int) -> Array:
	var count := 0
	var cost := PackedFloat64Array()
	cost.resize(_members.size())
	for u in _members.size():
		cost[u] = _cost(u)
		# Never in front in any view: it is not missed.
		if cost[u] == 0.0:
			_alive[u] = false
		else:
			count += _members[u].size()
	while count > most:
		var best := _cheapest(cost)
		if best < 0:
			push_error("prize: %d triangles left and none can go" % count)
			break
		_alive[best] = false
		count -= _members[best].size()
		var touched: Dictionary[int, bool] = {}
		for slot: int in _pixels_of[best]:
			for u in _stacks[slot]:
				touched[u] = true
		for u in touched:
			if _alive[u]:
				cost[u] = _cost(u)
	return _kept()


func _pose() -> void:
	var points: PackedVector3Array = _arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = _arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = _arrays[Mesh.ARRAY_INDEX]
	var axle := _data.axle.normalized()
	for i in index:
		var p := points[i]
		if (_data.spin_parts >> int(marks[i].x + 0.5)) & 1 == 1:
			p = _data.hub + (p - _data.hub).rotated(axle, -PI / 4.0)
		_posed.append(p)


## Units: faces that share an edge, a part and a paint and look about one way.
func _group() -> void:
	var marks: PackedVector2Array = _arrays[Mesh.ARRAY_TEX_UV]
	var colors: PackedColorArray = _arrays[Mesh.ARRAY_COLOR]
	var index: PackedInt32Array = _arrays[Mesh.ARRAY_INDEX]
	var faces := int(index.size() / 3.0)
	var root := PackedInt32Array()
	var out := PackedVector3Array()
	var edges: Dictionary[Array, int] = {}
	for f in faces:
		var c := colors[index[f * 3]]
		var mark := marks[index[f * 3]]
		var paint := Color(c.r, c.g, c.b)
		if mark.y > 1.0:
			paint = STAND_IN.lerp(Color.WHITE, mark.y - 1.0)
		elif mark.y > 0.0:
			paint = Color(STAND_IN.r * mark.y, STAND_IN.g * mark.y, STAND_IN.b * mark.y)
		_paint.append(paint)
		_part.append(int(mark.x + 0.5))
		root.append(f)
		var a := _posed[f * 3]
		out.append((_posed[f * 3 + 1] - a).cross(_posed[f * 3 + 2] - a).normalized())
		for k in 3:
			var ends: Array = [_posed[f * 3 + k].snappedf(0.01), _posed[f * 3 + (k + 1) % 3].snappedf(0.01)]
			ends.sort()
			if edges.has(ends):
				var other: int = edges[ends]
				if _part[other] == _part[f] and _paint[other].is_equal_approx(paint) and out[other].dot(out[f]) > SAME_WAY:
					root[_find(root, f)] = _find(root, other)
			else:
				edges[ends] = f
	var numbers: Dictionary[int, int] = {}
	for f in faces:
		var top := _find(root, f)
		if not numbers.has(top):
			numbers[top] = _members.size()
			_members.append(PackedInt32Array())
			_alive.append(true)
			_pixels_of.append({})
		_unit_of.append(numbers[top])
		_members[numbers[top]].append(f)


static func _find(root: PackedInt32Array, f: int) -> int:
	while root[f] != f:
		f = root[f]
	return f


## Adds one view's pixels to the stacks.
func _look(view: Basis) -> void:
	var at := PackedVector3Array()
	for p in _posed:
		at.append(view * p)
	var box := Rect2(Vector2(at[0].x, at[0].y), Vector2.ZERO)
	for p in at:
		box = box.expand(Vector2(p.x, p.y))
	var scale := HIGH_PX / box.size.y
	var wide := ceili(box.size.x * scale) + 1
	var base := _stacks.size()
	for i in wide * (HIGH_PX + 1):
		_stacks.append(PackedInt32Array())
		_depths.append(PackedFloat32Array())
	for f in _unit_of.size():
		var s: Array[Vector2] = []
		for k in 3:
			s.append(Vector2((at[f * 3 + k].x - box.position.x) * scale, (box.end.y - at[f * 3 + k].y) * scale))
		var area := (s[1] - s[0]).cross(s[2] - s[0])
		# Godot's front faces are clockwise, a positive cross on a screen whose y grows downward.
		if area <= 0.0001:
			continue
		var low := s[0].min(s[1]).min(s[2]).floor()
		var high := s[0].max(s[1]).max(s[2]).ceil()
		for y in range(int(low.y), int(high.y)):
			for x in range(int(low.x), int(high.x)):
				var m := Vector2(x + 0.5, y + 0.5)
				var a := (s[2] - s[1]).cross(m - s[1]) / area
				var b := (s[0] - s[2]).cross(m - s[2]) / area
				if a < 0.0 or b < 0.0 or a + b > 1.0:
					continue
				var depth := a * at[f * 3].z + b * at[f * 3 + 1].z + (1.0 - a - b) * at[f * 3 + 2].z
				_add(base + y * wide + x, _unit_of[f], depth)


func _add(slot: int, unit: int, depth: float) -> void:
	var depths := _depths[slot]
	var place := 0
	while place < depths.size() and depths[place] >= depth:
		place += 1
	_depths[slot].insert(place, depth)
	_stacks[slot].insert(place, unit)
	_pixels_of[unit][slot] = true


## What the pictures lose without this face, a triangle.
func _cost(unit: int) -> float:
	var out := 0.0
	var mine := _paint[_members[unit][0]]
	for slot: int in _pixels_of[unit]:
		var stack := _stacks[slot]
		var front := -1
		var behind := -1
		for i in stack.size():
			if not _alive[stack[i]]:
				continue
			if front < 0:
				if stack[i] != unit:
					break
				front = i
			elif stack[i] != unit:
				behind = i
				break
		if front < 0:
			continue
		if behind < 0:
			out += HOLE_COST
			continue
		var other := _paint[_members[stack[behind]][0]]
		out += absf(mine.r - other.r) + absf(mine.g - other.g) + absf(mine.b - other.b) + 0.01
		if _depths[slot][front] - _depths[slot][behind] > DEEP_STEP:
			out += DEEP_COST
	var more: PackedVector2Array = _arrays[Mesh.ARRAY_TEX_UV2]
	var index: PackedInt32Array = _arrays[Mesh.ARRAY_INDEX]
	var worth := FACE_WORTH if more[index[_members[unit][0] * 3]].x < -0.5 else 1.0
	return out * worth / _members[unit].size()


## The live unit that costs least and may go, or -1.
func _cheapest(cost: PackedFloat64Array) -> int:
	var order: Array[int] = []
	for u in cost.size():
		if _alive[u]:
			order.append(u)
	order.sort_custom(func(a: int, b: int) -> bool: return cost[a] < cost[b])
	for u in order:
		if not _is_needed(u):
			return u
	return -1


## Whether no other living face has this one's part, or its color when that is widely seen.
func _is_needed(unit: int) -> bool:
	var face := _members[unit][0]
	var part_alone := true
	var color_alone := _pixels_of[unit].size() >= COLOR_SHARE * _stacks.size() * 0.3
	for u in _members.size():
		if u == unit or not _alive[u]:
			continue
		var other := _members[u][0]
		part_alone = part_alone and _part[other] != _part[face]
		color_alone = color_alone and not _paint[other].is_equal_approx(_paint[face])
		if not part_alone and not color_alone:
			return false
	return true


## The arrays of the living faces alone, corners no longer used left out.
func _kept() -> Array:
	var index: PackedInt32Array = _arrays[Mesh.ARRAY_INDEX]
	var moved: Dictionary[int, int] = {}
	var used := PackedInt32Array()
	var order := PackedInt32Array()
	for f in _unit_of.size():
		if not _alive[_unit_of[f]]:
			continue
		for k in 3:
			var i := index[f * 3 + k]
			if not moved.has(i):
				moved[i] = used.size()
				used.append(i)
			order.append(moved[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var points: PackedVector3Array = _arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = _arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = _arrays[Mesh.ARRAY_COLOR]
	var marks: PackedVector2Array = _arrays[Mesh.ARRAY_TEX_UV]
	var more: PackedVector2Array = _arrays[Mesh.ARRAY_TEX_UV2]
	var new_points := PackedVector3Array()
	var new_normals := PackedVector3Array()
	var new_colors := PackedColorArray()
	var new_marks := PackedVector2Array()
	var new_more := PackedVector2Array()
	for i in used:
		new_points.append(points[i])
		new_normals.append(normals[i])
		new_colors.append(colors[i])
		new_marks.append(marks[i])
		new_more.append(more[i])
	out[Mesh.ARRAY_VERTEX] = new_points
	out[Mesh.ARRAY_NORMAL] = new_normals
	out[Mesh.ARRAY_COLOR] = new_colors
	out[Mesh.ARRAY_TEX_UV] = new_marks
	out[Mesh.ARRAY_TEX_UV2] = new_more
	out[Mesh.ARRAY_INDEX] = order
	return out
