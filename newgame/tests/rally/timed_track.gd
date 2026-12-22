## The recorded track with a clock around its nearest-point search. The rules are the track's own.
extends "res://scripts/rally/rally_track.gd"

const TrackData := preload("res://scripts/rally/rally_track_data.gd")

## Microseconds spent in the search since this track was made.
var nearest_usec := 0


func _init() -> void:
	super("loop_a", TrackData.loop_a_waypoints(), TrackData.loop_a_items(), TrackData.loop_a_corners(),
			TrackData.LOOP_A_RABBIT_PROGRESS_TILES)


func _nearest(x: float, y: float) -> PackedFloat64Array:
	var started := Time.get_ticks_usec()
	var found := super(x, y)
	nearest_usec += Time.get_ticks_usec() - started
	return found
