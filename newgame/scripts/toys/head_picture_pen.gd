## Collects a head's parts from back to front, in points of 128, and makes the curves they are built from.
extends RefCounted

const Shape := preload("res://scripts/toys/head_picture_shape.gd")

const INK := Color("#231b3a")
const WHITE := Color("#ffffff")
## The ink line round the parts: thick enough to stay a line on a head shown 32 px large.
const LINE := 3.5
## Corners of a whole round curve: enough that a head 640 px large shows no straight pieces.
const ROUND_STEPS := 32

var parts: Array[Shape] = []
## The tag the next parts get.
var tag: StringName = &""
## The player's color, and the three shades of it a head is built from.
var color: Color
var deep: Color
var skin: Color
var pale: Color


func _init(player_color: Color) -> void:
	color = player_color
	deep = color.lerp(Color.BLACK, 0.2)
	skin = color.lerp(WHITE, 0.45)
	pale = color.lerp(WHITE, 0.72)


func oval(at: Vector2, radius: Vector2, fill: Color) -> void:
	_add(PackedVector2Array([at]), radius, fill)


## An oval with the ink line round it.
func ringed(at: Vector2, radius: Vector2, fill: Color) -> void:
	oval(at, radius + Vector2.ONE * LINE, INK)
	oval(at, radius, fill)


func polygon(points: PackedVector2Array, fill: Color) -> void:
	_add(points, Vector2.ZERO, fill)


## A polygon with the ink line round it, its corners rounded.
func outlined(points: PackedVector2Array, fill: Color, edge := LINE) -> void:
	for grown: PackedVector2Array in Geometry2D.offset_polygon(points, edge, Geometry2D.JOIN_ROUND):
		polygon(grown, INK)
	polygon(points, fill)


## A round-ended line, as the polygon round it. The points must not close into a ring: that would leave a hole.
func line(points: PackedVector2Array, fill: Color, width: float) -> void:
	for around: PackedVector2Array in Geometry2D.offset_polyline(points, width / 2.0, Geometry2D.JOIN_ROUND,
			Geometry2D.END_ROUND):
		polygon(around, fill)


func _add(points: PackedVector2Array, radius: Vector2, fill: Color) -> void:
	var shape := Shape.new()
	shape.points = points
	shape.radius = radius
	shape.color = fill
	shape.tag = tag
	parts.append(shape)


## Points along an oval from one angle to another, in degrees, 0 to the right and 90 down.
static func arc(at: Vector2, radius: Vector2, from_deg: float, to_deg: float) -> PackedVector2Array:
	var steps := maxi(4, ceili(absf(to_deg - from_deg) / 360.0 * ROUND_STEPS))
	var out := PackedVector2Array()
	for i in steps + 1:
		var angle := deg_to_rad(lerpf(from_deg, to_deg, float(i) / steps))
		out.append(at + Vector2(cos(angle), sin(angle)) * radius)
	return out


## A whole oval turned by `turn_rad`, as a polygon.
static func tilted(at: Vector2, radius: Vector2, turn_rad: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in ROUND_STEPS:
		var angle := TAU * i / ROUND_STEPS
		out.append(at + (Vector2(cos(angle), sin(angle)) * radius).rotated(turn_rad))
	return out


## The same points mirrored at the head's middle line.
static func mirrored(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(Vector2(128.0 - p.x, p.y))
	return out
