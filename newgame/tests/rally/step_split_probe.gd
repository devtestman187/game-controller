## A sim with clocks that split each step's time into nearest-point search, contacts, items and ranking. Every rule
## is the sim's own: each override only reads the clock around the call to it.
extends "res://scripts/rally/rally_sim.gd"

const TimedTrack := preload("res://tests/rally/timed_track.gd")
const TimedCarItems := preload("res://tests/rally/timed_car_items.gd")

## Microseconds since the sim was made; none of the parts holds another's time.
var contacts_usec := 0
var ranking_usec := 0

# When the cars had all moved; the contacts run from there to the first car's after-move.
var _driven_at := -1


func _init(on_track: RallyTrack, slots: Array[RallySlot], rules: RallySettings, draw: Callable) -> void:
	super(on_track, slots, rules, draw)
	for id: String in cars:
		car_items[id] = TimedCarItems.new(cars[id], world)


func nearest_usec() -> int:
	return (track as TimedTrack).nearest_usec


func items_usec() -> int:
	var total := 0
	for items: TimedCarItems in car_items.values():
		total += items.usec
	return total


func ranking() -> Array[RallyPlace]:
	var searched := nearest_usec()
	var started := Time.get_ticks_usec()
	var out := super()
	ranking_usec += Time.get_ticks_usec() - started - (nearest_usec() - searched)
	return out


func _drive(dt: float, inputs: Dictionary[String, Steer.Kind], running: Array[RallyCar],
		back: Array[String]) -> Dictionary[String, Array]:
	var out := super(dt, inputs, running, back)
	_driven_at = Time.get_ticks_usec()
	return out


func _after_move(dt: float, car: RallyCar, driven: Array, back_half: bool) -> Array[RallySimEvent]:
	if _driven_at >= 0:
		contacts_usec += Time.get_ticks_usec() - _driven_at
		_driven_at = -1
	return super(dt, car, driven, back_half)
