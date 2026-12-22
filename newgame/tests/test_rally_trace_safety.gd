## The replay cannot pass over what it should compare: a seat without a car, a trace file with nothing in it, or a
## finish time that differs from the recording.
extends "res://tests/rally/rally_case.gd"

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const TraceRun := preload("res://tests/rally/rally_trace_run.gd")
const FIXTURES := "res://tests/fixtures/traces"


func _named(faults: Array[String], text: String) -> bool:
	return faults.any(func(fault: String) -> bool: return fault.contains(text))


func test_a_seat_without_a_car_is_a_fault() -> void:
	var trace := RallyTrace.new("pack8.json")
	var run := TraceRun.new(trace)
	run.sim.cars.erase("p2")
	run.sim.car_items.erase("p2")
	run._compare_state(0, trace.states()[0])
	check(_named(run.faults, "p2: no car"), "faults: %s" % [run.faults.slice(0, 3)])


func test_an_empty_trace_file_is_a_fault_with_its_name() -> void:
	var run := TraceRun.new(RallyTrace.new("empty.json", FIXTURES))
	run.run()
	check(_named(run.faults, "empty.json: no trace in the file"), "faults: %s" % [run.faults])


## last_call: p1 finishes on tick 656 of 1256 steps of 1/30 s with no countdown, so at 656 / 30 = 21.87 s.
func test_a_finish_time_unlike_the_recording_is_a_fault() -> void:
	var trace := RallyTrace.new("last_call.json")
	var run := TraceRun.new(trace)
	run.run()
	eq(run.faults, [] as Array[String], "the race as recorded")
	near(run.sim.finish_times_s.get("p1", -1.0), 656.0 / 30.0, 1e-6, "p1 time")
	run.sim.finish_times_s["p1"] = 23.0
	run._compare_end(trace.steps(), trace.states().size())
	check(_named(run.faults, "p1 finish time"), "faults: %s" % [run.faults])
