## Replays the car rules against every recorded Dart race: each car is driven from step 0 with the recorded inputs,
## settings, drops and step time, and compared in every recorded state and on every step's events, up to the step that
## rally_car_cut.gd works out (first item, contact or catch-up).
extends "res://tests/rally/rally_car_case.gd"

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const Cut := preload("res://tests/rally/rally_car_cut.gd")
const DriftTiming := preload("res://scripts/rally/drift_timing.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const TOLERANCE := 1e-6
const EVENT_NAMES: Dictionary[int, String] = {
	RallyCar.Event.DRIFT_TIER_1: "driftTier1",
	RallyCar.Event.DRIFT_TIER_2: "driftTier2",
	RallyCar.Event.RELEASE_BOOST: "releaseBoost",
	RallyCar.Event.WALL_BUMP: "wallBump",
}
## Steps compared per seat, worked out apart from this code from the trace files. A change means the traces changed or
## the replay lost ground.
const COMPARED: Dictionary[String, Array] = {
	"car_light.json": [141],
	"car_off.json": [195],
	"car_strong.json": [100],
	"drift_slow.json": [20, 0, 20, 7],
	"last_call.json": [20, 0],
	"pack8.json": [110, 90, 213, 98, 100, 100, 100, 100],
	"pack8_settings.json": [20, 0, 80, 10, 20, 20, 20, 20],
	"solo.json": [285],
}


func test_every_trace_is_cut_where_its_marks_and_states_say() -> void:
	eq(RallyTrace.names().size(), COMPARED.size(), "traces found")
	for file in RallyTrace.names():
		var got := Cut.last_steps(RallyTrace.new(file))
		eq(Array(got), COMPARED.get(file, []), file + " steps compared per car")


func test_every_car_drives_like_the_recorded_race() -> void:
	eq(RallyTrace.names().size(), COMPARED.size(), "traces found")
	for file in RallyTrace.names():
		var trace := RallyTrace.new(file)
		var last := Cut.last_steps(trace)
		for i in last.size():
			var faults := _replay(trace, i, last[i])
			var first := "none" if faults.is_empty() else faults[0]
			check(faults.is_empty(), "%s %s: %d wrong, first %s" % [file, trace.seats()[i], faults.size(), first])


## Steps in which the cars stand still before the race, counted as the sim counts its countdown down.
func _countdown_steps(trace: RallyTrace) -> int:
	if not trace.setting("countdown"):
		return 0
	var left := float(Rules.COUNTDOWN_S)
	var count := 0
	while left > 1e-9:
		left -= trace.dt()
		count += 1
	return count


func _start_car(trace: RallyTrace, index: int) -> RallyCar:
	var row: Array = trace.states()[0]["cars"][index]
	var speed: float = trace.setting("speed")
	var seat: String = trace.seats()[index]
	var car := RallyCar.new(seat, row[trace.column("x")], row[trace.column("y")], row[trace.column("heading")], speed)
	var timing: String = trace.setting("drift")
	car.drift_timing = DriftTiming.Timing.keys().find(timing.to_upper()) as DriftTiming.Timing
	return car


## One racing step as the sim takes it for a car that nothing else touches.
func _step(trace: RallyTrace, car: RallyCar, step: int) -> Array[String]:
	var named: String = trace.setting("help")
	var help := SteeringHelp.Help.keys().find(named.to_upper()) as SteeringHelp.Help
	var steer := trace.steer(car.id, step) as Steer.Kind
	if trace.dropped_at(car.id) <= step:
		help = SteeringHelp.Help.STRONG
		steer = Steer.Kind.NONE
	var names: Array[String] = []
	for event in car.step(trace.dt(), steer, loop_a(), help):
		names.append(EVENT_NAMES[event])
	car.track_distance(loop_a())
	return names


func _replay(trace: RallyTrace, index: int, last: int) -> Array[String]:
	var faults: Array[String] = []
	var car := _start_car(trace, index)
	var frozen := _countdown_steps(trace)
	var states := trace.states()
	var next := 0
	for step in last + 1:
		if step > frozen:
			var got := _step(trace, car, step)
			var want := trace.events_of(car.id, step)
			if got != want:
				faults.append("step %d events: got %s, want %s" % [step, got, want])
		if next < states.size() and roundi(states[next]["step"]) == step:
			_compare(trace, car, states[next]["cars"][index], faults)
			next += 1
	return faults


func _compare(trace: RallyTrace, car: RallyCar, row: Array, faults: Array[String]) -> void:
	var got: Dictionary[String, float] = {
		"x": car.x, "y": car.y, "heading": car.heading, "speed": car.speed,
		"distance": car.race_distance(loop_a()), "lap": car.laps_completed,
		"driftDir": Steer.sign_of(car.drift_direction()), "driftSeconds": car.drift_seconds(),
		"driftTier": car.drift_tier(), "boostRemaining": car.boost_remaining,
	}
	for field: String in got:
		var want: float = row[trace.column(field)]
		if not absf(got[field] - want) <= TOLERANCE:
			faults.append("%s: got %s, want %s (recorded x %s)" % [field, got[field], want, row[0]])
