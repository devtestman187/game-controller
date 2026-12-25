## A track with a clock around its nearest-point search. The rules are the track's own.
extends "res://scripts/rally/rally_track.gd"

const TrackData := preload("res://scripts/rally/rally_track_data.gd")

## Microseconds spent in the search since this track was made.
var nearest_usec := 0


# The game's own track of this id supplies the shape; this one is built anew from it, with its own search and clock.
func _init(track_id := "loop_a") -> void:
	var real := by_id(track_id)
	super(track_id, real.get(&"waypoints"), real.get(&"items"), real.get(&"corners"), real.get(&"rabbit_progress"))
	ramps = real.get(&"ramps")
	board_tiles = real.get(&"board_tiles")


func _nearest(x: float, y: float) -> PackedFloat64Array:
	var started := Time.get_ticks_usec()
	var found := super(x, y)
	nearest_usec += Time.get_ticks_usec() - started
	return found


# The two calls a stopped push makes of the search besides finding the nearest point.
func narrow(x0: float, y0: float, x1: float, y1: float) -> void:
	var started := Time.get_ticks_usec()
	super(x0, y0, x1, y1)
	nearest_usec += Time.get_ticks_usec() - started


func leaves(x: float, y: float, dx: float, dy: float, than: float) -> bool:
	var started := Time.get_ticks_usec()
	var out := super(x, y, dx, dy, than)
	nearest_usec += Time.get_ticks_usec() - started
	return out
