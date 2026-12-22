## Lap times, splits and the time behind first of every car in one race. The loop is cut into marks of total distance
## (laps counted), and the first car at each mark leaves its time there: a later car's gap is its own time at that mark
## less the first one. Every lap line is a mark. A car passes each mark once, so a car that goes back times nothing
## twice and a finished car, which passes no more, keeps its times. No more is kept than one time per mark of the race.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const CarTimes := preload("res://scripts/rally/rally_car_times.gd")

## Most distance between two marks: a gap is renewed each time a car passes one, about 6 times a second at most.
const MARK_SPACING_TILES := 0.5

var _lap_tiles: float
var _marks_per_lap: int
# The mark at the last lap's line.
var _last_mark: int
# The first car's time at each mark passed so far, from the start line on.
var _first_s := PackedFloat64Array()
var _cars: Dictionary[String, CarTimes] = {}


func _init(lap_tiles: float, laps: int, ids: Array[String]) -> void:
	_lap_tiles = lap_tiles
	_marks_per_lap = ceili(lap_tiles / MARK_SPACING_TILES)
	_last_mark = laps * _marks_per_lap
	for id in ids:
		_cars[id] = CarTimes.new()


## Takes in where every car is after a step. Nothing before the start signal, when the cars are not yet followed along
## the loop; after it their distance is at hand, with no search of the track.
func read(sim: RallySim) -> void:
	if sim.race_time_s <= 0.0:
		return
	for id in _cars:
		note(id, sim.cars[id].race_distance(sim.track), sim.race_time_s)


## The car `id` has come `distance` tiles from the start line (below 0 behind it) `time_s` seconds after the start.
func note(id: String, distance: float, time_s: float) -> void:
	var car := _cars[id]
	# Laps first, then marks, as the rules count laps: the line's mark is reached on the very step the lap is.
	var reached := mini(floori(distance / _lap_tiles * _marks_per_lap), _last_mark)
	while car.next_mark <= reached:
		_pass_mark(car, time_s)


func _pass_mark(car: CarTimes, time_s: float) -> void:
	var mark := car.next_mark
	car.next_mark += 1
	if mark == _first_s.size():
		_first_s.append(time_s)
		car.gap_s = CarTimes.NO_TIME
	else:
		car.gap_s = time_s - _first_s[mark]
	if mark > 0 and mark % _marks_per_lap == 0:
		_end_lap(car, time_s)


func _end_lap(car: CarTimes, time_s: float) -> void:
	var lap_s := time_s - car.lap_began_s
	car.has_split = car.last_s != CarTimes.NO_TIME
	car.split_s = lap_s - car.last_s if car.has_split else 0.0
	car.best_s = lap_s if car.best_s == CarTimes.NO_TIME else minf(car.best_s, lap_s)
	car.last_s = lap_s
	car.lap_began_s = time_s


func of(id: String) -> CarTimes:
	return _cars[id]


## How many marks hold a time: at most the race's laps' worth and the start line.
func marks_kept() -> int:
	return _first_s.size()
