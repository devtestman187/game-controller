## A race whose facts a test sets by hand: the order, the start count, where each car is. No step is run.
extends "res://scripts/race/race_session.gd"

## Car ids from first to last.
var order: Array[String] = []
var count_left_s := 0.0


func _init(laps: int, players_of: Array[RacePlayer]) -> void:
	var options := Options.new()
	options.laps = laps
	super(options, 5, players_of)
	order.assign(sim.cars.keys())


func step_place_of(id: String) -> int:
	return order.find(id) + 1


func countdown_left_s() -> float:
	return count_left_s


## Puts the car that many tiles from the start line, laps counted.
func place_at(id: String, tiles: float) -> void:
	var car: RallyCar = sim.cars[id]
	# Written here: the rules get a car this far only by thousands of steps.
	car.lap.is_tracked = true
	car.lap.tracked = tiles
	car.laps_completed = maxi(0, floori(tiles / sim.track.length()))


func gap(id: String, seconds: float) -> void:
	times_of(id).gap_s = seconds


func finish(id: String, at_s: float) -> void:
	sim.finish_ticks[id] = roundi(at_s * 60.0)
	sim.finish_times_s[id] = at_s
	(sim.cars[id] as RallyCar).finished = true
