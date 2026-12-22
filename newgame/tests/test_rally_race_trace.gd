## Every recorded Dart race, run whole by the ported sim: every recorded state (all car fields, places, clocks and
## phase), every step's events and marks, and how the race ended.
extends "res://tests/rally/rally_case.gd"

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const TraceRun := preload("res://tests/rally/rally_trace_run.gd")
## The states each trace records, counted from the files apart from this code; a change means a trace changed.
const STATES: Dictionary[String, int] = {
	"car_light.json": 451,
	"car_off.json": 451,
	"car_off_hits.json": 601,
	"car_strong.json": 451,
	"car_strong_hits.json": 601,
	"drift_slow.json": 173,
	"last_call.json": 127,
	"last_call_drop.json": 127,
	"pack8.json": 263,
	"pack8_settings.json": 122,
	"solo.json": 140,
}


func test_every_recorded_race_replays_whole() -> void:
	eq(RallyTrace.names().size(), STATES.size(), "traces found")
	for file in RallyTrace.names():
		var run := TraceRun.new(RallyTrace.new(file))
		run.run()
		var first := "none" if run.faults.is_empty() else run.faults[0]
		check(run.faults.is_empty(), "%s: %d wrong, first %s" % [file, run.faults.size(), first])
		eq(run.states_compared, STATES.get(file, 0), file + " states compared")
		print("TRACE %s: %d states compared" % [file, run.states_compared])


func test_the_items_and_the_rabbit_start_as_recorded() -> void:
	eq(RallyTrace.names().size(), STATES.size(), "traces found")
	for file in RallyTrace.names():
		var trace := RallyTrace.new(file)
		var world := TraceRun.new(trace).sim.world
		if world == null:
			check(false, file + ": no items")
			continue
		near(world.rabbit.first_start_s, trace.rabbit_first_start(), TraceRun.TOLERANCE, file + " first crossing")
		var want := trace.item_positions()
		eq(world.positions.size(), want.size(), file + " items")
		for i in mini(want.size(), world.positions.size()):
			near(world.positions[i].x, want[i].x, TraceRun.TOLERANCE, "%s item %d x" % [file, i])
			near(world.positions[i].y, want[i].y, TraceRun.TOLERANCE, "%s item %d y" % [file, i])
