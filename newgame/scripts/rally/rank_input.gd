## The plain facts the ranking needs about one car.
extends RefCounted

## finished_tick of a car still running.
const NOT_FINISHED := -1

var id: String
## Seat on the grid, from 0.
var slot: int
## Race distance in tiles.
var distance: float
var bolts: int
## The sim tick the car finished on, or NOT_FINISHED.
var finished_tick := NOT_FINISHED
## This car takes a finish that is level on the tick and the bolts, whatever its seat.
var wins_ties := false


func _init(car_id: String, car_slot: int, race_distance: float, bolt_count: int, tick := NOT_FINISHED) -> void:
	id = car_id
	slot = car_slot
	distance = race_distance
	bolts = bolt_count
	finished_tick = tick
