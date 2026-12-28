## What a turning prize needs of its room. Each of its pieces (a cup, a car, or the whole statue) turns about an
## upright axis through its own middle. It is fitted by what it reaches within TURN_DEG to each side; once round in a
## hop it draws itself in (house_motion.gd). All sizes here are a raw prize's (house_prizes.gd): pressed, its foot at 0.
extends RefCounted

const Motion := preload("res://scripts/house/house_motion.gd")
const HouseTurn := preload("res://scripts/house/house_turn.gd")
const HouseSight := preload("res://scripts/house/house_sight.gd")

## What stays free over a prize's highest corner and beside its widest, as seen by the camera.
const CLEAR := 0.01
## What stays free beside a swaying corner: half of CLEAR, which is all a prize fitted to the width has to give.
const SIDE_CLEAR := 0.005

## Per piece: one past its last corner, its axis (x, z), and how far in front of the axis, and behind it, it comes at
## any turn.
var _ends := PackedInt32Array()
var _axes := PackedVector2Array()
var _deeps := PackedFloat32Array()
## Per corner, worked out from the stood corners by measure(): how far behind z = 0 it gets and how far from the
## middle, within TURN_DEG to each side. Neither depends on the room or the camera.
var _backs := PackedFloat64Array()
var _swings := PackedFloat64Array()
## The corners measured so far, and the piece the next one belongs to.
var _done := 0
var _piece := 0


## The pieces of these corners, the first `cup` of them one piece (0: all are one). Each axis is set back so far that
## its piece, turned any way, stays behind z = 0.
static func of(points: PackedVector3Array, cup: int) -> HouseTurn:
	var out := HouseTurn.new()
	var from := 0
	for end: int in ([cup, points.size()] if cup > 0 else [points.size()]):
		var box := AABB(points[from], Vector3.ZERO)
		for i in range(from, end):
			box = box.expand(points[i])
		var axis := Vector2(box.get_center().x, box.get_center().z)
		var deep := 0.0
		for i in range(from, end):
			deep = maxf(deep, _deep(points[i], axis))
		out._ends.append(end)
		out._axes.append(axis)
		out._deeps.append(deep)
		from = end
	return out


func is_measured() -> bool:
	return not _ends.is_empty() and _done >= _ends[-1]


## Measures up to `most` more of the stood corners, so that a large prize takes several pictures; reach() and left()
## measure what is still missing.
func measure(points: PackedVector3Array, most: int) -> void:
	if _backs.is_empty():
		_backs.resize(points.size())
		_swings.resize(points.size())
	var to := mini(points.size(), _done + most)
	for i in range(_done, to):
		while i >= _ends[_piece]:
			_piece += 1
		_backs[i] = _back(points[i], _piece)
		_swings[i] = _swing(points[i], _piece)
	_done = to


## The corners with each piece moved back to where its axis goes.
func stood(points: PackedVector3Array) -> PackedVector3Array:
	var out := points.duplicate()
	var from := 0
	for piece in _ends.size():
		var shift := -_deeps[piece] - _axes[piece].y
		for i in range(from, _ends[piece]):
			out[i].z += shift
		_axes[piece].y += shift
		from = _ends[piece]
	return out


## (up, aside, deep) that the prize reaches at any turn: its height plus what a line of sight going down hides of it,
## its distance from the middle plus the same from the side, and how far back from z = 0 it comes. `sight` is
## HouseSight's slopes.
func reach(points: PackedVector3Array, sight: Vector3) -> Vector3:
	measure(points, points.size())
	var out := Vector3.ZERO
	for i in points.size():
		var back := _backs[i]
		out.x = maxf(out.x, points[i].y + sight.x * back)
		out.y = maxf(out.y, _swings[i] + sight.z * back)
	for deep in _deeps:
		out.z = maxf(out.z, deep * 2.0)
	return out


## (the share of the sway that fits, 0 to 1; how far the foot may lift in a hop) for the prize placed by `place` in
## `room`. A hopping prize is drawn in by HOP_TUCK of its height, which its foot may rise on top of the room left.
func left(points: PackedVector3Array, place: Transform3D, room: AABB, sight: Vector3) -> Vector2:
	var size := place.basis.x.x
	var gap := HouseSight.EDGE_Z - place.origin.z
	var most := Motion.SWAY_SLOPE
	var lift := Motion.HOP_LIFT_MOST
	measure(points, points.size())
	for i in points.size():
		var high := points[i].y * size
		var back := gap + size * _backs[i]
		if high > 0.001:
			var side := size * _swings[i] + sight.z * back
			most = minf(most, (room.size.x * 0.5 - SIDE_CLEAR - side) / high)
		var seen := place.origin.y + high + sight.x * back
		lift = minf(lift, room.end.y - CLEAR - seen + Motion.HOP_TUCK * high)
	return Vector2(maxf(0.0, most) / Motion.SWAY_SLOPE, maxf(0.0, lift))


## Each corner's spin (Motion.packed) for the prize placed by `place`, its foot lifting `lift` in a hop.
func spins(place: Transform3D, lift: float) -> PackedByteArray:
	var out := PackedByteArray()
	var from := 0
	for piece in _ends.size():
		var axis := place * Vector3(_axes[piece].x, 0.0, _axes[piece].y)
		var one := Motion.packed(Vector3(axis.x, axis.z, lift))
		for i in range(from, _ends[piece]):
			out.append_array(one)
		from = _ends[piece]
	return out


# The farthest from the middle that a corner of this piece gets within TURN_DEG to each side.
func _swing(point: Vector3, piece: int) -> float:
	var across := absf(point.x - _axes[piece].x)
	var back := absf(point.z - _axes[piece].y) / Motion.DEPTH_KEPT
	var angle := minf(deg_to_rad(Motion.TURN_DEG), atan2(back, across))
	return absf(_axes[piece].x) + across * cos(angle) + back * sin(angle)


# The farthest behind z = 0 that a corner of this piece gets within TURN_DEG to each side.
func _back(point: Vector3, piece: int) -> float:
	var sideways := Motion.DEPTH_KEPT * Motion.TURN_FLAT * absf(point.x - _axes[piece].x)
	return _deeps[piece] + absf(point.z - _axes[piece].y) + sideways * sin(deg_to_rad(Motion.TURN_DEG))


# The farthest from its axis in z that a corner gets, turned any way.
static func _deep(point: Vector3, axis: Vector2) -> float:
	return Vector2(point.z - axis.y, Motion.DEPTH_KEPT * Motion.TURN_FLAT * (point.x - axis.x)).length()
