## The step timer: one sample for each racing step asked, a second race started when the first one ends, parts that
## add up to the step, and clocks that change nothing in the race.
extends "res://tests/rally/rally_case.gd"

const MeasureStep := preload("res://tests/rally/measure_step.gd")
const Probe := preload("res://tests/rally/step_split_probe.gd")
## A small count: enough to show one sample per step without a slow run.
const SMALL_STEPS := 40
## 15 s of racing: the cars have met each other and the edges by then.
const RACE_STEPS := 900


func test_one_sample_for_each_step_asked() -> void:
	var measure := MeasureStep.new(4)
	eq(measure.measure(SMALL_STEPS).size(), SMALL_STEPS, "samples for %d steps" % SMALL_STEPS)
	eq(measure.driver_times.size(), SMALL_STEPS, "driver samples")
	eq(measure.last_sim.cars.size(), 4, "cars")


func test_the_split_has_parts_that_add_up_to_the_step() -> void:
	var parts := MeasureStep.new(8).split(RACE_STEPS)
	for part: String in ["step", "drivers", "contact", "edges", "ranking", "drive", "takeoff", "items"]:
		check(parts.get(part, 0.0) > 0.0, "%s took no time: %s" % [part, parts])
	check(parts.get("rest", -1.0) >= 0.0, "rest: %s" % parts)
	var sum := 0.0
	for part: String in ["contact", "edges", "ranking", "drive", "takeoff", "items", "rest"]:
		sum += parts.get(part, 0.0)
	near(sum, parts.get("step", -1.0), 0.001, "the parts add up to the step")


func test_the_split_clocks_change_nothing_in_the_race() -> void:
	var plain := MeasureStep.new(8)
	plain.measure(RACE_STEPS)
	var probed := MeasureStep.new(8)
	probed.split(RACE_STEPS)
	check(probed.last_sim is Probe, "no timed sim")
	for seat: String in plain.last_sim.cars:
		eq(probed.last_sim.cars[seat].x, plain.last_sim.cars[seat].x, seat + " x")
		eq(probed.last_sim.cars[seat].y, plain.last_sim.cars[seat].y, seat + " y")
		eq(probed.last_sim.car_items[seat].taken_items(), plain.last_sim.car_items[seat].taken_items(), seat + " taken")


func test_asking_past_one_race_starts_a_second_race() -> void:
	# A race of 30 racing steps; five more must begin a second one.
	var measure := MeasureStep.new(4, 30)
	var times := measure.measure(35)
	eq(measure.races, 2, "races for 35 steps")
	eq(times.size(), 35, "samples across the restart")
