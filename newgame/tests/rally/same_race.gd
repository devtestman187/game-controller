## A minute of racing on loop_b with four people steering, bumps and ramps on, told as one hash a second of every car,
## event, place, lap time and drawing pose, bit for bit. A change to the rules that moves anything changes a hash.
extends RefCounted

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RecordedOptions := preload("res://tests/recorded_options.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")

## The recording made before the rules were made faster; tests/make_same_race.gd writes it.
const FIXTURE_PATH := "res://tests/rally/same_race_loop_b.json"
## Racing steps after the countdown: 60 s at 60 steps a second.
const RACE_STEPS := 3600
const STEPS_A_HASH := 60
## How long each player holds what they hold, in steps.
const HOLD_STEPS := 40
## Enough laps that nobody finishes inside the minute.
const LAPS := 10
const SEATS := 4
const RACE_SEED := 1
const STEER_SEED := 7


## {"hashes": one a second, "events": how many of each kind, "right_of_16": steps with a car there}.
static func record() -> Dictionary:
	var options := RecordedOptions.make()
	options.laps = LAPS
	var seats: Array[RacePlayer] = []
	for i in SEATS:
		seats.append(RacePlayer.new("p%d" % i, i))
	var session := RaceSession.new(options, RACE_SEED, seats)
	while session.countdown_left_s() > 0.0:
		session.run_for(RaceSession.STEP_S)
	var random := RandomNumberGenerator.new()
	random.seed = STEER_SEED
	var hashes: Array[String] = []
	var events: Dictionary = {}
	var right := 0
	var told: Array = []
	for step in RACE_STEPS:
		if step % HOLD_STEPS == 0:
			for i in SEATS:
				var held: Steer.Kind = [Steer.Kind.NONE, Steer.Kind.LEFT, Steer.Kind.RIGHT][random.randi() % 3]
				session.set_input("p%d" % i, held)
		for event: RallySimEvent in session.run_for(RaceSession.STEP_S):
			told.append([event.id, event.kind, event.other_id])
			var kind: String = RallyCar.Event.find_key(event.kind)
			events[kind] = int(events.get(kind, 0)) + 1
		told.append(_state(session))
		if session.sim.cars.values().any(func(c: RallyCar) -> bool: return c.x >= 16.0):
			right += 1
		if (step + 1) % STEPS_A_HASH == 0:
			hashes.append(_hash(told))
			told = []
	return {"hashes": hashes, "events": events, "right_of_16": right}


static func _state(session: RaceSession) -> Array:
	var sim := session.sim
	var out: Array = [sim.tick, sim.phase, session.places(), sim.world.rabbit.kept_away()]
	for id: String in sim.cars:
		var car := sim.cars[id]
		var times := session.times_of(id)
		var to := session.blend.to_of(id, sim)
		var from := session.blend.from_of(id, to)
		out.append([car.x, car.y, car.heading, car.speed, car.laps_completed, car.bolts, car.jumps,
				car.race_distance(sim.track), car.jump_progress(), times.gap_s, times.last_s,
				to.at, to.heading, to.nose, to.jump_progress, from.at, from.heading, from.nose, from.jump_progress])
	return out


static func _hash(told: Array) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(var_to_bytes(told))
	return hashing.finish().hex_encode()
