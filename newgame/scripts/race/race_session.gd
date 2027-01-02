## One race without drawing: it runs the rules in fixed steps, takes each player's input, drives the computer cars and
## the cars of players who are away, and answers what the pages show. One player races three computer cars; two to four
## race each other alone. No nodes and no clock: the page passes the time that went by.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const DriftTiming := preload("res://scripts/rally/drift_timing.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RaceBlend := preload("res://scripts/race/race_blend.gd")
const RaceStart := preload("res://scripts/race/race_start.gd")
const RallyOrder := preload("res://scripts/rally/rally_order.gd")
const RallyTimes := preload("res://scripts/rally/rally_times.gd")
const CarTimes := preload("res://scripts/rally/rally_car_times.gd")
const Limits := preload("res://scripts/limits.gd")

## The player of a race that is not told who plays.
const PLAYER_ID := "you"
## The cars of that race in seat order. On loop_a that is also the grid, front to back, so a lone player starts last
## there; the wide loop gives every car a row of its own, players first (race_start.gd).
const GRID: Array[String] = ["cpu1", "cpu2", "cpu3", PLAYER_ID]
## The track's cars; players past this get none.
const MAX_PLAYERS := Limits.RACE_CARS
## The track of a race whose options name no other.
const TRACK_ID := Options.DEFAULT_TRACK_ID
## The rules run at this step whatever the screen's rate is.
const STEP_S := Limits.STEP_S
## Most time one call makes up (6 steps): after a longer stall the race waits, and no car leaps ahead.
const MAX_CATCH_UP_S := 0.1
## Float slack, so that exactly a step's worth of time is a step.
const STEP_SLACK_S := 1e-9
## Spreads the race's seed, so that no two drivers of nearby races share theirs.
const DRIVER_SEEDS_PER_RACE := 16

## The rules' world, for drawing; only run_for() and advance() change it.
var sim: RallySim
## The last step's two ends, for drawing between them; no rule reads it.
var blend := RaceBlend.new()
## The standings for whoever asks in a running picture, ranked after the step; the rules keep their own.
var _order := RallyOrder.new()
# The places as of the last rules step, empty until asked for: only a step moves a car, so they hold until the next.
var _step_places: Array[String] = []
## The players who have a car, in seat order.
var players: Array[RacePlayer] = []
## The computer cars' drivers, by car id.
var drivers: Dictionary[String, RallyDriver] = {}

# Lap times and gaps, read from the rules after each step.
var _times: RallyTimes

# What each player holds, whether they are away, and who drives their car while they are; all by player id.
var _held: Dictionary[String, Steer.Kind] = {}
var _away: Dictionary[String, bool] = {}
var _stand_ins: Dictionary[String, RallyDriver] = {}
var _seed: int
var _strength: float
# The picture's setting, kept only for the log: the rules' car size stays the full one.
var _car_size: float
# Time passed that no step has used yet.
var _waiting_s := 0.0
# The events nobody has taken yet, and the list handed out last.
var _untaken: Array[RallySimEvent] = []
var _spare: Array[RallySimEvent] = []


## `in_seat_order` is who plays; with nobody named, it is the one player PLAYER_ID. `scores`, by player id, order the
## start where one car takes each row.
func _init(options: Options, race_seed: int, in_seat_order: Array[RacePlayer] = [],
		scores: Dictionary[String, float] = {}) -> void:
	_seed = race_seed
	_strength = clampf(options.driver_strength, 0.0, 1.0)
	_car_size = clampf(options.car_size, Options.CAR_SIZE_MIN, Options.CAR_SIZE_MAX)
	players = in_seat_order.slice(0, MAX_PLAYERS)
	if players.is_empty():
		players = [RacePlayer.new(PLAYER_ID)]
	for player in players:
		_held[player.id] = Steer.Kind.NONE
		_away[player.id] = false
	var slots := _make_slots(race_seed)
	if RaceStart.one_per_row(options.track_id):
		RaceStart.give_rows(slots, scores, race_seed)
	var track: RallyTrack = RallyTrack.by_id(options.track_id)
	sim = RallySim.new(track, slots, _settings_from(options), RallySim.seeded_draw(race_seed))
	# The help slider is for the players; the computer cars drive with the usual help.
	for id in drivers:
		sim.help_of[id] = RallySettings.new().help
	sim.tie_winner = players[0].id if players.size() == 1 else ""
	var ids: Array[String] = []
	ids.assign(sim.cars.keys())
	_times = RallyTimes.new(track.length(), sim.settings.laps, ids)


# The cars in seat order, each with its driver: computer cars only for a lone player, in the seats ahead of theirs.
func _make_slots(race_seed: int) -> Array[RallySlot]:
	var ids: Array[String] = []
	if players.size() == 1:
		ids.assign(GRID.slice(0, GRID.find(PLAYER_ID)))
	for player in players:
		ids.append(player.id)
	var slots: Array[RallySlot] = []
	for i in ids.size():
		var id := ids[i]
		var is_player := _held.has(id)
		slots.append(RallySlot.new(id, RallySlot.Kind.PHONE if is_player else RallySlot.Kind.CPU))
		var driver_seed := race_seed * DRIVER_SEEDS_PER_RACE + i
		if is_player:
			_stand_ins[id] = RallyDriver.new(id, Options.DRIVER_STRENGTH_DEFAULT, driver_seed)
		else:
			drivers[id] = RallyDriver.new(id, _strength, driver_seed)
	return slots


static func _settings_from(options: Options) -> RallySettings:
	var rules := RallySettings.new()
	rules.ramps = true
	rules.bump = true
	rules.driver_lines = true
	rules.hazards = false
	rules.countdown = true
	rules.laps = maxi(1, options.laps)
	rules.speed = clampf(options.car_speed, Options.CAR_SPEED_MIN, Options.CAR_SPEED_MAX)
	rules.kick_strength = clampf(options.bump_strength, Options.BUMP_STRENGTH_MIN, Options.BUMP_STRENGTH_MAX)
	rules.jump_tiles = clampf(options.jump_tiles, Rules.JUMP_TILES_MIN, Rules.JUMP_TILES_MAX)
	rules.help = options.help
	rules.new_drift = options.drift == 1
	return rules


## What a player holds from the next step on. An id without a car changes nothing.
func set_input(id: String, held: Steer.Kind) -> void:
	if _held.has(id):
		_held[id] = held


## What that player holds, for a picture of their arrows; none for an id without a car.
func held_of(id: String) -> Steer.Kind:
	return _held.get(id, Steer.Kind.NONE)


## While a player is away the computer drives their car. An id without a car changes nothing.
func set_away(id: String, away: bool) -> void:
	if _away.has(id):
		_away[id] = away


## Whether the computer drives that player's car for now.
func is_away(id: String) -> bool:
	return _away.get(id, false)


## Lets `delta_s` seconds pass with the first player holding `player_steer`, as run_for() does.
func advance(delta_s: float, player_steer: Steer.Kind) -> Array[RallySimEvent]:
	set_input(players[0].id, player_steer)
	return run_for(delta_s)


## Lets `delta_s` seconds pass and returns what happened in the steps run.
func run_for(delta_s: float) -> Array[RallySimEvent]:
	var events: Array[RallySimEvent] = []
	_waiting_s = minf(_waiting_s + maxf(delta_s, 0.0), MAX_CATCH_UP_S)
	while _waiting_s >= STEP_S - STEP_SLACK_S and not sim.race_over():
		_waiting_s -= STEP_S
		# The computer drivers read the race first, so the step alone lies between the two ends.
		var inputs := _step_inputs()
		blend.before_step(sim)
		events.append_array(sim.step(STEP_S, inputs))
		blend.after_step(sim)
		_step_places.clear()
		_times.read(sim)
	_untaken.append_array(events)
	return events


## What happened in all steps since the last take, for a picture that does not run the steps itself.
## The list is good until the next take, which clears it: the two lists take turns, so a picture makes none.
func take_events() -> Array[RallySimEvent]:
	var out := _untaken
	_untaken = _spare
	_untaken.clear()
	_spare = out
	return out


## How far the picture is from the last step but one (0) to the last step (1): the time not used yet. The step that ends
## the race is drawn whole: no step follows it, and the race for one draws no picture after it.
func draw_share() -> float:
	return 1.0 if sim.race_over() else clampf(_waiting_s / STEP_S, 0.0, 1.0)


# What every car holds for the coming step.
func _step_inputs() -> Dictionary[String, Steer.Kind]:
	var inputs: Dictionary[String, Steer.Kind] = {}
	for id in _held:
		sim.cars[id].stand_in = _away[id]
		# A present player's stand-in is told of the step too: taking over must not take the race so far for one long
		# step and start with a mistake. It does not work out a steer, which costs time and would be thrown away.
		if _away[id]:
			inputs[id] = _stand_ins[id].steer(sim)
		else:
			_stand_ins[id].wait(sim)
			inputs[id] = _held[id]
	for id in drivers:
		inputs[id] = drivers[id].steer(sim)
	return inputs


func countdown_left_s() -> float:
	return sim.countdown_remaining_s()


## A start countdown that is still running begins again, whole.
func restart_countdown() -> void:
	sim.restart_countdown()


## The lap the first player is on, from 1 to the race's laps.
func lap() -> int:
	return lap_of(players[0].id)


## The first player's place, from 1.
func place() -> int:
	return place_of(players[0].id)


## The first player's bolts.
func bolts() -> int:
	return bolts_of(players[0].id)


func lap_of(id: String) -> int:
	return mini(_car(id).laps_completed + 1, sim.settings.laps)


func place_of(id: String) -> int:
	return places().find(id) + 1


## The same place as of the last rules step, worked out once however often it is asked: for the phones' messages.
func step_place_of(id: String) -> int:
	if _step_places.is_empty():
		_step_places = places()
	return _step_places.find(id) + 1


func bolts_of(id: String) -> int:
	return _car(id).bolts


## True once the first player's car has run all its laps.
func player_finished() -> bool:
	return _car(players[0].id).finished


## 0 when the last call has not started or the race is over.
func last_call_left_s() -> float:
	return sim.last_call_remaining_s()


func race_over() -> bool:
	return sim.race_over()


## That car's lap times, split and time behind first, as of the last step.
func times_of(id: String) -> CarTimes:
	return _times.of(id)


## All cars' ids, in the grid's order.
func car_ids() -> Array[String]:
	return sim.cars.keys()


## The players' car ids, in seat order.
func player_ids() -> Array[String]:
	var out: Array[String] = []
	for player in players:
		out.append(player.id)
	return out


## Car ids from first place to last.
func places() -> Array[String]:
	return _order.ids(sim.cars, sim.track, sim.finish_ticks, sim.tie_winner)


## The log line of this race's start, with every setting; the caller prints it.
func start_line() -> String:
	var rules := sim.settings
	var words := PackedStringArray([
		"track %s" % sim.track.id,
		"seed %d" % _seed,
		"laps %d" % rules.laps,
		"ramps %s" % _on_off(rules.ramps),
		"hazards %s" % _on_off(rules.hazards),
		"countdown %s" % _on_off(rules.countdown),
		"car speed %.2f" % rules.speed,
		"car size %.2f" % _car_size,
		"jump length %.2f" % rules.jump_tiles,
		"driver strength %.2f" % _strength,
		"steering help %s" % str(SteeringHelp.Help.find_key(rules.help)).to_lower(),
		"drift %s" % str(DriftTiming.Timing.find_key(rules.drift)).to_lower(),
		"new drift %s" % _on_off(rules.new_drift),
		"timer scale %.2f" % rules.timer_scale,
	])
	return "race: " + ", ".join(words)


static func _on_off(on: bool) -> String:
	return "on" if on else "off"


func _car(id: String) -> RallyCar:
	return sim.cars[id]
