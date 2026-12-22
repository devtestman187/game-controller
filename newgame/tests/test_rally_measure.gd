## The step timer: one sample for each step asked, and a second race started when the first one ends.
extends "res://tests/rally/rally_case.gd"

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const MeasureStep := preload("res://tests/rally/measure_step.gd")
## A small count: enough to show one sample per step without a slow run.
const SMALL_STEPS := 40
const RECORDED := "pack8.json"


func test_one_sample_for_each_step_asked() -> void:
	var times := MeasureStep.new(RallyTrace.new(RECORDED)).measure(SMALL_STEPS)
	eq(times.size(), SMALL_STEPS, "samples for %d steps" % SMALL_STEPS)


func test_asking_past_one_race_starts_a_second_race() -> void:
	var trace := RallyTrace.new(RECORDED)
	var measure := MeasureStep.new(trace)
	# One race is the recorded length; five more steps must begin a second race.
	var steps := trace.steps() + 5
	var times := measure.measure(steps)
	eq(measure.races, 2, "races for %d steps" % steps)
	eq(times.size(), steps, "samples across the restart")
