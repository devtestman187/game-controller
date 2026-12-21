## Replays the car, item and rabbit rules against every recorded Dart race: each car is driven from step 0 with the
## recorded inputs, settings, drops, draw and step time, and compared in every recorded state and on every step's events
## and item marks, up to the step that rally_car_cut.gd works out (first contact or catch-up).
extends "res://tests/rally/rally_car_case.gd"

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const Cut := preload("res://tests/rally/rally_car_cut.gd")
const Replay := preload("res://tests/rally/rally_replay.gd")
const TOLERANCE := 1e-6
const ITEM_MARKS: Array[String] = ["bolt", "shield", "shieldPop", "cone", "puddle", "rabbit"]
## Steps compared per seat, worked out apart from this code from the trace files. A change means the traces changed or
## the replay lost ground. The one-car races are compared to their last step.
const COMPARED: Dictionary[String, Array] = {
	"car_light.json": [450],
	"car_off.json": [450],
	"car_strong.json": [450],
	"drift_slow.json": [20, 20, 20, 20],
	"last_call.json": [20, 20],
	"pack8.json": [110, 110, 770, 180, 100, 100, 100, 100],
	"pack8_settings.json": [20, 20, 80, 70, 20, 20, 20, 20],
	"solo.json": [1384],
}


func test_every_trace_is_cut_where_its_marks_and_states_say() -> void:
	eq(RallyTrace.names().size(), COMPARED.size(), "traces found")
	for file in RallyTrace.names():
		var got := Cut.last_steps(RallyTrace.new(file))
		eq(Array(got), COMPARED.get(file, []), file + " steps compared per car")


func test_the_items_and_the_rabbit_start_as_recorded() -> void:
	for file in RallyTrace.names():
		var trace := RallyTrace.new(file)
		var world := Replay.new(trace, 0).world
		near(world.rabbit.first_start_s, trace.rabbit_first_start(), TOLERANCE, file + " first crossing")
		var want := trace.item_positions()
		eq(world.positions.size(), want.size(), file + " items")
		for i in mini(want.size(), world.positions.size()):
			near(world.positions[i].x, want[i].x, TOLERANCE, "%s item %d x" % [file, i])
			near(world.positions[i].y, want[i].y, TOLERANCE, "%s item %d y" % [file, i])


func test_every_car_races_like_the_recorded_race() -> void:
	eq(RallyTrace.names().size(), COMPARED.size(), "traces found")
	for file in RallyTrace.names():
		var trace := RallyTrace.new(file)
		var last := Cut.last_steps(trace)
		for i in last.size():
			var faults := _replay(trace, i, last[i])
			var first := "none" if faults.is_empty() else faults[0]
			check(faults.is_empty(), "%s %s: %d wrong, first %s" % [file, trace.seats()[i], faults.size(), first])


func _replay(trace: RallyTrace, index: int, last: int) -> Array[String]:
	var faults: Array[String] = []
	var replay := Replay.new(trace, index)
	var seat: String = trace.seats()[index]
	var states := trace.states()
	var next := 0
	for step in last + 1:
		if step > 0:
			var got := replay.step(step)
			var want := trace.events_of(seat, step)
			if got != want:
				faults.append("step %d events: got %s, want %s" % [step, got, want])
			var want_marks := trace.marks_of(seat, step, ITEM_MARKS)
			if replay.marks != want_marks:
				faults.append("step %d marks: got %s, want %s" % [step, replay.marks, want_marks])
		if next < states.size() and roundi(states[next]["step"]) == step:
			_compare(trace, replay, states[next]["cars"][index], faults)
			next += 1
	return faults


func _compare(trace: RallyTrace, replay: Replay, row: Array, faults: Array[String]) -> void:
	var car := replay.car
	var got: Dictionary[String, float] = {
		"x": car.x, "y": car.y, "heading": car.heading, "speed": car.speed,
		"distance": car.race_distance(loop_a()), "lap": car.laps_completed,
		"driftDir": Steer.sign_of(car.drift_direction()), "driftSeconds": car.drift_seconds(),
		"driftTier": car.drift_tier(), "boostRemaining": car.boost_remaining,
		"bolts": car.bolts, "boltsThisLap": car.bolts_this_lap, "shield": float(car.has_shield),
		"slowFactor": replay.items.slow_factor(), "slowRemaining": replay.items.slow_remaining(),
		"finished": float(car.finished),
	}
	for field: String in got:
		var want := float(row[trace.column(field)])
		if not absf(got[field] - want) <= TOLERANCE:
			faults.append("%s: got %s, want %s (recorded x %s)" % [field, got[field], want, row[0]])
	var taken: Array[int] = []
	for item: float in row[trace.column("taken")]:
		taken.append(roundi(item))
	if replay.items.taken_items() != taken:
		faults.append("taken: got %s, want %s (recorded x %s)" % [replay.items.taken_items(), taken, row[0]])
