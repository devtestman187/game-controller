## A Mesher that can move what it last got, turn it gray and give it an ink outline, all before the mesh is made, so
## that nothing is ever read back from the graphics card.
extends "res://scripts/models.gd".Mesher

const TownMesh := preload("res://scripts/town/town_mesh.gd")

## The outline's color.
const EDGE_INK := Color("#3a2c33")


## How many corners there are: what move() takes as the start of what follows.
func corners() -> int:
	return _points.size()


## The highest corner over the origin, or 0 with nothing there.
func top() -> float:
	var out := 0.0
	for p in _points:
		out = maxf(out, p.y)
	return out


## What it covers seen from straight above once turned by `turn`: x to the right, y along z.
func seen(turn: Basis) -> Rect2:
	var out := Rect2()
	for i in _points.size():
		var at := turn * _points[i]
		out = Rect2(at.x, at.z, 0, 0) if i == 0 else out.expand(Vector2(at.x, at.z))
	return out


## Moves everything added since `from` corners: a turn, a shift and one size for all three ways.
func move(from: int, at: Transform3D) -> void:
	var turn := at.basis.orthonormalized()
	for i in range(from, _points.size()):
		_points[i] = at * _points[i]
		_normals[i] = turn * _normals[i]


## Every color to its own shade of gray, lifted as the town's away toys are.
func gray() -> void:
	for i in _colors.size():
		var light := _colors[i].get_luminance()
		_colors[i] = Color(Color(light, light, light).lerp(Color.WHITE, TownMesh.GRAY_LIFT), _colors[i].a)


## Adds everything another has, as it is: a piece built in a step of its own.
func take(other: RefCounted) -> void:
	var piece := other as Mesher
	_points.append_array(piece._points)
	_normals.append_array(piece._normals)
	_colors.append_array(piece._colors)


## Everything added since `from` corners faces the other way, so that only its far side is seen.
func turn_inward(from: int) -> void:
	for first in range(from, _points.size(), 3):
		var second := _points[first + 1]
		_points[first + 1] = _points[first + 2]
		_points[first + 2] = second
		var normal := _normals[first + 1]
		_normals[first + 1] = _normals[first + 2]
		_normals[first + 2] = normal
		for i in 3:
			_normals[first + i] = -_normals[first + i]


## A second skin, `width` out from what is here and facing inward, so that only its rim shows.
func outline(width: float) -> void:
	for first in range(0, _points.size(), 3):
		# A triangle's corners in the other order face the other way.
		for offset: int in [0, 2, 1]:
			var i := first + offset
			_points.append(_points[i] + _normals[i] * width)
			_normals.append(-_normals[i])
			_colors.append(EDGE_INK)
