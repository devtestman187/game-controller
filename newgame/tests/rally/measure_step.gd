## Times each rules step of a race on loop_b with the game's settings, a computer driver on every car. The race is
## seeded, so every run of the same rules is the same race. A new one starts when one ends. Only racing steps are
## counted: in the countdown nothing moves.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceStart := preload("res://scripts/race/race_start.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Limits := preload("res://scripts/limits.gd")
const Probe := preload("res://tests/rally/step_split_probe.gd")
const TimedTrack := preload("res://tests/rally/timed_track.gd")

const TRACK_ID := "loop_b"
const RACE_SEED := 5
## A race that has not ended of itself is left after this many racing steps (five minutes).
const WHOLE_RACE_STEPS := 18000

## Races started by the last measure() or split() call.
var races := 0
## The sim of the last step of that call.
var last_sim: RallySim = null
## Microseconds all computer drivers took before each step of the last measure() call.
var driver_times: Array[float] = []
var _cars: int
var _race_steps: int
var _drivers: Dictionary[String, RallyDriver] = {}
# Racing steps of the race that is on.
var _raced := 0


func _init(cars: int, race_steps := WHOLE_RACE_STEPS) -> void:
	_cars = cars
	_race_steps = race_steps


## One step time in microseconds for each step asked. Only the sim's step call is inside that clock.
func measure(steps: int) -> Array[float]:
	var times: Array[float] = []
	driver_times = []
	races = 0
	last_sim = null
	var track: RallyTrack = RallyTrack.by_id(TRACK_ID)
	while times.size() < steps:
		if _race_done():
			last_sim = _new_race(track, false)
		var racing := last_sim.phase == RallySim.Phase.RACING
		var started := Time.get_ticks_usec()
		var inputs := _inputs()
		var drove := Time.get_ticks_usec()
		last_sim.step(Limits.STEP_S, inputs)
		var ended := Time.get_ticks_usec()
		if racing:
			_raced += 1
			driver_times.append(float(drove - started))
			times.append(float(ended - drove))
	return times


## Mean microseconds a step over `steps` steps of probed races: "step", "drivers", every part of Probe.PARTS and, for
## the drivers and each part, part + "_search" for the nearest-point search inside it.
func split(steps: int) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {"step": 0.0, "drivers": 0.0, "drivers_search": 0.0, "rest_search": 0.0}
	races = 0
	last_sim = null
	var counted := 0
	while counted < steps:
		if _race_done():
			last_sim = _new_race(TimedTrack.new(TRACK_ID), true)
		var probe := last_sim as Probe
		var racing := probe.phase == RallySim.Phase.RACING
		var before := probe.part_usec()
		var search_before := probe.nearest_usec()
		var started := Time.get_ticks_usec()
		var inputs := _inputs()
		var drove := Time.get_ticks_usec()
		var search_between := probe.nearest_usec()
		probe.step(Limits.STEP_S, inputs)
		var ended := Time.get_ticks_usec()
		if not racing:
			continue
		_raced += 1
		counted += 1
		out["step"] += ended - drove
		out["drivers"] += drove - started
		out["drivers_search"] += search_between - search_before
		out["rest_search"] += probe.nearest_usec() - search_between
		var after := probe.part_usec()
		for key: String in after:
			out[key] = out.get(key, 0.0) + after[key] - before[key]
	out["rest"] = out["step"]
	for part: String in Probe.PARTS:
		if part != "rest":
			out["rest"] -= out.get(part, 0.0)
			out["rest_search"] -= out.get(part + "_search", 0.0)
	for key: String in out:
		out[key] /= steps
	return out


## One number for where every car of `sim` is: two runs of the same rules give the same one.
static func fingerprint(sim: RallySim) -> int:
	var out: Array = [sim.tick]
	for id: String in sim.cars:
		var car := sim.cars[id]
		out.append_array([car.x, car.y, car.heading, car.speed])
	return hash(out)


func _race_done() -> bool:
	return last_sim == null or last_sim.race_over() or _raced >= _race_steps


# Computer cars and people's seats in turn, a car a row as the game starts them on this track.
func _new_race(track: RallyTrack, probed: bool) -> RallySim:
	var slots: Array[RallySlot] = []
	_drivers = {}
	for i in _cars:
		var id := "c%d" % i
		slots.append(RallySlot.new(id, RallySlot.Kind.CPU if i % 2 == 0 else RallySlot.Kind.PHONE))
		_drivers[id] = RallyDriver.new(id, Options.DRIVER_STRENGTH_DEFAULT,
				RACE_SEED * RaceSession.DRIVER_SEEDS_PER_RACE + i)
	if RaceStart.one_per_row(TRACK_ID):
		var scores: Dictionary[String, float] = {}
		RaceStart.give_rows(slots, scores, RACE_SEED)
	# The session's own settings, so that they cannot differ from the game's.
	var rules := RaceSession._settings_from(Options.new())
	races += 1
	_raced = 0
	var draw := RallySim.seeded_draw(RACE_SEED)
	if not probed:
		return RallySim.new(track, slots, rules, draw)
	var probe := Probe.new(track, slots, rules, draw)
	# Building the race searches too, outside any step.
	(track as TimedTrack).nearest_usec = 0
	return probe


func _inputs() -> Dictionary[String, Steer.Kind]:
	var inputs: Dictionary[String, Steer.Kind] = {}
	for id: String in _drivers:
		inputs[id] = _drivers[id].steer(last_sim)
	return inputs
