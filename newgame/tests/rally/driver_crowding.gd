## The measure of how much four computer drivers clump, and how fast one drives alone, both with the race's own
## settings. A race here is the race session's, with its one player away, so that all four cars are computer driven.
extends RefCounted

const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const DriverRace := preload("res://tests/rally/driver_race.gd")

const RACES := 20
## Laps a car alone drives for its pace.
const SOLO_LAPS := 2
## Two bodies this much apart or less count as touching: a push leaves them exactly a body apart.
const TOUCH_SLACK_TILES := 1e-6
## A first lap, or a solo race, that takes longer than this has gone wrong.
const LIMIT_S := 200.0


## The share of the steps from "Go" until the first car ends its first lap in which any two cars' bodies overlap or
## touch, over all RACES races. A car in the air touches nothing.
static func overlap_share(track_id: String) -> float:
	var touching := 0
	var steps := 0
	for race_seed in RACES:
		var options := Options.new()
		options.track_id = track_id
		var session := RaceSession.new(options, race_seed + 1)
		session.set_away(RaceSession.PLAYER_ID, true)
		while not _first_lap_done(session.sim) and session.sim.race_time_s < LIMIT_S:
			session.run_for(RaceSession.STEP_S)
			if session.sim.phase != RallySim.Phase.RACING:
				continue
			steps += 1
			if _any_touch(session.sim):
				touching += 1
	return float(touching) / float(steps)


## The mean lap time of one computer car alone on the track, over all RACES seeds; negative when one did not finish.
static func solo_lap_s(track_id: String) -> float:
	var total_s := 0.0
	for race_seed in RACES:
		var options := Options.new()
		options.track_id = track_id
		options.laps = SOLO_LAPS
		var rules := RaceSession._settings_from(options)
		var race := DriverRace.new([options.driver_strength], race_seed + 1, rules, track_id)
		race.run(LIMIT_S)
		if not race.all_finished():
			return -1.0
		total_s += race.sim.finish_times_s["c0"] / SOLO_LAPS
	return total_s / RACES


static func _first_lap_done(sim: RallySim) -> bool:
	for car: RallyCar in sim.cars.values():
		if car.laps_completed > 0:
			return true
	return false


static func _any_touch(sim: RallySim) -> bool:
	var cars: Array[RallyCar] = []
	cars.assign(sim.cars.values())
	var reach := 2.0 * Rules.CAR_RADIUS_TILES * sim.settings.car_size + TOUCH_SLACK_TILES
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			if cars[i].airborne() or cars[j].airborne():
				continue
			if Vector2(cars[i].x - cars[j].x, cars[i].y - cars[j].y).length() <= reach:
				return true
	return false
