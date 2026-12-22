## Turns a loop's corners, each with its rounding, into the points of a centerline: arcs joined by straights, as the
## approved look sketch drew the wide loop.
extends RefCounted

const RallyVec := preload("res://scripts/rally/rally_vec.gd")

## Most distance between points, in tiles; the same on arcs and straights, so the spline bends evenly where they meet,
## and short, so that its overshoot where an arc meets a straight is too short to feel.
const STEP_TILES := 0.3
## Two points closer than this (where one arc runs straight into the next) become one.
const MERGE_TILES := 0.15


## `corners` are (x, y, radius) in tiles, in the direction of travel. The loop begins at the point nearest `start`, and
## every point is moved by `shift`.
static func loop(corners: Array[Vector3], start: Vector2, shift: Vector2) -> Array[RallyVec]:
	var points := _outline(corners)
	var first := 0
	for i in points.size():
		if points[i].distance_to(start) < points[first].distance_to(start):
			first = i
	var out: Array[RallyVec] = []
	var last := Vector2.INF
	for i in points.size():
		var p := points[(first + i) % points.size()]
		if last.distance_to(p) > MERGE_TILES:
			out.append(RallyVec.new(p.x + shift.x, p.y + shift.y))
			last = p
	return out


static func _outline(corners: Array[Vector3]) -> Array[Vector2]:
	var n := corners.size()
	var points: Array[Vector2] = []
	for i in n:
		var p := Vector2(corners[i].x, corners[i].y)
		var before := corners[(i - 1 + n) % n]
		var after := corners[(i + 1) % n]
		var into := (p - Vector2(before.x, before.y)).normalized()
		var turn := into.angle_to((Vector2(after.x, after.y) - p).normalized())
		var radius := corners[i].z
		var from := p - into * radius * tan(absf(turn) / 2.0)
		var middle := from + into.rotated(signf(turn) * PI / 2.0) * radius
		var steps := maxi(2, ceili(absf(turn) * radius / STEP_TILES))
		if not points.is_empty():
			_straight(points, from)
		for s in steps + 1:
			points.append(middle + (from - middle).rotated(turn * s / steps))
	_straight(points, points[0])
	return points


# The points between the last one and `to`, without either end.
static func _straight(points: Array[Vector2], to: Vector2) -> void:
	var from := points[points.size() - 1]
	var steps := ceili(from.distance_to(to) / STEP_TILES)
	for s in range(1, steps):
		points.append(from.lerp(to, float(s) / steps))
