## One corner and its racing line: where a CPU may drift it and for how long. `gentle` marks a wide corner that a long
## drift can take. `progress` is the arc length at the apex.
extends RefCounted

enum Turn { LEFT, RIGHT }

var progress: float
var turn: Turn
var drift_allowed: bool
## How long the racing line holds the drift, in seconds (0 when not allowed).
var hold_seconds: float
var gentle: bool


func _init(at_progress: float, way: Turn, can_drift: bool, held_seconds: float, wide: bool = false) -> void:
	progress = at_progress
	turn = way
	drift_allowed = can_drift
	hold_seconds = held_seconds
	gentle = wide
