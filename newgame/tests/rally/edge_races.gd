## One race of four computer cars on loop_b, told as how often a car is at the road's edge or past it, and how long the
## cars took. The race is the race session's, with its one player away. It uses nothing newer than the soft edges, so
## the same file counts the game as it was before them.
extends RefCounted

const RaceSession := preload("res://scripts/race/race_session.gd")
const RecordedOptions := preload("res://tests/recorded_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")

const LAPS := 5
## Float slack, in tiles, for a car stopped exactly at the road's edge.
const EDGE_SLACK_TILES := 1e-6
## A race that takes longer than this has gone wrong.
const LIMIT_S := 400.0


class Result extends RefCounted:
	## Steps, added over the four cars, on which a car's middle was at or past the road's edge or it hit a wall.
	var touch_steps := 0
	## All steps the cars drove, added over the four cars, each car until it finished.
	var car_steps := 0
	## How many separate times that happened.
	var touches := 0
	## Cars that finished, and the sum of their mean lap times.
	var finished := 0
	var lap_sum_s := 0.0


static func run(car_speed: float, race_seed: int) -> Result:
	var options := RecordedOptions.make()
	options.track_id = "loop_b"
	options.laps = LAPS
	options.car_speed = car_speed
	var session := RaceSession.new(options, race_seed)
	session.set_away(RaceSession.PLAYER_ID, true)
	var result := Result.new()
	var touching: Dictionary[String, bool] = {}
	while not session.sim.race_over() and session.sim.race_time_s < LIMIT_S:
		_count(session, session.run_for(RaceSession.STEP_S), touching, result)
	for finish_s: float in session.sim.finish_times_s.values():
		result.finished += 1
		result.lap_sum_s += finish_s / LAPS
	return result


static func _count(session: RaceSession, events: Array[RallySimEvent], touching: Dictionary[String, bool],
		result: Result) -> void:
	var bumped: Dictionary[String, bool] = {}
	for event in events:
		if event.kind == RallyCar.Event.WALL_BUMP:
			bumped[event.id] = true
	var track := session.sim.track
	var edge := track.road_width / 2.0 - EDGE_SLACK_TILES
	for id: String in session.sim.cars:
		var car: RallyCar = session.sim.cars[id]
		result.car_steps += 0 if car.finished else 1
		var now := bumped.has(id) or (not car.finished and track.distance_to_centerline(car.x, car.y) >= edge)
		if now:
			result.touch_steps += 1
			if not touching.get(id, false):
				result.touches += 1
		touching[id] = now
