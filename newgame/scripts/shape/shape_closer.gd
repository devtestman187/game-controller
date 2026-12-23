## How close the ending's camera is: 0 the layout's own view, 1 the board filling the screen. It glides in while the
## evening falls and home while the day comes back. Everything follows from the time the caller gives.
extends RefCounted

const Evening := preload("res://scripts/shape/shape_evening.gd")

## Long enough to read as a camera that moves, short enough to be there for the first burst (2.1 s).
const GLIDE_S := 1.3
## Home a little before the end card (6 s).
const HOME_BY_S := 5.8
## After a skip the card is up, so the view hurries, but still glides.
const SKIP_HOME_S := 0.35

var _skip_at_s := -1.0
var _skip_from := 0.0


static func weight_at(t_s: float) -> float:
	return _smooth((t_s - Evening.DUSK_AT_S) / GLIDE_S) - _smooth((t_s - HOME_BY_S + GLIDE_S) / GLIDE_S)


func weight(t_s: float) -> float:
	if _skip_at_s < 0.0:
		return weight_at(t_s)
	return _skip_from * (1.0 - _smooth((t_s - _skip_at_s) / SKIP_HOME_S))


## From t_s on, the way home from wherever the view is then.
func go_home(t_s: float) -> void:
	_skip_from = weight(t_s)
	_skip_at_s = t_s


static func _smooth(u: float) -> float:
	return smoothstep(0.0, 1.0, clampf(u, 0.0, 1.0))
