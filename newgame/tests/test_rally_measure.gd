## The step timer: one sample for each step asked, and a second race started when the first one ends.
extends "res://tests/rally/rally_case.gd"

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const MeasureStep := preload("res://tests/rally/measure_step.gd")
const TraceRun := preload("res://tests/rally/rally_trace_run.gd")
const Steer := preload("res://scripts/rally/steer.gd")
## A small count: enough to show one sample per step without a slow run.
const SMALL_STEPS := 40
const RECORDED := "pack8.json"


func test_one_sample_for_each_step_asked() -> void:
	var times := MeasureStep.new(RallyTrace.new(RECORDED)).measure(SMALL_STEPS)
	eq(times.size(), SMALL_STEPS, "samples for %d steps" % SMALL_STEPS)


func test_the_split_has_five_parts_that_add_up_to_the_step() -> void:
	# 600 steps: the 90 of the countdown, then 17 s of racing, so every part has work.
	var parts := MeasureStep.new(RallyTrace.new(RECORDED)).split(600)
	for part: String in ["step", "nearest", "contacts", "items", "ranking"]:
		check(parts.get(part, 0.0) > 0.0, "%s took no time: %s" % [part, parts])
	check(parts.get("rest", -1.0) >= 0.0, "rest: %s" % parts)
	var sum := 0.0
	for part: String in ["nearest", "contacts", "items", "ranking", "rest"]:
		sum += parts.get(part, 0.0)
	near(sum, parts.get("step", -1.0), 0.001, "the parts add up to the step")


func test_the_split_clocks_change_nothing_in_the_race() -> void:
	var trace := RallyTrace.new(RECORDED)
	var measure := MeasureStep.new(trace)
	measure.split(600)
	var plain := TraceRun.new(trace).sim
	for step in range(1, 601):
		var inputs: Dictionary[String, Steer.Kind] = {}
		for seat: String in trace.seats():
			if trace.dropped_at(seat) == step:
				plain.mark_dropped(seat)
			inputs[seat] = trace.steer(seat, step) as Steer.Kind
		plain.step(trace.dt(), inputs)
	check(measure.last_sim != null, "no timed sim")
	if measure.last_sim == null:
		return
	for seat: String in trace.seats():
		eq(measure.last_sim.cars[seat].x, plain.cars[seat].x, seat + " x")
		eq(measure.last_sim.cars[seat].y, plain.cars[seat].y, seat + " y")
		eq(measure.last_sim.car_items[seat].taken_items(), plain.car_items[seat].taken_items(), seat + " taken")


func test_asking_past_one_race_starts_a_second_race() -> void:
	var trace := RallyTrace.new(RECORDED)
	var measure := MeasureStep.new(trace)
	# One race is the recorded length; five more steps must begin a second race.
	var steps := trace.steps() + 5
	var times := measure.measure(steps)
	eq(measure.races, 2, "races for %d steps" % steps)
	eq(times.size(), steps, "samples across the restart")
