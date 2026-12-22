## Times each sim step of a recorded race. A new race (a new sim from the same recording) starts when one ends.
extends RefCounted

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const TraceRun := preload("res://tests/rally/rally_trace_run.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const Probe := preload("res://tests/rally/step_split_probe.gd")
const TimedTrack := preload("res://tests/rally/timed_track.gd")

## Races started by the last measure() call.
var races := 0
## The sim of the last split() call.
var last_sim: RallySim = null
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


## Where the time of `steps` steps goes, in microseconds: step (all of it), nearest (the nearest-point search,
## wherever it is called from), contacts, items and ranking (both without the search) and rest.
func split(steps: int) -> Dictionary[String, float]:
	var total := 0
	var probes: Array[Probe] = []
	var step := 0
	for i in steps:
		if probes.is_empty() or last_sim.race_over():
			probes.append(_probe())
			last_sim = probes.back()
			step = 0
		step += 1
		var sim: Probe = probes.back()
		var inputs := _inputs(sim, step)
		var started := Time.get_ticks_usec()
		sim.step(_trace.dt(), inputs)
		total += Time.get_ticks_usec() - started
	var out: Dictionary[String, float] = {"step": float(total), "nearest": 0.0, "contacts": 0.0, "items": 0.0,
		"ranking": 0.0}
	for sim in probes:
		out["nearest"] += sim.nearest_usec()
		out["contacts"] += sim.contacts_usec
		out["items"] += sim.items_usec()
		out["ranking"] += sim.ranking_usec
	out["rest"] = out["step"] - out["nearest"] - out["contacts"] - out["items"] - out["ranking"]
	return out


# A new race of the recording on its own timed track, so the track's clock is this race's alone.
func _probe() -> Probe:
	var slots: Array[RallySlot] = []
	for seat: String in _trace.seats():
		slots.append(RallySlot.new(seat))
	var draws := _trace.draws()
	var track := TimedTrack.new()
	var probe := Probe.new(track, slots, TraceRun.new(_trace).sim.settings,
			func() -> float: return draws[0])
	# Building the race searches too, outside any step.
	track.nearest_usec = 0
	return probe


# The recorded steering of every seat at this step; a seat dropped at this step is marked first.
func _inputs(sim: RallySim, step: int) -> Dictionary[String, Steer.Kind]:
	var inputs: Dictionary[String, Steer.Kind] = {}
	for seat: String in _trace.seats():
		if _trace.dropped_at(seat) == step:
			sim.mark_dropped(seat)
		inputs[seat] = _trace.steer(seat, step) as Steer.Kind
	return inputs
