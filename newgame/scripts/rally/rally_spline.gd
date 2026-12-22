## One point on a centripetal Catmull-Rom segment (Barry-Goldman form, knots by the square root of the chord length).
extends RefCounted

const RallyVec := preload("res://scripts/rally/rally_vec.gd")


## The point at u in 0..1 between the second and third of the four control points.
static func point(around: Array[RallyVec], u: float) -> RallyVec:
	var t1 := _knot(around[0], around[1])
	var t2 := t1 + _knot(around[1], around[2])
	var t3 := t2 + _knot(around[2], around[3])
	var t := t1 + (t2 - t1) * u
	var a1 := _mix(around[0], around[1], (t - 0.0) / (t1 - 0.0))
	var a2 := _mix(around[1], around[2], (t - t1) / (t2 - t1))
	var a3 := _mix(around[2], around[3], (t - t2) / (t3 - t2))
	var b1 := _mix(a1, a2, (t - 0.0) / (t2 - 0.0))
	var b2 := _mix(a2, a3, (t - t1) / (t3 - t1))
	return _mix(b1, b2, (t - t1) / (t2 - t1))


static func _knot(a: RallyVec, b: RallyVec) -> float:
	var dx := b.x - a.x
	var dy := b.y - a.y
	return pow(dx * dx + dy * dy, 0.25)


static func _mix(a: RallyVec, b: RallyVec, w: float) -> RallyVec:
	return RallyVec.new(a.x * (1.0 - w) + b.x * w, a.y * (1.0 - w) + b.y * w)
