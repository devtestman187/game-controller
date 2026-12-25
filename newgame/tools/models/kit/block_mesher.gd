## Crisp toy shapes built in code: flat faces with a small lit chamfer, all collected into one set of corner arrays.
## Every shape is placed by "place" and belongs to "part", which the shader moves as one piece. It makes no node and no
## mesh, so it may run on a worker thread.
extends RefCounted

const TinyLines := preload("res://tools/models/kit/tiny_lines.gd")

## How much lighter a chamfer is than its face: the light edge of a carved toy.
const EDGE_LIFT := 0.13
## In the light size: what turns or rounds keeps this share of its sides, and at least this many (or all it has).
const LIGHT_SIDES := 0.66
const FEWEST_SIDES := 5
## A rod in the light size.
const LIGHT_ROD_SIDES := 4
## In the light size relief up to this thick is its face alone, without walls.
const LIGHT_THIN := 2.0

## In the tiny size, beyond the light one: a lathe has these sides plus this share of its radius (model units), a rod
## this many, a line or profile drops what lies this near a straight way, and relief this thick has no walls.
const TINY_SIDES := 5
const TINY_SIDES_PER_UNIT := 0.3
const MOST_TINY_SIDES := 10
const TINY_ROD_SIDES := 3
const TINY_NEAR := 0.8
const TINY_THIN := 4.0

## True while the light size of a model is built (model_sizes.gd): the same shapes with fewer triangles. Every builder
## gets it without a line of its own.
static var small := false
## True, along with small, while the tiny size is built.
static var tiny := false

var place := Transform3D.IDENTITY
var part := 0
## Above 0 the shape takes the winner's color, this much of it (over 1: lighter). 0: always its own color.
var accent := 0.0
## 1 for shapes that only a trophy has.
var trophy_only := 0.0
## How much a shape shines by itself, as a lit window does.
var glow := 0.0
## True for a one-color animal's eyes and smile: they are painted after everything else.
var face := false
## For block(): false leaves the upper face open; top_light darkens its upper edge.
var closed_top := true
var top_light := 1.0
## For bar(): true gives a beam a face at the back too.
var back_face := false
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _marks := PackedVector2Array()
var _marks_2 := PackedVector2Array()


## The indexed arrays of all shapes. shade gets a point, its normal and its part and returns how much light reaches it
## (0 to 1).
func arrays(shade: Callable) -> Array:
	for i in _points.size():
		var light: float = shade.call(_points[i], _normals[i], int(_marks[i].x))
		_colors[i].a *= light
	var soup := []
	soup.resize(Mesh.ARRAY_MAX)
	soup[Mesh.ARRAY_VERTEX] = _points
	soup[Mesh.ARRAY_NORMAL] = _normals
	soup[Mesh.ARRAY_COLOR] = _colors
	soup[Mesh.ARRAY_TEX_UV] = _marks
	soup[Mesh.ARRAY_TEX_UV2] = _marks_2
	var tool := SurfaceTool.new()
	tool.create_from_arrays(soup)
	tool.index()
	return tool.commit_to_arrays()


## How many corners the shapes have so far.
func corner_count() -> int:
	return _points.size()


## Sets the part of every face from corner "from" on to what part_of says for the face's middle. All three corners get
## the same, and arrays() then keeps corners of two parts apart.
func part_by_face(from: int, part_of: Callable) -> void:
	for i in range(from, _points.size(), 3):
		var of: int = part_of.call((_points[i] + _points[i + 1] + _points[i + 2]) / 3.0)
		for k in 3:
			_marks[i + k].x = of


## A block on a many-sided wall or roof. skin(u, y, lift) gives the point of the wall at u (whole numbers are its
## corners), at height y, lift outside it, so a block that crosses a whole number bends around that corner.
## "at" is (u from, u to, y from, y to); lift is (at the lower edge, at the upper edge).
func block(skin: Callable, at: Vector4, lift: Vector2, edge: float, color: Color) -> void:
	var cuts := PackedFloat32Array([at.x])
	for whole in range(floori(at.x) + 1, ceili(at.y)):
		cuts.append(whole)
	cuts.append(at.y)
	var from: Vector3 = skin.call(floorf(at.x), at.z, 0.0)
	var to: Vector3 = skin.call(floorf(at.x) + 1.0, at.z, 0.0)
	var in_u := edge / from.distance_to(to)
	var last := cuts.size() - 1
	var low: Array[Vector3] = []
	var low_out: Array[Vector3] = []
	var high_out: Array[Vector3] = []
	var high: Array[Vector3] = []
	for k in cuts.size():
		var inner := cuts[k] + (in_u if k == 0 else (-in_u if k == last else 0.0))
		low.append(skin.call(cuts[k], at.z, 0.0))
		low_out.append(skin.call(inner, at.z + edge, lift.x))
		high_out.append(skin.call(inner, at.w - (edge if closed_top else 0.0), lift.y))
		high.append(skin.call(cuts[k], at.w, 0.0))
	var rim := color.lightened(EDGE_LIFT)
	var heart := (low[0] + high[last]) * 0.5
	heart = Vector3(heart.x * 0.5, heart.y, heart.z * 0.5)
	for k in last:
		quad([low_out[k], low_out[k + 1], high_out[k + 1], high_out[k]], heart, color, [1.0, 1.0, top_light, top_light])
		# Small, a block is its face and its light upper edge: what stands behind shows as the seam around it.
		if not small:
			quad([low[k], low[k + 1], low_out[k + 1], low_out[k]], heart, color, [0.7, 0.7, 1.0, 1.0])
		if closed_top and not tiny:
			quad([high_out[k], high_out[k + 1], high[k + 1], high[k]], heart, rim, [1.0, 1.0, 0.85, 0.85])
	for k: int in ([] if small else [0, last]):
		var sideways := (low[k] + low[1 if k == 0 else last - 1]) * 0.5
		quad([low[k], low_out[k], high_out[k], high[k]], sideways * 0.7, rim, [0.7, 1.0, top_light, 0.7 * top_light])


## An outline in X and Y made thick along Z, with a chamfer at the front, and at the back too when both is true.
## depth is (back z, front z, chamfer).
func prism(outline: PackedVector2Array, depth: Vector3, color: Color, both := false, closed_back := false) -> void:
	var line := outline.duplicate()
	if tiny:
		line = TinyLines.outline(line, TINY_NEAR / TinyLines.stretch_of(place.basis))
	if Geometry2D.is_polygon_clockwise(line):
		line.reverse()
	# Small, a chamfer is not seen: the face reaches the outline and the walls reach the face.
	if small:
		depth.z = 0.0
	var inner := _drawn_in(line, depth.z)
	_face(inner, depth.y, 1.0, color)
	if both:
		_face(inner, depth.x, -1.0, color)
	elif closed_back:
		_face(line, depth.x, -1.0, color)
	for i in line.size():
		_prism_side(line, inner, i, depth, Vector4(color.r, color.g, color.b, 1.0 if both else 0.0))


## The wall and chamfers along edge i of a prism. paint is the color and, as its fourth number, 1 for "both".
func _prism_side(line: PackedVector2Array, inner: PackedVector2Array, i: int, depth: Vector3, paint: Vector4) -> void:
	var color := Color(paint.x, paint.y, paint.z)
	var both := paint.w > 0.5
	var back := depth.x + (depth.z if both else 0.0)
	var front := depth.y - depth.z
	var rim := color.lightened(EDGE_LIFT)
	var j := (i + 1) % line.size()
	var out := (line[j] - line[i]).normalized()
	out = Vector2(out.y, -out.x)
	var mid := (line[i] + line[j]) * 0.5 - out
	if front - back > (TINY_THIN if tiny else (LIGHT_THIN if small else 0.001)):
		var heart := Vector3(mid.x, mid.y, (back + front) * 0.5)
		quad([_at(line[i], back), _at(line[j], back), _at(line[j], front), _at(line[i], front)], heart, color)
	if depth.z > 0.0:
		var heart := _at(mid, front - 1.0)
		quad([_at(line[i], front), _at(line[j], front), _at(inner[j], depth.y), _at(inner[i], depth.y)], heart, rim)
	if both and depth.z > 0.0:
		var heart := _at(mid, back + 1.0)
		quad([_at(line[i], back), _at(line[j], back), _at(inner[j], depth.x), _at(inner[i], depth.x)], heart, rim)


## A straight beam in X and Y from a to b.
func bar(a: Vector2, b: Vector2, width: float, depth: Vector3, color: Color) -> void:
	var across := (b - a).normalized().orthogonal() * width * 0.5
	prism([a + across, b + across, b - across, a - across], depth, color, false, back_face)


## A profile of (radius, height) turned around the Y axis; one color for each stretch, the last one goes on. Round
## around the axis unless faceted; always crisp along the profile.
func lathe(profile: PackedVector2Array, colors: Array[Color], segments: int, faceted := false, start := 0.0) -> void:
	if tiny:
		var widest := 0.0
		for p in profile:
			widest = maxf(widest, absf(p.x))
		var stretch := TinyLines.stretch_of(place.basis)
		segments = mini(segments, mini(TINY_SIDES + roundi(widest * stretch * TINY_SIDES_PER_UNIT), MOST_TINY_SIDES))
		var each: Array[Color] = []
		profile = TinyLines.profile(profile, colors, each, TINY_NEAR / stretch)
		colors = each
	elif small:
		segments = maxi(roundi(segments * LIGHT_SIDES), mini(segments, FEWEST_SIDES))
	for i in profile.size() - 1:
		var along := (profile[i + 1] - profile[i]).normalized()
		var lean := Vector2(along.y, -along.x)
		var color := colors[mini(i, colors.size() - 1)]
		for s in segments:
			var a := start + TAU * s / segments
			var b := start + TAU * (s + 1) / segments
			var middle := (a + b) * 0.5
			var na := _spun(lean, middle if faceted else a)
			var nb := _spun(lean, middle if faceted else b)
			var p: Array[Vector3] = [_spun(profile[i], a), _spun(profile[i], b), _spun(profile[i + 1], b),
				_spun(profile[i + 1], a)]
			_tri([p[0], p[1], p[2]], [na, nb, nb], color, [1.0, 1.0, 1.0])
			_tri([p[0], p[2], p[3]], [na, nb, na], color, [1.0, 1.0, 1.0])


## A round rod through the points.
func rod(path: PackedVector3Array, radius: float, color: Color, segments: int) -> void:
	if small:
		segments = mini(segments, TINY_ROD_SIDES if tiny else LIGHT_ROD_SIDES)
	if tiny:
		path = TinyLines.path(path, TINY_NEAR * 2.0 / TinyLines.stretch_of(place.basis))
	for i in path.size() - 1:
		var a := _ring_basis(path, i)
		var b := _ring_basis(path, i + 1)
		for s in segments:
			var from := _spun(Vector2(1, 0), TAU * s / segments)
			var to := _spun(Vector2(1, 0), TAU * (s + 1) / segments)
			var n: Array[Vector3] = [a * from, a * to, b * to, b * from]
			var p: Array[Vector3] = [path[i] + n[0] * radius, path[i] + n[1] * radius, path[i + 1] + n[2] * radius,
				path[i + 1] + n[3] * radius]
			_tri([p[0], p[1], p[2]], [n[0], n[1], n[2]], color, [1.0, 1.0, 1.0])
			_tri([p[0], p[2], p[3]], [n[0], n[2], n[3]], color, [1.0, 1.0, 1.0])


## A flat face with four corners that looks away from "heart".
func quad(p: Array[Vector3], heart: Vector3, color: Color, light: Array[float] = [1.0, 1.0, 1.0, 1.0]) -> void:
	var out := (p[2] - p[0]).cross(p[3] - p[1]).normalized()
	if out.dot((p[0] + p[1] + p[2] + p[3]) * 0.25 - heart) < 0.0:
		out = -out
	_tri([p[0], p[1], p[2]], [out, out, out], color, [light[0], light[1], light[2]])
	_tri([p[0], p[2], p[3]], [out, out, out], color, [light[0], light[2], light[3]])


## A flat face with three corners that looks away from "heart".
func tri(p: Array[Vector3], heart: Vector3, color: Color) -> void:
	var out := (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if out.dot((p[0] + p[1] + p[2]) / 3.0 - heart) < 0.0:
		out = -out
	_tri(p, [out, out, out], color, [1.0, 1.0, 1.0])


## A face with three corners and a normal at each, for a surface that reads as round; its winding follows the normals.
func smooth(p: Array[Vector3], n: Array[Vector3], color: Color) -> void:
	_tri(p, n, color, [1.0, 1.0, 1.0])


static func ring_points(center: Vector2, radius: float, corners: int, start := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in corners:
		out.append(center + Vector2.from_angle(start + TAU * i / corners) * radius)
	return out


func _face(line: PackedVector2Array, z: float, facing: float, color: Color) -> void:
	var corners := Geometry2D.triangulate_polygon(line)
	var out := Vector3(0, 0, facing)
	for i in range(0, corners.size(), 3):
		_tri([_at(line[corners[i]], z), _at(line[corners[i + 1]], z), _at(line[corners[i + 2]], z)], [out, out, out],
			color, [1.0, 1.0, 1.0])


## Every edge of a counterclockwise outline moved inward by the same width.
static func _drawn_in(line: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var count := line.size()
	for i in count:
		var before := (line[i] - line[posmod(i - 1, count)]).normalized()
		var after := (line[(i + 1) % count] - line[i]).normalized()
		var in_a := Vector2(-before.y, before.x)
		var in_b := Vector2(-after.y, after.x)
		var way := (in_a + in_b).normalized()
		out.append(line[i] + way * by / maxf(way.dot(in_a), 0.35))
	return out


static func _at(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


static func _spun(p: Vector2, around: float) -> Vector3:
	return Vector3(p.x * sin(around), p.y, p.x * cos(around))


static func _ring_basis(path: PackedVector3Array, i: int) -> Basis:
	var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
	return Basis(Quaternion(Vector3.UP, along))


func _tri(p: Array[Vector3], n: Array[Vector3], color: Color, light: Array[float]) -> void:
	var across := (p[1] - p[0]).cross(p[2] - p[0])
	if across.length_squared() < 1e-9:
		return
	var turned := place.basis.inverse().transposed()
	# Godot's front faces are clockwise.
	var clockwise := across.dot(n[0] + n[1] + n[2]) <= 0.0
	for i: int in ([0, 1, 2] if clockwise else [0, 2, 1]):
		_points.append(place * p[i])
		_normals.append((turned * n[i]).normalized())
		_colors.append(Color(color, light[i]))
		_marks.append(Vector2(part, accent))
		_marks_2.append(Vector2(-1.0 if face else trophy_only, glow))
