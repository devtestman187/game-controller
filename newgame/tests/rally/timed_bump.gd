## The cars' contact with a clock around its step.
extends "res://scripts/rally/rally_bump.gd"

const TimedTrack := preload("res://tests/rally/timed_track.gd")

var usec := 0
## The part of usec spent in the nearest-point search.
var search_usec := 0


func step(dt: float, cars: Array[RallyCar]) -> Array[RallySimEvent]:
	var track := _track as TimedTrack
	var searched := track.nearest_usec
	var started := Time.get_ticks_usec()
	var out := super(dt, cars)
	usec += Time.get_ticks_usec() - started
	search_usec += track.nearest_usec - searched
	return out
