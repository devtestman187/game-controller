## One car's items with a clock around update().
extends "res://scripts/rally/rally_car_items.gd"

const TimedTrack := preload("res://tests/rally/timed_track.gd")

var usec := 0
## The part of usec spent in the nearest-point search.
var search_usec := 0


func update(dt: float, time: float, back_half: bool) -> Array[RallyCar.Event]:
	var track := _world.track as TimedTrack
	var searched := track.nearest_usec
	var started := Time.get_ticks_usec()
	var out := super(dt, time, back_half)
	usec += Time.get_ticks_usec() - started
	search_usec += track.nearest_usec - searched
	return out
