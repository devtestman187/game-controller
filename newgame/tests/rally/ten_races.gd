## Ten races, told as one hash a second of every step: every car's numbers, every event, every steer (the computer
## drivers' too), and in a race for up to four the places the pages and phones are given. Five go through RaceSession as
## the game calls it, four are fields of eight, and one is built so that two pairs finish level.
## tests/make_ten_races.gd writes the recording; test_rally_ten_races.gd compares with it.
extends RefCounted

const FieldRace := preload("res://tests/rally/field_race.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RecordedOptions := preload("res://tests/recorded_options.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const FIXTURE_PATH := "res://tests/rally/ten_races.json"
## [name, track, players, seed, laps, driver strength, away spans]. A span is [player, from step, to step], -1 for
## never back. One player races three computer cars. The first race's seed is one whose cars meet something that slows
## them (23 since the starting grid; 22 had none then).
const SESSIONS: Array[Array] = [
	["alone on loop_b, away and back", "loop_b", 1, 23, 2, 0.5, [[0, 600, 1500]]],
	["alone on loop_a", "loop_a", 1, 12, 1, 1.0, []],
	["four on loop_b, three away", "loop_b", 4, 13, 2, 0.5, [[0, 300, 900], [1, 600, -1], [2, 1200, 1800]]],
	["four on loop_a, two away", "loop_a", 4, 14, 1, 0.5, [[2, 300, -1], [3, 500, 1100]]],
	["two on loop_b, one gone for good", "loop_b", 2, 15, 1, 0.5, [[1, 400, -1]]]]
## [name, track, cars, seed, car size, laps, hazards], every one with driver_lines as the game has them.
const FIELDS: Array[Array] = [
	["eight on loop_b with hazards", "loop_b", 8, 16, 1.0, 2, true],
	["eight on loop_a with hazards", "loop_a", 8, 17, 1.0, 1, true],
	["eight small cars on loop_b", "loop_b", 8, 18, 0.5, 1, false],
	["eight on loop_a with a countdown", "loop_a", 8, 19, 1.0, 1, true]]
const TIE_NAME := "two level finishes on loop_a"
## The car that takes an exact tie in the built race: the second of its row, so that the seat alone would not give it.
const TIE_WINNER := "c1"
## How long a player holds what they hold, in steps.
const HOLD_STEPS := 40
## Keeps the players' random steers apart from the race's own draw.
const STEER_SEED_OFFSET := 100
## The built race's cars are carried round the lap by these shares of it, each less than half a lap on.
const CARRY_SHARES: Array[float] = [0.3, 0.6, 0.9]
## Where the built race lets the cars go: tiles before the line, front row then back row.
const TIE_FRONT_TILES := 0.6
const TIE_BACK_TILES := 1.6
## Near enough to the middle that, at half size, neither lane reaches the bolt by the line.
const TIE_LANE_TILES := 0.2
const TIE_CAR_SIZE := 0.5


## Keeps what every car held in the last step. The session tells nobody, and the computer drivers cannot be asked again:
## asking moves their random numbers on.
class Seen extends RaceSession:
	var inputs: Dictionary[String, Steer.Kind] = {}

	func _step_inputs() -> Dictionary[String, Steer.Kind]:
		inputs = super()
		return inputs


## One race's recording as it grows: a hash a second, and how often each thing the races must have was there.
class Tape extends RefCounted:
	var hashes: Array[String] = []
	var seen: Dictionary = {}
	var steps := 0
	var _told: Array = []

	func count(what: String, more := 1) -> void:
		seen[what] = int(seen.get(what, 0)) + more

	func events(happened: Array[RallySimEvent]) -> void:
		for event in happened:
			_told.append([event.id, event.kind, event.other_id])
			var kind: String = RallyCar.Event.find_key(event.kind)
			count(kind)

	## The end of one step: the cars, and whatever else was asked for.
	func step(sim: RallySim, more: Array) -> void:
		_told.append(FieldRace.state_of(sim))
		_told.append(more)
		steps += 1
		for car: RallyCar in sim.cars.values():
			count("grass_steps", 1 if car.edges.on_grass() else 0)
			count("slowed_steps", 1 if car.speed_scale < 1.0 else 0)
		count("last_call_steps", 1 if sim.last_call_remaining_s() > 0.0 else 0)
		if steps % FieldRace.STEPS_A_HASH == 0 or sim.race_over():
			hashes.append(FieldRace.hash_of(_told))
			_told = []

	func result(sim: RallySim) -> Dictionary:
		var walls := 0
		for car: RallyCar in sim.cars.values():
			walls += car.edges.wall_hits
		count("wall_hits", walls)
		count("finished", sim.finish_ticks.size())
		return {"hashes": hashes, "seen": seen, "steps": steps, "over": sim.race_over(), "track": sim.track.id,
				"cars": sim.cars.size(), "lines": sim.settings.driver_lines, "hazards": sim.settings.hazards}


static func names() -> Array[String]:
	var out: Array[String] = []
	for row in SESSIONS + FIELDS:
		var name: String = row[0]
		out.append(name)
	out.append(TIE_NAME)
	return out


## The recording of the race names()[index].
static func record(index: int) -> Dictionary:
	if index < SESSIONS.size():
		return _session_race(SESSIONS[index])
	if index < SESSIONS.size() + FIELDS.size():
		return _field_race(FIELDS[index - SESSIONS.size()])
	return tie_race()


static func _new_session(row: Array) -> Seen:
	var options := RecordedOptions.make()
	options.track_id = row[1]
	options.laps = row[4]
	options.driver_strength = row[5]
	var seats: Array[RacePlayer] = []
	var players: int = row[2]
	for i in players:
		seats.append(RacePlayer.new("p%d" % i, i))
	var race_seed: int = row[3]
	return Seen.new(options, race_seed, seats)


static func _session_race(row: Array) -> Dictionary:
	var session := _new_session(row)
	var random := RandomNumberGenerator.new()
	var race_seed: int = row[3]
	random.seed = race_seed + STEER_SEED_OFFSET
	var tape := Tape.new()
	var spans: Array = row[6]
	while not session.race_over() and tape.steps < FieldRace.MOST_STEPS:
		_apply_spans(session, spans, tape)
		if tape.steps % HOLD_STEPS == 0:
			for player in session.players:
				var held: Steer.Kind = [Steer.Kind.NONE, Steer.Kind.LEFT, Steer.Kind.RIGHT][random.randi() % 3]
				session.set_input(player.id, held)
		tape.events(session.run_for(RaceSession.STEP_S))
		_note_stand_ins(session, spans, tape)
		var places := session.places()
		var phones: Array[int] = []
		for id: String in session.sim.cars:
			phones.append(session.step_place_of(id))
		tape.step(session.sim, [session.inputs, places, phones])
	return tape.result(session.sim)


static func _apply_spans(session: Seen, spans: Array, tape: Tape) -> void:
	for span: Array in spans:
		var who: int = span[0]
		var id := session.players[who].id
		if tape.steps == span[1]:
			session.set_away(id, true)
			tape.count("taken_over")
		if tape.steps == span[2]:
			session.set_away(id, false)
			tape.count("given_back")


# A step in which an away player's car was steered otherwise than its player holds: the stand-in had the wheel.
static func _note_stand_ins(session: Seen, spans: Array, tape: Tape) -> void:
	for span: Array in spans:
		var who: int = span[0]
		var id := session.players[who].id
		var away: bool = tape.steps >= span[1] and (span[2] < 0 or tape.steps < span[2])
		if away and session.inputs.get(id, Steer.Kind.NONE) != session.held_of(id):
			tape.count("stand_in_steps")


static func _field_race(row: Array) -> Dictionary:
	var car_size: float = row[4]
	var laps: int = row[5]
	var rules := FieldRace.field_rules(laps, car_size)
	rules.driver_lines = true
	rules.hazards = row[6]
	rules.countdown = str(row[0]).ends_with("countdown")
	var field := FieldRace.Field.new([row[1], row[2], row[3], car_size], rules)
	var sim := field.sim
	var tape := Tape.new()
	while not sim.race_over() and tape.steps < FieldRace.MOST_STEPS:
		var inputs := field.inputs()
		tape.events(sim.step(FieldRace.STEP_S, inputs))
		tape.step(sim, [inputs])
	return tape.result(sim)


## Four cars, two to a row, nobody steering: carried round one lap, then let go side by side on the last straight.
## Each pair finishes on the same step with the same bolts. Also returns the order before the finish ("level") and at
## it ("order"), and each car's finished tick and bolts by id ("finishes").
static func tie_race() -> Dictionary:
	var sim := _tie_sim()
	var tape := Tape.new()
	var length := sim.track.length()
	for share in CARRY_SHARES:
		_place_rows(sim, length * share, length * share - (TIE_BACK_TILES - TIE_FRONT_TILES))
		tape.events(sim.step(FieldRace.STEP_S, {}))
		tape.step(sim, [])
	_place_rows(sim, length - TIE_FRONT_TILES, length - TIE_BACK_TILES)
	# What one lane picked up on the way round and the other did not would settle the finish instead.
	for car: RallyCar in sim.cars.values():
		car.bolts = 0
		car.boost_remaining = 0.0
	tape.events(sim.step(FieldRace.STEP_S, {}))
	tape.step(sim, [sim.place_order()])
	var level := sim.place_order()
	var apart: Array[float] = []
	for id: String in sim.cars:
		apart.append(sim.cars[id].race_distance(sim.track))
	while not sim.race_over() and tape.steps < FieldRace.MOST_STEPS:
		tape.events(sim.step(FieldRace.STEP_S, {}))
		tape.step(sim, [sim.place_order()])
	var out := tape.result(sim)
	var finishes: Dictionary = {}
	for id: String in sim.cars:
		finishes[id] = [sim.finish_ticks.get(id, -1), sim.cars[id].bolts]
	out.merge({"level": level, "distances": apart, "order": sim.place_order(), "finishes": finishes})
	return out


static func _tie_sim() -> RallySim:
	var rules := RallySettings.new()
	rules.laps = 1
	rules.hazards = false
	rules.car_size = TIE_CAR_SIZE
	var slots: Array[RallySlot] = []
	for i in 4:
		slots.append(RallySlot.new("c%d" % i))
	var sim := RallySim.new(RallyTrack.by_id("loop_a"), slots, rules, RallySim.seeded_draw(1))
	sim.tie_winner = TIE_WINNER
	return sim


# c0 and c1 side by side at `front` tiles along the lap, c2 and c3 at `back`.
static func _place_rows(sim: RallySim, front: float, back: float) -> void:
	var seat := 0
	for id: String in sim.cars:
		var along := front if seat < 2 else back
		var lane := -TIE_LANE_TILES if seat % 2 == 0 else TIE_LANE_TILES
		var at := sim.track.point_beside(along, lane)
		var way := sim.track.tangent_at(along)
		var car := sim.cars[id]
		car.x = at.x
		car.y = at.y
		car.heading = atan2(way.y, way.x)
		seat += 1
