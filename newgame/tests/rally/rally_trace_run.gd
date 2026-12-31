## One recorded Dart race run again from step 0 by the ported sim, with the recorded settings, inputs, drops, draws and
## step time. Collects every place where it differs from the recording.
extends RefCounted

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const Marks := preload("res://tests/rally/rally_marks.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyPlace := preload("res://scripts/rally/rally_place.gd")
const DriftTiming := preload("res://scripts/rally/drift_timing.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const TOLERANCE := 1e-6
## These fields are whole numbers or yes and no, and must match exactly.
const EXACT: Array[String] = ["lap", "place", "bolts", "boltsThisLap", "shield", "driftDir", "driftTier", "finished"]
const EVENT_NAMES: Dictionary[int, String] = {
	RallyCar.Event.DRIFT_TIER_1: "driftTier1",
	RallyCar.Event.DRIFT_TIER_2: "driftTier2",
	RallyCar.Event.RELEASE_BOOST: "releaseBoost",
	RallyCar.Event.WALL_BUMP: "wallBump",
	RallyCar.Event.PAD_BOOST: "padBoost",
}

var sim: RallySim
## Every difference, in the order found: the first is where to look.
var faults: Array[String] = []
var states_compared := 0
var draws_taken := 0

var _trace: RallyTrace
var _events: Dictionary[int, Array] = {}
var _marks: Dictionary[int, Array] = {}


func _init(trace: RallyTrace) -> void:
	_trace = trace
	if trace.problem != "":
		faults.append(trace.problem)
		return
	var slots: Array[RallySlot] = []
	for seat: String in trace.seats():
		slots.append(RallySlot.new(seat))
	sim = RallySim.new(RallyTrack.by_id(trace.track_id()), slots, _settings(), _next_draw)
	_by_step(trace.events(), _events)
	_by_step(trace.marks(), _marks)


## Drives the whole race and compares it.
func run() -> void:
	if sim == null:
		return
	var states := _trace.states()
	var next := 0
	var step := 0
	while true:
		if next < states.size() and roundi(states[next]["step"]) == step:
			_compare_state(step, states[next])
			next += 1
		if sim.race_over() or step >= _trace.steps():
			break
		step += 1
		_step(step)
	_compare_end(step, next)


func _settings() -> RallySettings:
	var rules := RallySettings.new()
	var race_round: float = _trace.setting("round")
	var help: String = _trace.setting("help")
	var drift: String = _trace.setting("drift")
	var laps: float = _trace.setting("laps")
	rules.race_round = int(race_round)
	rules.help = SteeringHelp.Help.keys().find(help.to_upper()) as SteeringHelp.Help
	rules.drift = DriftTiming.Timing.keys().find(drift.to_upper()) as DriftTiming.Timing
	rules.laps = int(laps)
	rules.timer_scale = _trace.setting("timerScale")
	rules.speed = _trace.setting("speed")
	rules.car_size = _trace.setting("carSize")
	rules.countdown = _trace.setting("countdown")
	return rules


func _next_draw() -> float:
	var draws := _trace.draws()
	draws_taken += 1
	if draws_taken > draws.size():
		faults.append("draw %d: the recording has only %d" % [draws_taken, draws.size()])
		return 0.0
	return draws[draws_taken - 1]


func _by_step(rows: Array, into: Dictionary[int, Array]) -> void:
	for row: Array in rows:
		var step := roundi(row[0])
		if not into.has(step):
			into[step] = []
		into[step].append("%s %s" % [row[1], row[2]])


func _step(step: int) -> void:
	var inputs: Dictionary[String, Steer.Kind] = {}
	for seat: String in _trace.seats():
		if _trace.dropped_at(seat) == step:
			sim.mark_dropped(seat)
		inputs[seat] = _trace.steer(seat, step) as Steer.Kind
	# The recorded game turned every drifting car at 0.4, the wide drift a computer-driven car keeps.
	for car: RallyCar in sim.cars.values():
		car.computer_steered = true
	var before := Marks.snapshot(sim)
	var last_call := sim.last_call_remaining_s() > 0.0
	var events: Array[String] = []
	for event in sim.step(_trace.dt(), inputs):
		events.append("%s %s" % [event.id, EVENT_NAMES[event.kind]])
	_same(step, "events", events, _events.get(step, []))
	_same(step, "marks", Marks.of_step(sim, before, last_call, events), _marks.get(step, []))


func _same(step: int, what: String, got: Variant, want: Variant) -> void:
	if got != want:
		faults.append("step %d %s: got %s, want %s" % [step, what, got, want])


func _near(step: int, what: String, got: float, want: float) -> void:
	if not absf(got - want) <= TOLERANCE:
		faults.append("step %d %s: got %s, want %s" % [step, what, got, want])


func _compare_state(step: int, want: Dictionary) -> void:
	states_compared += 1
	var phase_name: String = RallySim.Phase.keys()[sim.phase]
	_same(step, "tick", sim.tick, roundi(want["tick"]))
	_same(step, "phase", phase_name.to_lower(), want["phase"])
	_near(step, "time", sim.time_s, want["time"])
	_near(step, "raceTime", sim.race_time_s, want["raceTime"])
	_near(step, "countdown", sim.countdown_remaining_s(), want["countdown"])
	_near(step, "lastCall", sim.last_call_remaining_s(), want["lastCall"])
	var places: Dictionary[String, int] = {}
	for place in sim.ranking():
		places[place.id] = place.place
	var rows: Array = want["cars"]
	var seats := _trace.seats()
	_same(step, "cars", sim.cars.size(), rows.size())
	for i in seats.size():
		var seat: String = seats[i]
		if sim.cars.has(seat):
			_compare_car(step, seat, places.get(seat, 0), rows[i])
		else:
			faults.append("step %d %s: no car" % [step, seat])


func _compare_car(step: int, seat: String, place: int, row: Array) -> void:
	var car := sim.cars[seat]
	var items := sim.car_items[seat]
	var got: Dictionary[String, float] = {
		"x": car.x, "y": car.y, "heading": car.heading, "speed": car.speed,
		"distance": car.race_distance(sim.track), "lap": car.laps_completed, "place": place,
		"driftDir": Steer.sign_of(car.drift_direction()), "driftSeconds": car.drift_seconds(),
		"driftTier": car.drift_tier(), "boostRemaining": car.boost_remaining,
		"bolts": car.bolts, "boltsThisLap": car.bolts_this_lap, "shield": float(car.has_shield),
		"slowFactor": items.slow_factor(), "slowRemaining": items.slow_remaining(), "finished": float(car.finished),
	}
	for field: String in got:
		var want := float(row[_trace.column(field)])
		if EXACT.has(field):
			_same(step, "%s %s" % [seat, field], got[field], want)
		else:
			_near(step, "%s %s" % [seat, field], got[field], want)
	var taken: Array[int] = []
	for item: float in row[_trace.column("taken")]:
		taken.append(roundi(item))
	_same(step, seat + " taken", items.taken_items(), taken)


func _compare_end(step: int, states_reached: int) -> void:
	_same(step, "steps", step, _trace.steps())
	_same(step, "over", sim.race_over(), true)
	_same(step, "states reached", states_reached, _trace.states().size())
	_same(step, "draws taken", draws_taken, _trace.draws().size())
	_same(step, "end", _end_kind(), _trace.end())
	var want: Dictionary[String, int] = {}
	for seat: String in _trace.seats():
		if _trace.finish_tick(seat) >= 0:
			want[seat] = _trace.finish_tick(seat)
	_same(step, "finishTicks", sim.finish_ticks, want)
	_compare_finish_times(step, want)


# The recording holds no finish times, so each is its finish tick counted back from the last recorded state: the race
# clock runs one step a tick until the end.
func _compare_finish_times(step: int, finish_ticks: Dictionary[String, int]) -> void:
	var last: Dictionary = _trace.states().back()
	var race_time: float = last["raceTime"]
	var tick := roundi(last["tick"])
	for seat: String in finish_ticks:
		var want := race_time - (tick - finish_ticks[seat]) * _trace.dt()
		_near(step, seat + " finish time", sim.finish_times_s.get(seat, -1.0), want)


# Named as the recorder names it.
func _end_kind() -> String:
	var all_finished := sim.cars.values().all(func(car: RallyCar) -> bool: return car.finished)
	if all_finished:
		return "allFinished"
	var hard_stop := Rules.HARD_STOP_S * sim.settings.timer_scale
	return "hardStop" if sim.race_time_s >= hard_stop - 1e-9 else "lastCall"
