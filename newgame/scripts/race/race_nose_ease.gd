## How far one car's drawn nose points into a corner. The rules turn it the whole way at once; drawn, it turns there and
## back over a moment of race time.
extends RefCounted

const Rules := preload("res://scripts/rally/rally_rules.gd")

## Short enough that the drift still shows at once, long enough that the car is seen to turn.
const FULL_TURN_S := 0.2

var _offset_rad := 0.0
var _time_s := INF


## The offset to draw at `time_s` for a car whose rules say `target_rad`. The first call, and an earlier time (a new
## race), take it as it is.
func offset(target_rad: float, time_s: float) -> float:
	var passed := time_s - _time_s
	_time_s = time_s
	var rate := deg_to_rad(Rules.DRIFT_NOSE_DEG) / FULL_TURN_S
	_offset_rad = target_rad if passed < 0.0 else move_toward(_offset_rad, target_rad, rate * passed)
	return _offset_rad
