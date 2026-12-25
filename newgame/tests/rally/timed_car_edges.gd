## One car's edge, wall and grass rules with a clock around the two calls of each move.
extends "res://scripts/rally/rally_car_edges.gd"

const TimedTrack := preload("res://tests/rally/timed_track.gd")

var usec := 0
## The part of usec spent in the nearest-point search.
var search_usec := 0


func before_move(pose: Pose, dt: float, steer: Steer.Kind, track: RallyTrack) -> void:
	var timed := track as TimedTrack
	var searched := timed.nearest_usec
	var started := Time.get_ticks_usec()
	super(pose, dt, steer, track)
	usec += Time.get_ticks_usec() - started
	search_usec += timed.nearest_usec - searched


func after_move(pose: Pose, dt: float, steer: Steer.Kind, track: RallyTrack, airborne: bool) -> bool:
	var timed := track as TimedTrack
	var searched := timed.nearest_usec
	var started := Time.get_ticks_usec()
	var out := super(pose, dt, steer, track, airborne)
	usec += Time.get_ticks_usec() - started
	search_usec += timed.nearest_usec - searched
	return out
