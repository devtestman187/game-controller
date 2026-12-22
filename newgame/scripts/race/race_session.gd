## One race of the player against three computer cars, without drawing: it runs the rules in fixed steps, drives the
## computer cars and answers what the page shows. No nodes and no clock: the page passes the time that went by.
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

const PLAYER_ID := "you"
## Front to back. The player starts last, so the other cars are ahead in view and every pass is a gain.
const GRID: Array[String] = ["cpu1", "cpu2", "cpu3", PLAYER_ID]
const TRACK_ID := "loop_a"
## The rules run at this step whatever the screen's rate is.
const STEP_S := 1.0 / 60.0
## Most time one call makes up (6 steps): after a longer stall the race waits, and no car leaps ahead.
const MAX_CATCH_UP_S := 0.1
## Float slack, so that exactly a step's worth of time is a step.
const STEP_SLACK_S := 1e-9
## Spreads the race's seed, so that no two drivers of nearby races share theirs.
const DRIVER_SEEDS_PER_RACE := 16

## The rules' world, for drawing; only advance() changes it.
var sim: RallySim
## The computer cars' drivers, by car id.
var drivers: Dictionary[String, RallyDriver] = {}

var _seed: int
var _strength: float
# The picture's setting, kept only for the log: the rules' car size stays the full one.
var _car_size: float
# Time passed that no step has used yet.
var _waiting_s := 0.0


func _init(options: Options, race_seed: int) -> void:
	_seed = race_seed
	_strength = clampf(options.driver_strength, 0.0, 1.0)
	_car_size = clampf(options.car_size, Options.CAR_SIZE_MIN, Options.CAR_SIZE_MAX)
	var slots: Array[RallySlot] = []
	for i in GRID.size():
		var id := GRID[i]
		var is_player := id == PLAYER_ID
		slots.append(RallySlot.new(id, RallySlot.Kind.PHONE if is_player else RallySlot.Kind.CPU))
		if not is_player:
			drivers[id] = RallyDriver.new(id, _strength, race_seed * DRIVER_SEEDS_PER_RACE + i)
	var track: RallyTrack = RallyTrack.by_id(TRACK_ID)
	sim = RallySim.new(track, slots, _settings_from(options), RallySim.seeded_draw(race_seed))
	# The help slider is for the player; the computer cars drive with the usual help.
	for id in drivers:
		sim.help_of[id] = RallySettings.new().help
	sim.tie_winner = PLAYER_ID


static func _settings_from(options: Options) -> RallySettings:
	var rules := RallySettings.new()
	rules.ramps = true
	rules.hazards = false
	rules.countdown = true
	rules.laps = maxi(1, options.laps)
	rules.speed = clampf(options.car_speed, Options.CAR_SPEED_MIN, Options.CAR_SPEED_MAX)
	rules.jump_tiles = clampf(options.jump_tiles, Rules.JUMP_TILES_MIN, Rules.JUMP_TILES_MAX)
	rules.help = options.help
	return rules


## Lets `delta_s` seconds pass with the player holding `player_steer`, and returns what happened in the steps run.
func advance(delta_s: float, player_steer: Steer.Kind) -> Array[RallySimEvent]:
	var events: Array[RallySimEvent] = []
	_waiting_s = minf(_waiting_s + maxf(delta_s, 0.0), MAX_CATCH_UP_S)
	while _waiting_s >= STEP_S - STEP_SLACK_S and not sim.race_over():
		_waiting_s -= STEP_S
		var inputs: Dictionary[String, Steer.Kind] = {PLAYER_ID: player_steer}
		for id in drivers:
			inputs[id] = drivers[id].steer(sim)
		events.append_array(sim.step(STEP_S, inputs))
	return events


func countdown_left_s() -> float:
	return sim.countdown_remaining_s()


## The lap the player is on, from 1 to the race's laps.
func lap() -> int:
	return mini(_player().laps_completed + 1, sim.settings.laps)


## The player's place, from 1.
func place() -> int:
	return places().find(PLAYER_ID) + 1


func bolts() -> int:
	return _player().bolts


## True once the player's car has run all its laps.
func player_finished() -> bool:
	return _player().finished


## 0 when the last call has not started or the race is over.
func last_call_left_s() -> float:
	return sim.last_call_remaining_s()


func race_over() -> bool:
	return sim.race_over()


## Car ids from first place to last.
func places() -> Array[String]:
	return sim.place_order()


## Jumps taken so far, by car id.
func jumps() -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for car: RallyCar in sim.cars.values():
		out[car.id] = car.jumps
	return out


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
		"timer scale %.2f" % rules.timer_scale,
	])
	return "race: " + ", ".join(words)


static func _on_off(on: bool) -> String:
	return "on" if on else "off"


func _player() -> RallyCar:
	return sim.cars[PLAYER_ID]
