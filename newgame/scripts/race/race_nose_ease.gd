## How far one car's drawn nose points into a corner. The rules turn it the whole way at once; drawn, it turns there and
## back over a moment of race time, more slowly while the car itself is turning fast the same way.
extends RefCounted

const Rules := preload("res://scripts/rally/rally_rules.gd")

## Short enough that the drift still shows at once, long enough that the car is seen to turn.
const FULL_TURN_S := 0.2
## The car and its nose together turn the drawn car no faster than this: 5.75 degrees a picture at 60, past which it is
## seen to snap round.
const DRAWN_MOST_DEG_PER_S := 345.0
## The nose keeps this share of its rate however fast the car turns, so that it still gets where it is going.
const LEAST_RATE_SHARE := 0.5

var _offset_rad := 0.0
var _time_s := INF
var _heading_rad := 0.0


## The offset to draw at `time_s` for a car whose rules say `target_rad` and which is drawn heading `heading_rad`. The
## first call, and an earlier time (a new race), take the target as it is.
func offset(target_rad: float, time_s: float, heading_rad := 0.0) -> float:
	var passed := time_s - _time_s
	var turned := angle_difference(_heading_rad, heading_rad)
	_time_s = time_s
	_heading_rad = heading_rad
	if passed < 0.0:
		_offset_rad = target_rad
	# Most pictures have the nose where it is wanted, and then there is no rate to work out.
	elif _offset_rad != target_rad:
		_offset_rad = move_toward(_offset_rad, target_rad, _most_rad(target_rad - _offset_rad, turned, passed))
	return _offset_rad


# How far the nose may go in `passed` seconds toward `wanted`, beside a car that has just turned `turned`.
func _most_rad(wanted: float, turned: float, passed: float) -> float:
	var full := deg_to_rad(Rules.DRIFT_NOSE_DEG) / FULL_TURN_S * passed
	if wanted * turned <= 0.0:
		return full
	var left := deg_to_rad(DRAWN_MOST_DEG_PER_S) * passed - absf(turned)
	return clampf(left, full * LEAST_RATE_SHARE, full)
