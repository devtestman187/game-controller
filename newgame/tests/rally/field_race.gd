## Whole races of 4 or 8 cars, told as one hash for every second of every car's numbers and every event, bit for bit.
## The computer driver steers every car (half are people's seats, so a computer car may not take them back), and now
## and then a seat holds a random steer, which puts cars into walls. tests/make_same_field.gd writes the recording.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const FIXTURE_PATH := "res://tests/rally/same_field.json"
## [track, cars, race seed, car size]: both tracks, both fields, two car sizes.
const RACES: Array[Array] = [
	["loop_a", 4, 1, 1.0], ["loop_b", 4, 2, 1.0], ["loop_b", 4, 3, 0.5],
	["loop_a", 8, 4, 1.0], ["loop_b", 8, 5, 1.0], ["loop_b", 8, 6, 0.5]]
const LAPS := 2
const STEP_S := 1.0 / 60.0
const STEPS_A_HASH := 60
## Longest race recorded, in steps: five minutes, far past the hard stop of two laps.
const MOST_STEPS := 18000
## A seat holds a random steer for HOLD_STEPS out of every EVERY_STEPS.
const HOLD_STEPS := 45
const EVERY_STEPS := 300


## The sim of one race, its drivers and the random holds.
class Field extends RefCounted:
	var sim: RallySim
	var _drivers: Dictionary[String, RallyDriver] = {}
	var _random := RandomNumberGenerator.new()
	var _held: Dictionary[String, Steer.Kind] = {}

	## `race` is a row like RACES'; `rules` is all its settings.
	func _init(race: Array, rules: RallySettings) -> void:
		var cars: int = race[1]
		var race_seed: int = race[2]
		var slots: Array[RallySlot] = []
		for i in cars:
			var id := "c%d" % i
			slots.append(RallySlot.new(id, RallySlot.Kind.CPU if i % 2 == 0 else RallySlot.Kind.PHONE))
			_drivers[id] = RallyDriver.new(id, 0.3 + 0.7 * i / cars, race_seed * 16 + i)
		var track_id: String = race[0]
		var track: RallyTrack = RallyTrack.by_id(track_id)
		sim = RallySim.new(track, slots, rules, RallySim.seeded_draw(race_seed))
		_random.seed = race_seed

	## What every seat holds for the coming step.
	func inputs() -> Dictionary[String, Steer.Kind]:
		var out: Dictionary[String, Steer.Kind] = {}
		var seat := 0
		for id: String in _drivers:
			var steer := _drivers[id].steer(sim)
			var into := (sim.tick + seat * HOLD_STEPS) % EVERY_STEPS
			if into == 0:
				_held[id] = [Steer.Kind.NONE, Steer.Kind.LEFT, Steer.Kind.RIGHT][_random.randi() % 3]
			out[id] = _held.get(id, Steer.Kind.NONE) if into < HOLD_STEPS else steer
			seat += 1
		return out


static func field_rules(laps_to_run: int, car_size: float) -> RallySettings:
	var rules := RallySettings.new()
	rules.laps = laps_to_run
	rules.bump = true
	rules.ramps = true
	rules.car_size = car_size
	return rules


## {"hashes": one a second, "events": how many of each kind, "laps": laps done by all cars, "steps"}.
static func record(index: int) -> Dictionary:
	var race: Array = RACES[index]
	var field := Field.new(race, field_rules(LAPS, race[3]))
	var sim := field.sim
	var hashes: Array[String] = []
	var events: Dictionary = {}
	var told: Array = []
	var steps := 0
	while not sim.race_over() and steps < MOST_STEPS:
		for event: RallySimEvent in sim.step(STEP_S, field.inputs()):
			told.append([event.id, event.kind, event.other_id])
			var kind: String = RallyCar.Event.find_key(event.kind)
			events[kind] = int(events.get(kind, 0)) + 1
		told.append(state_of(sim))
		steps += 1
		if steps % STEPS_A_HASH == 0 or sim.race_over():
			hashes.append(hash_of(told))
			told = []
	var laps := 0
	for car: RallyCar in sim.cars.values():
		laps += car.laps_completed
	return {"hashes": hashes, "events": events, "laps": laps, "steps": steps}


static func state_of(sim: RallySim) -> Array:
	var out: Array = [sim.tick, sim.phase, sim.time_s, sim.place_order(), sim.finish_ticks, sim.finish_times_s,
			sim.world.rabbit.kept_away(), sim.last_call_remaining_s()]
	for id: String in sim.cars:
		var car := sim.cars[id]
		out.append([car.x, car.y, car.heading, car.speed, car.speed_scale, car.boost_remaining, car.bolts,
				car.has_shield, car.laps_completed, car.finished, car.bumped, car.jumps, car.jump_progress(),
				car.drift_seconds(), car.drift_direction(), car.edges.grass_side, car.edges.wall_hits,
				car.race_distance(sim.track), sim.car_items[id].taken_items(), sim.car_items[id].slow_remaining()])
	return out


static func hash_of(told: Array) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(var_to_bytes(told))
	return hashing.finish().hex_encode()
