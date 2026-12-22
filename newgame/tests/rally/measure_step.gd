## Times each sim step of a recorded race. A new race (a new sim from the same recording) starts when one ends.
extends RefCounted

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const TraceRun := preload("res://tests/rally/rally_trace_run.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const Steer := preload("res://scripts/rally/steer.gd")

## Races started by the last measure() call.
var races := 0
var _trace: RallyTrace


func _init(trace: RallyTrace) -> void:
	_trace = trace


## One step time in microseconds for each step asked. Only the sim's step call is inside the clock.
func measure(steps: int) -> Array[float]:
	var times: Array[float] = []
	races = 0
	var sim: RallySim = null
	var step := 0
	while times.size() < steps:
		if sim == null or sim.race_over():
			sim = TraceRun.new(_trace).sim
			races += 1
			step = 0
		step += 1
		var inputs := _inputs(sim, step)
		var started := Time.get_ticks_usec()
		sim.step(_trace.dt(), inputs)
		times.append(float(Time.get_ticks_usec() - started))
	return times


# The recorded steering of every seat at this step; a seat dropped at this step is marked first.
func _inputs(sim: RallySim, step: int) -> Dictionary[String, Steer.Kind]:
	var inputs: Dictionary[String, Steer.Kind] = {}
	for seat: String in _trace.seats():
		if _trace.dropped_at(seat) == step:
			sim.mark_dropped(seat)
		inputs[seat] = _trace.steer(seat, step) as Steer.Kind
	return inputs
