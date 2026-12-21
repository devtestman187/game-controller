## A piece's outline around its center, in board units: y grows downwards. Rectangles and regular shapes are kept as
## their corners, so drawing and hit tests see one kind of thing; a circle has a radius and no corners.
extends RefCounted

const Constants := preload("res://scripts/shape/shape_constants.gd")
const Same := preload("res://scripts/shape/shape_outline.gd")

enum Kind { CIRCLE, RECT, REGULAR, POLYGON }

var kind: Kind
var points: PackedVector2Array
## The distance from the center to the farthest point.
var radius: float


func _init(shape_kind: Kind, corners: PackedVector2Array, circle_radius: float = 0.0) -> void:
	kind = shape_kind
	points = corners
	radius = circle_radius
	for point in corners:
		radius = maxf(radius, point.length())


static func rect_corners(width: float, height: float) -> PackedVector2Array:
	var half := Vector2(width, height) / 2
	return PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])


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
	if kind == Kind.CIRCLE:
		return 0.0
	var tolerance := Constants.SYMMETRY_TOLERANCE * maxf(1.0, radius)
	for turns in range(Constants.SYMMETRY_MAX_TURNS, 1, -1):
		if _lays_on(points, 360.0 / turns, tolerance):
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
