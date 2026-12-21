## A piece's outline around its center, in board units: y grows downwards. Rectangles and regular shapes are kept as
## their corners, so drawing and hit tests see one kind of thing; a circle has a radius and no corners.
extends RefCounted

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


## The first corner straight up, the rest clockwise.
static func regular_corners(sides: int, corner_radius: float) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for i in sides:
		var turn := TAU * i / sides
		corners.append(Vector2(sin(turn), -cos(turn)) * corner_radius)
	return corners
