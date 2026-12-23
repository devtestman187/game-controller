## How high one car is drawn on a ramp. Driven up from the foot it stands on the slope. Come onto it any other way,
## from the side, the slope under it is suddenly there: then it rises onto it over a short moment instead of popping.
extends RefCounted

const Ramps := preload("res://scripts/race/race_ramps.gd")
const Map := preload("res://scripts/race/race_map.gd")

## Long enough to see the car climb, short enough to be up before it is at the lip.
const EASE_S := 0.15
## A rise this far past what driving up the slope explains still counts as driving: less than this is no visible pop.
const POP_UNITS := 0.1

var _known := false
var _at := Vector2.ZERO
var _time_s := 0.0
# The slope's height under the car last time, how far below it the car is still drawn, and how fast that closes.
var _slope := 0.0
var _behind := 0.0
var _closing_per_s := 0.0


## The height to draw, in units, for a car at `at` (tiles) with the slope `slope` units high under it.
func height(slope: float, at: Vector2, time_s: float) -> float:
	# No slope, which is most pictures: nothing to climb and nothing left to close.
	if slope == 0.0:
		_behind = 0.0
	# An earlier time is a new race: nothing of the old one carries over.
	elif not _known or time_s < _time_s:
		_behind = 0.0
	else:
		_behind = maxf(0.0, _behind - _closing_per_s * (time_s - _time_s))
		var driven := at.distance_to(_at) * Map.UNITS_PER_TILE * Ramps.HEIGHT / Ramps.LONG_UNITS
		var rise := slope - _slope
		if rise > driven + POP_UNITS:
			_behind += rise
			_closing_per_s = _behind / EASE_S
	_known = true
	_at = at
	_time_s = time_s
	_slope = slope
	_behind = minf(_behind, slope)
	return slope - _behind


## A car in the air is on no slope: where it lands is not compared with where it took off.
func forget() -> void:
	_known = false
