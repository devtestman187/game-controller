## Where across the road one computer driver likes to run, and how it goes round a car close ahead. Without the
## settings' driver_lines it is today's driver: the middle of the road, whoever is there. It has random numbers of its
## own, so that the driver's other draws are the same with lines and without.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## The three lines a driver can keep, in tiles right of the middle: left, middle and right of the road. A body and a
## little air apart.
const LINES_TILES: Array[float] = [-0.6, 0.0, 0.6]
## Each driver is off its line by up to this, so that two on the same line are not one behind the other exactly.
const SPREAD_TILES := 0.05
## The farthest from the middle a driver goes, so that it does not scrape the wall.
const LIMIT_TILES := 0.7
## A car this far ahead along the road or nearer is gone round.
const AHEAD_TILES := 2.4
## A car this far behind still counts: it is alongside until the bodies are clear of each other.
const ALONGSIDE_TILES := 1.2
## How far to the side of another car the driver passes: a body's width and a little air.
const CLEAR_TILES := 0.65

## Off the start a driver stays in the lane it stands in for this long a way: cars crossing to their lines from the
## grid run into each other.
const HOLD_START_TILES := 5.0

var _home_tiles: float
# Where the car stood when the driver first looked: how far into the race, and how far right of the middle.
var _start_tiles := INF
var _start_lateral_tiles := 0.0


## Seats next to each other have seeds next to each other, and so different lines.
func _init(driver_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = driver_seed
	var spread := rng.randf_range(-SPREAD_TILES, SPREAD_TILES)
	_home_tiles = LINES_TILES[posmod(driver_seed, LINES_TILES.size())] + spread


## The driver's lateral aim when nothing on the road asks for another.
func home(sim: RallySim, car: RallyCar) -> float:
	if not sim.settings.driver_lines:
		return 0.0
	var at := car.race_distance(sim.track)
	if _start_tiles == INF:
		_start_tiles = at
		_start_lateral_tiles = sim.track.lateral_offset(car.x, car.y)
	return _start_lateral_tiles if at - _start_tiles < HOLD_START_TILES else _home_tiles


## `wanted` (tiles right of the middle), or a way past the nearest car ahead that stands in it. With no room on either
## side the driver holds what it wanted.
func around(sim: RallySim, car: RallyCar, progress: float, wanted: float) -> float:
	if not sim.settings.driver_lines:
		return wanted
	var other := _car_ahead(sim, car, progress)
	if other == null:
		return wanted
	var theirs := sim.track.lateral_offset(other.x, other.y)
	if absf(wanted - theirs) >= CLEAR_TILES:
		return wanted
	# The side the car is on already comes first: crossing behind the other one would run into it.
	var mine := sim.track.lateral_offset(car.x, car.y)
	var side := 1.0 if mine >= theirs else -1.0
	for way: float in [side, -side]:
		var past := theirs + way * CLEAR_TILES
		if absf(past) <= LIMIT_TILES:
			return past
	return wanted


func _car_ahead(sim: RallySim, car: RallyCar, progress: float) -> RallyCar:
	var length := sim.track.length()
	var nearest: RallyCar = null
	var nearest_tiles := AHEAD_TILES
	for other: RallyCar in sim.cars.values():
		# The straight distance first: finding a car's place along the road is the costly part.
		var apart := Vector2(other.x - car.x, other.y - car.y).length()
		if other == car or other.finished or other.airborne() or apart > AHEAD_TILES + Rules.CAR_RADIUS_TILES:
			continue
		var there := sim.track.nearest_progress(other.x, other.y)
		var ahead := fposmod(there - progress + ALONGSIDE_TILES, length) - ALONGSIDE_TILES
		if ahead <= nearest_tiles:
			nearest = other
			nearest_tiles = ahead
	return nearest
