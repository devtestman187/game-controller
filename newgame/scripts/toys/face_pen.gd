## A Mesher that draws a face on a head of radius 1: flat ovals, round-ended lines and filled shapes. Shapes are
## given where today's plain head has them; on an animal's head eyes(), mouth() and cheek() move them to that head's
## own places. With no head it draws exactly on today's skull.
extends "res://scripts/models.gd".Mesher

const Head := preload("res://scripts/toys/head.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## The head is this much lower than wide, as speed_cars' skull.
const SKULL_HIGH := 0.95
## Segments of an oval, and of a small one such as a stroke's round end.
const OVAL_SEGMENTS := 14
const CAP_SEGMENTS := 6
const SMALL := 0.08
## Where today's faces have the eye of the right half, the mouth and the cheek of the right half.
const PLAIN_EYE := Vector2(0.34, 0.1)
const PLAIN_MOUTH := Vector2(0, -0.39)
const PLAIN_CHEEK := Vector2(0.6, -0.2)

## The animal's head, or null for today's.
var head: Head
## Eyebrows: none where the eyes sit up in bumps, there is nothing to hold them.
var brows: bool:
	get:
		return head == null or head.eye_front == 0.0

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _size := 1.0
## How far forward a flat group is drawn; 0 lies it on the skull.
var _front := 0.0
## Where the mouth's corners begin.
var _mouth_at := 0


func _init(on: Head = null) -> void:
	head = on


## From here on the eye of this side (-1 or 1) and what goes with it.
func eyes(side: float) -> void:
	if head != null:
		_group(Vector2(side * PLAIN_EYE.x, PLAIN_EYE.y), Vector2(side * head.eye.x, head.eye.y), 1.0, head.eye_front)


## From here to end_mouth() the mouth.
func mouth() -> void:
	_mouth_at = _points.size()
	if head != null:
		_group(PLAIN_MOUTH, Vector2(0, head.mouth_high), head.mouth_size, 0.0)


## On an animal's head the mouth ends up in the middle, whatever its shape.
func end_mouth() -> void:
	if head == null or _points.size() == _mouth_at:
		return
	var low := INF
	var high := -INF
	for i in range(_mouth_at, _points.size()):
		low = minf(low, _points[i].x)
		high = maxf(high, _points[i].x)
	for i in range(_mouth_at, _points.size()):
		_points[i].x -= (low + high) * 0.5


func cheek(side: float) -> void:
	if head != null:
		_group(Vector2(side * PLAIN_CHEEK.x, PLAIN_CHEEK.y), Vector2(side * head.cheek.x, head.cheek.y), 1.0, 0.0)


## From here on places are the head's own, `front` forward (0 on the skull).
func own_places(front := 0.0) -> void:
	_group(Vector2.ZERO, Vector2.ZERO, 1.0, front)


## A flat oval.
func oval(at: Vector2, size: Vector2, color: Color, out: float) -> void:
	var segments := CAP_SEGMENTS if maxf(size.x, size.y) < SMALL else OVAL_SEGMENTS
	var middle_at := _place(at)
	var middle := _on(middle_at.x, middle_at.y, 0.0)
	var normal := _normal(middle)
	var turn := Basis(Quaternion(Vector3.BACK, normal))
	var centre := middle + normal * out
	var wide := size * _size
	var last := centre + turn * Vector3(wide.x, 0, 0)
	for i in range(1, segments + 1):
		var a := TAU * i / segments
		var next := centre + turn * Vector3(cos(a) * wide.x, sin(a) * wide.y, 0)
		tri([centre, last, next], color, [normal, normal, normal])
		last = next


## A line with round ends through these points.
func stroke(points: PackedVector2Array, thick: float, color := Kit.INK, out := 0.07) -> void:
	for i in points.size():
		oval(points[i], Vector2.ONE * thick, color, out)
		if i == 0:
			continue
		var a := _place(points[i - 1])
		var b := _place(points[i])
		var side := (b - a).orthogonal().normalized() * thick * _size
		var n: PackedVector3Array = [_normal(_on(a.x, a.y, 0)), _normal(_on(b.x, b.y, 0))]
		tri([_on(a.x + side.x, a.y + side.y, out), _on(b.x + side.x, b.y + side.y, out),
			_on(b.x - side.x, b.y - side.y, out)], color, [n[0], n[1], n[1]])
		tri([_on(a.x + side.x, a.y + side.y, out), _on(b.x - side.x, b.y - side.y, out),
			_on(a.x - side.x, a.y - side.y, out)], color, [n[0], n[1], n[0]])


## A round white eye with an ink rim and its pupil at `look`.
func wide_eye(at: Vector2, size: Vector2, look: Vector2) -> void:
	oval(at, size + Vector2.ONE * 0.04, Kit.INK, 0.05)
	oval(at, size, Kit.WHITE, 0.07)
	oval(look, size * 0.48, Kit.INK, 0.09)


## A filled shape whose outline can all be seen from its middle.
func shape(outline: PackedVector2Array, color: Color, out: float) -> void:
	var middle := Vector2.ZERO
	for p in outline:
		middle += p / outline.size()
	var at := _place(middle)
	var centre := _on(at.x, at.y, out)
	for i in outline.size():
		var a := _place(outline[i])
		var b := _place(outline[(i + 1) % outline.size()])
		var pa := _on(a.x, a.y, out)
		var pb := _on(b.x, b.y, out)
		tri([centre, pa, pb], color, [_normal(_on(at.x, at.y, 0)), _normal(_on(a.x, a.y, 0)),
			_normal(_on(b.x, b.y, 0))])


## A filled strip between two lines of as many points, both from left to right, cut into `rows` from top to bottom so
## that it lies on the skull and the snout all over, however they curve.
func band(top: PackedVector2Array, low: PackedVector2Array, rows: int, color: Color, out: float) -> void:
	for i in top.size() - 1:
		for row in rows:
			var from := float(row) / rows
			var to := float(row + 1) / rows
			var corners: PackedVector2Array = [_place(top[i].lerp(low[i], from)), _place(top[i].lerp(low[i], to)),
				_place(top[i + 1].lerp(low[i + 1], to)), _place(top[i + 1].lerp(low[i + 1], from))]
			# At a mouth's corner two of the four are one point: that half is left out.
			for half: Vector3i in [Vector3i(0, 1, 2), Vector3i(0, 2, 3)]:
				var p: PackedVector2Array = [corners[half.x], corners[half.y], corners[half.z]]
				if absf((p[1] - p[0]).cross(p[2] - p[0])) > 1e-7:
					tri([_on(p[0].x, p[0].y, out), _on(p[1].x, p[1].y, out), _on(p[2].x, p[2].y, out)], color,
						[_normal(_on(p[0].x, p[0].y, 0)), _normal(_on(p[1].x, p[1].y, 0)),
						_normal(_on(p[2].x, p[2].y, 0))])


func _group(from: Vector2, to: Vector2, size: float, front: float) -> void:
	_from = from
	_to = to
	_size = size
	_front = front


func _place(at: Vector2) -> Vector2:
	return _to + (at - _from) * _size


## The point of the head seen at (x, y), `out` in front of it.
func _on(x: float, y: float, out: float) -> Vector3:
	if _front > 0.0:
		return Vector3(x, y, _front + out)
	var z := maxf(SKULL_HIGH * sqrt(maxf(0.0, 1.0 - x * x - pow(y / SKULL_HIGH, 2.0))), _snout(x, y))
	# An animal's face lifts lines off the skull as it lifts ovals, so that a line and its round ends stay together,
	# also high up where the skull turns away. Today's face keeps lifting lines straight forward, as it always has.
	if head != null:
		var point := Vector3(x, y, z)
		return point + point.normalized() * out
	return Vector3(x, y, z + out)


## How far forward the snout reaches at (x, y); 0 beside it or without one.
func _snout(x: float, y: float) -> float:
	if head == null or head.muzzle == null:
		return 0.0
	var at := head.muzzle.center
	var size := head.muzzle.radii
	var left := 1.0 - pow((x - at.x) / size.x, 2.0) - pow((y - at.y) / size.y, 2.0)
	return at.z + size.z * sqrt(left) if left > 0.0 else 0.0


func _normal(point: Vector3) -> Vector3:
	return Vector3.BACK if _front > 0.0 else point.normalized()
