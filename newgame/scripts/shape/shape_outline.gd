## A piece's outline around its center, in board units: y grows downwards. Rectangles and regular shapes are kept as
## their corners, so drawing and hit tests see one kind of thing; a circle has a radius and no corners.
extends RefCounted

const Constants := preload("res://scripts/shape/shape_constants.gd")
const Same := preload("res://scripts/shape/shape_outline.gd")

enum Kind { CIRCLE, RECT, REGULAR, POLYGON }

## authored() keeps 1 / AUTHORED_PARTS of a board unit: 4 decimals, more than a puzzle file uses.
const AUTHORED_PARTS := 10000.0

var kind: Kind
var points: PackedVector2Array
## The distance from the center to the farthest point.
var radius: float
## The corner radius of a shape made by regular(), 0 for the others.
var _regular_radius := 0.0
## symmetry_deg(), once asked for; an outline never changes.
var _symmetry_deg := -1.0
## A circle's rim(), once asked for.
var _rim := PackedVector2Array()


## A regular shape that remembers its radius, so that height_of() can work its corners out in 64-bit floats.
static func regular(sides: int, corner_radius: float) -> Same:
	var out := Same.new(Kind.REGULAR, regular_corners(sides, corner_radius))
	out._regular_radius = corner_radius
	return out


func _init(shape_kind: Kind, corners: PackedVector2Array, circle_radius: float = 0.0) -> void:
	kind = shape_kind
	points = corners
	radius = circle_radius
	for point in corners:
		radius = maxf(radius, point.length())


static func rect_corners(width: float, height: float) -> PackedVector2Array:
	var half := Vector2(width, height) / 2
	return PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])


## The corners to draw it with, for reading only: its own, or this many for a circle.
func rim(circle_corners: int) -> PackedVector2Array:
	if kind != Kind.CIRCLE:
		return points
	if _rim.size() != circle_corners:
		_rim = regular_corners(circle_corners, radius)
	return _rim


## The corners turned clockwise and moved to "at".
func placed(at: Vector2, angle_deg: float) -> PackedVector2Array:
	return Transform2D(deg_to_rad(angle_deg), at) * points


## The box around the turned shape, its center at the origin.
func bounds(angle_deg: float) -> Rect2:
	if kind == Kind.CIRCLE:
		return Rect2(-radius, -radius, 2 * radius, 2 * radius)
	var corners := placed(Vector2.ZERO, angle_deg)
	var box := Rect2(corners[0], Vector2.ZERO)
	for corner in corners:
		box = box.expand(corner)
	return box


## bounds() as [left, top, width, height] in 64-bit floats, for the tray. Today's checker sorts by height and wraps a
## row by width, and both can turn on the last bits of its 64-bit sines, which 32-bit vectors do not keep.
func exact_bounds(angle_deg: float) -> PackedFloat64Array:
	var edges := _edges(angle_deg, false)
	return PackedFloat64Array([edges[0], edges[1], edges[2] - edges[0], edges[3] - edges[1]])


## [left, top, right, bottom] around the turned shape, from the numbers as the puzzle file wrote them.
func authored_edges(angle_deg: float) -> PackedFloat64Array:
	return _edges(angle_deg, true)


## A file's number back from a 32-bit vector: exact up to 4 decimals at the board's size.
static func authored(value: float) -> float:
	return roundf(value * AUTHORED_PARTS) / AUTHORED_PARTS


func _edges(angle_deg: float, as_authored: bool) -> PackedFloat64Array:
	if kind == Kind.CIRCLE:
		return PackedFloat64Array([-radius, -radius, radius, radius])
	var turn := angle_deg * PI / 180
	var s := sin(turn)
	var c := cos(turn)
	var low := PackedFloat64Array([INF, INF])
	var high := PackedFloat64Array([-INF, -INF])
	for i in points.size():
		var x := float(points[i].x)
		var y := float(points[i].y)
		if as_authored:
			x = authored(x)
			y = authored(y)
		if _regular_radius > 0:
			var corner := TAU * i / points.size()
			x = sin(corner) * _regular_radius
			y = -cos(corner) * _regular_radius
		var across := x * c - y * s
		var down := x * s + y * c
		low[0] = minf(low[0], across)
		low[1] = minf(low[1], down)
		high[0] = maxf(high[0], across)
		high[1] = maxf(high[1], down)
	return PackedFloat64Array([low[0], low[1], high[0], high[1]])


func contains(point: Vector2, at: Vector2, angle_deg: float) -> bool:
	if kind == Kind.CIRCLE:
		return point.distance_to(at) <= radius
	return Geometry2D.is_point_in_polygon(point, placed(at, angle_deg))


## 0 inside the shape, else the distance to its outline.
func distance_to(point: Vector2, at: Vector2, angle_deg: float) -> float:
	if kind == Kind.CIRCLE:
		return maxf(0.0, point.distance_to(at) - radius)
	if contains(point, at, angle_deg):
		return 0.0
	var corners := placed(at, angle_deg)
	var nearest := INF
	for i in corners.size():
		var on_side := Geometry2D.get_closest_point_to_segment(point, corners[i], corners[(i + 1) % corners.size()])
		nearest = minf(nearest, point.distance_to(on_side))
	return nearest


## The smallest turn that maps the shape onto itself: 0 for a circle (any angle), 360 when only a full turn does.
func symmetry_deg() -> float:
	if _symmetry_deg < 0.0:
		_symmetry_deg = _symmetry()
	return _symmetry_deg


func _symmetry() -> float:
	if kind == Kind.CIRCLE:
		return 0.0
	var tolerance := Constants.SYMMETRY_TOLERANCE * maxf(1.0, radius)
	for turns in range(Constants.SYMMETRY_MAX_TURNS, 1, -1):
		# One way only, as today: turned corners must land on corners. It matters for corners closer than the tolerance.
		if _all_near(placed(Vector2.ZERO, 360.0 / turns), points, tolerance):
			return 360.0 / turns
	return 360.0


## The smallest turn (0 up to 360) that lays this outline on the other one, or -1 when no turn does.
func turn_onto(other: Same) -> float:
	var tolerance := Constants.TWIN_TOLERANCE * 2 * maxf(radius, other.radius)
	if kind == Kind.CIRCLE or other.kind == Kind.CIRCLE:
		var alike := kind == other.kind and absf(radius - other.radius) <= tolerance
		return 0.0 if alike else -1.0
	if points.size() != other.points.size():
		return -1.0
	var best := -1.0
	for corner in other.points:
		if absf(corner.length() - points[0].length()) > tolerance:
			continue
		var turn := fposmod(rad_to_deg(corner.angle() - points[0].angle()), 360.0)
		if (best < 0 or turn < best) and _lays_on(other.points, turn, tolerance):
			best = turn
	return best


## Whether the turn puts every corner of this outline on one of "corners", and each of those under one of these.
func _lays_on(corners: PackedVector2Array, angle_deg: float, tolerance: float) -> bool:
	var turned := placed(Vector2.ZERO, angle_deg)
	return _all_near(turned, corners, tolerance) and _all_near(corners, turned, tolerance)


static func _all_near(from: PackedVector2Array, to: PackedVector2Array, tolerance: float) -> bool:
	for a in from:
		var found := false
		for b in to:
			found = found or a.distance_to(b) <= tolerance
		if not found:
			return false
	return true


## How far an angle is from the target, counting that the shape looks the same every "symmetry" degrees.
static func angle_error_deg(angle: float, target: float, symmetry: float) -> float:
	if symmetry == 0:
		return 0.0
	var past := fposmod(angle - target, symmetry)
	return minf(past, symmetry - past)


## The angle nearest "angle" that looks exactly like the target, so a snap does not jump.
static func snap_angle_deg(angle: float, target: float, symmetry: float) -> float:
	if symmetry == 0:
		return angle
	return target + roundf((angle - target) / symmetry) * symmetry


## The first corner straight up, the rest clockwise.
static func regular_corners(sides: int, corner_radius: float) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for i in sides:
		var turn := TAU * i / sides
		corners.append(Vector2(sin(turn), -cos(turn)) * corner_radius)
	return corners


## A key for "the same shape": two outlines share one key when they are the same circle, or the same corners to two decimals.
func key() -> String:
	if kind == Kind.CIRCLE:
		return "circle:%.2f" % radius
	var parts := PackedStringArray()
	for point in points:
		parts.append("%.2f,%.2f" % [point.x, point.y])
	return "polygon:" + ";".join(parts)


## How far the origin (the point a piece is held and turned by) lies inside the outline, in board units: the distance to the
## nearest edge, or 0 when the origin is on the outline or outside it, so the worker never pushes from empty space.
func origin_margin() -> float:
	if kind == Kind.CIRCLE:
		return radius
	if not _inside(Vector2.ZERO, points):
		return 0.0
	var nearest := INF
	for i in points.size():
		var on_side := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, points[i], points[(i + 1) % points.size()])
		nearest = minf(nearest, on_side.length())
	return nearest


## Ray casting, as the Dart checker does it, so a point on an edge counts the same way in both.
static func _inside(point: Vector2, ps: PackedVector2Array) -> bool:
	var inside := false
	for i in ps.size():
		var a := ps[i]
		var b := ps[(i + 1) % ps.size()]
		if (a.y > point.y) != (b.y > point.y) and point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x:
			inside = not inside
	return inside
