## The race rules: grid, countdown, finish, last call, hard stop, drops and places. Cases are those of today's
## rally_sim_test.dart, rally_race_test.dart and rally_all_finished_test.dart. Where the Dart tests steer with a bot,
## cars here are put along the road, so every tick is known by hand.
extends "res://tests/rally/rally_car_case.gd"

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RallyPlace := preload("res://scripts/rally/rally_place.gd")
const DriftTiming := preload("res://scripts/rally/drift_timing.gd")

## Long steps, exact in binary, so that the clocks add up with no rounding.
const HALF_S := 0.5


func _sim(ids: Array[String], rules: RallySettings = null) -> RallySim:
	var slots: Array[RallySlot] = []
	for id in ids:
		slots.append(RallySlot.new(id))
	return RallySim.new(loop_a(), slots, RallySettings.new() if rules == null else rules, _half_draw())


func _half_draw() -> Callable:
	return func() -> float: return 0.5


func _one_lap() -> RallySettings:
	var rules := RallySettings.new()
	rules.laps = 1
	rules.help = SteeringHelp.Help.OFF
	return rules


func _car(sim: RallySim, id: String) -> RallyCar:
	return sim.cars.get(id, new_car())


func _put(car: RallyCar, progress: float) -> void:
	var p := loop_a().point_at(progress)
	var t := loop_a().tangent_at(progress)
	car.x = p.x
	car.y = p.y
	car.heading = atan2(t.y, t.x)


# Four steps, each a little over a quarter lap on: the car crosses the line on the fourth.
func _finish(sim: RallySim, id: String) -> void:
	for share: float in [0.25, 0.5, 0.75, 1.02]:
		_put(_car(sim, id), fposmod(share, 1.0) * loop_a().length())
		sim.step(HALF_S, {})


func _steps(sim: RallySim, count: int, dt := HALF_S) -> void:
	for i in count:
		sim.step(dt, {})


func _places(places: Array[RallyPlace]) -> Array:
	var out := []
	for p in places:
		out.append([p.id, p.place])
	return out


func test_cars_wait_behind_the_line_in_two_lanes_in_slot_order() -> void:
	var sim := _sim(["a", "b", "c"])
	eq(sim.cars.keys(), ["a", "b", "c"], "seats")
	# The start line is at (1.7, 3.7), pointing up: rows 0.5 and 1.3 behind it, lanes 0.4 either side.
	for want: Array in [["a", 1.3, 4.2], ["b", 2.1, 4.2], ["c", 1.3, 5.0]]:
		var id: String = want[0]
		near(_car(sim, id).x, want[1], 1e-3, id + " x")
		near(_car(sim, id).y, want[2], 1e-3, id + " y")
		near(_car(sim, id).heading, -PI / 2.0, 1e-9, id + " heading")


func test_the_speed_and_drift_settings_reach_the_cars() -> void:
	var rules := RallySettings.new()
	rules.speed = 2.0
	rules.drift = DriftTiming.Timing.QUICK
	var sim := _sim(["a"], rules)
	near(_car(sim, "a").speed, 2.8, 1e-9, "twice 1.4")
	sim.step(HALF_S, {})
	eq(_car(sim, "a").drift_timing, DriftTiming.Timing.QUICK, "drift timing")


func test_a_seat_with_no_input_drives_straight() -> void:
	var sim := _sim(["a", "b"])
	for i in 12:
		sim.step(1.0 / 60.0, {"b": Steer.Kind.RIGHT})
	near(sim.time_s, 0.2, 1e-9, "time")
	# 0.2 s at 1.4 tiles a second.
	near(_car(sim, "a").y, 4.2 - 0.28, 1e-3, "a y")
	check(_car(sim, "b").heading > -PI / 2.0, "b turned right")


func test_the_countdown_holds_the_cars_for_3_s() -> void:
	var rules := RallySettings.new()
	rules.countdown = true
	var sim := _sim(["a"], rules)
	var y := _car(sim, "a").y
	for i in 29:
		sim.step(0.1, {"a": Steer.Kind.RIGHT})
	eq(sim.phase, RallySim.Phase.COUNTDOWN, "after 2.9 s")
	near(sim.countdown_remaining_s(), 0.1, 1e-9, "left")
	eq(_car(sim, "a").y, y, "frozen")
	sim.step(0.1, {})
	eq(sim.phase, RallySim.Phase.RACING, "after 3 s")
	eq(sim.countdown_remaining_s(), 0.0, "none left")
	eq(sim.tick, 30, "countdown steps are ticks")
	eq(sim.race_time_s, 0.0, "racing time")


func test_a_finished_car_is_timed_and_stays_put() -> void:
	var sim := _sim(["a", "b"], _one_lap())
	_finish(sim, "a")
	eq(sim.finish_ticks, {"a": 4} as Dictionary[String, int], "finish tick")
	near(sim.finish_times_s.get("a", -1.0), 2.0, 1e-9, "finish time")
	var x := _car(sim, "a").x
	sim.step(HALF_S, {"a": Steer.Kind.LEFT})
	eq(_car(sim, "a").x, x, "frozen")


func test_the_first_finish_starts_a_20_s_last_call() -> void:
	var sim := _sim(["a", "b"], _one_lap())
	eq(sim.last_call_remaining_s(), 0.0, "before")
	_finish(sim, "a")
	eq(sim.last_call_remaining_s(), 20.0, "at the finish")
	# 20 s is 40 half-second steps.
	_steps(sim, 39)
	near(sim.last_call_remaining_s(), 0.5, 1e-9, "one step left")
	eq(sim.race_over(), false, "still racing")
	_steps(sim, 1)
	eq(sim.race_over(), true, "over")
	eq(sim.tick, 44, "tick 4 plus 40")
	eq(sim.last_call_remaining_s(), 0.0, "ended")
	eq(_places(sim.ranking()), [["a", 1], ["b", 2]], "finisher first")


func test_the_race_ends_on_the_tick_the_last_car_finishes() -> void:
	var sim := _sim(["a", "b"], _one_lap())
	_finish(sim, "a")
	eq(sim.race_over(), false, "one car still racing")
	_finish(sim, "b")
	eq(sim.race_over(), true, "all finished")
	eq(sim.tick, 8, "ticks")
	eq(sim.last_call_remaining_s(), 0.0, "no last call left")


func test_a_race_with_no_cars_does_not_end_at_once() -> void:
	var sim := _sim([])
	sim.step(HALF_S, {})
	eq(sim.tick, 1, "stepped")
	eq(sim.race_over(), false, "not over")


func test_the_hard_stop_is_150_s_of_racing_after_the_countdown() -> void:
	var rules := RallySettings.new()
	rules.countdown = true
	rules.help = SteeringHelp.Help.OFF
	var sim := _sim(["a"], rules)
	# 6 countdown steps, then 300 racing steps less one.
	_steps(sim, 305)
	eq(sim.race_over(), false, "at 149.5 s")
	_steps(sim, 1)
	eq(sim.race_over(), true, "at 150 s")
	near(sim.race_time_s, 150.0, 1e-9, "racing time")
	near(sim.time_s, 153.0, 1e-9, "time")


func test_the_timer_scale_stretches_the_hard_stop() -> void:
	var rules := RallySettings.new()
	rules.timer_scale = 1.5
	rules.help = SteeringHelp.Help.OFF
	var sim := _sim(["a"], rules)
	_steps(sim, 449)
	eq(sim.race_over(), false, "at 224.5 s")
	_steps(sim, 1)
	eq(sim.race_over(), true, "at 225 s")


func test_nothing_moves_after_the_end() -> void:
	var sim := _sim(["a", "b"], _one_lap())
	_finish(sim, "a")
	_finish(sim, "b")
	var t := sim.time_s
	eq(sim.step(HALF_S, {}).size(), 0, "no events")
	eq(sim.time_s, t, "time")
	eq(sim.tick, 8, "tick")


func test_a_dropped_car_drives_unsteered_under_strong_help() -> void:
	var sim := _sim(["a", "b"])
	sim.mark_dropped("a")
	eq([sim.is_dropped("a"), sim.is_dropped("b")], [true, false], "who dropped")
	var strong := RallySettings.new()
	strong.help = SteeringHelp.Help.STRONG
	var unsteered := _sim(["a", "b"], strong)
	for i in 12:
		sim.step(1.0 / 60.0, {"a": Steer.Kind.LEFT, "b": Steer.Kind.LEFT})
		unsteered.step(1.0 / 60.0, {})
	eq(_car(sim, "a").heading, _car(unsteered, "a").heading, "a as if unsteered")
	# Strong help eases the car toward the road, which leans a little left of straight up here; Light would not.
	check(_car(sim, "a").heading < -PI / 2.0, "a follows the road")
	check(_car(sim, "b").heading < -PI / 2.0 - 0.1, "b turned left")


func test_a_computer_car_takes_a_place_but_is_not_listed() -> void:
	var slots: Array[RallySlot] = [
		RallySlot.new("a"), RallySlot.new("b", RallySlot.Kind.CPU), RallySlot.new("c"),
	]
	var sim := RallySim.new(loop_a(), slots, RallySettings.new(), _half_draw())
	_put(_car(sim, "b"), 5.0)
	eq(_places(sim.human_places()), [["a", 2], ["c", 3]], "humans")
	eq(sim.place_order(), ["b", "a", "c"] as Array[String], "order")


func test_the_back_half_charges_drift_faster() -> void:
	var sim := _sim(["a", "b"])
	_put(_car(sim, "b"), 5.0)
	eq(sim.back_half_ids(), ["a"] as Array[String], "back half")
	sim.step(HALF_S, {})
	eq(_car(sim, "a").drift_charge_factor, 1.25, "behind")
	eq(_car(sim, "b").drift_charge_factor, 1.0, "in front")


func test_items_use_the_back_half_as_it_was_before_the_cars_moved() -> void:
	var sim := _sim(["a", "b"])
	# The shield is at 14.1. a starts 0.05 behind b, 0.6 to the side: in reach only from the back half (0.8, not 0.4).
	var a := _car(sim, "a")
	_put(a, 14.0)
	var side := loop_a().point_beside(14.0, 0.6)
	a.x = side.x
	a.y = side.y
	_put(_car(sim, "b"), 14.05)
	# Boosted, a covers 0.21 tiles in 0.1 s against b's 0.14 and passes it within the step.
	a.grant_boost(1.0)
	sim.step(0.1, {})
	eq(sim.back_half_ids(), ["b"] as Array[String], "a passed b")
	eq(a.has_shield, true, "a was behind when the step began")


func test_the_seed_is_the_track_and_round_and_the_rabbit_takes_the_first_draw() -> void:
	var rules := RallySettings.new()
	rules.race_round = 1
	var sim := _sim(["a"], rules)
	# Recorded by the Dart race of loop_a, round 1.
	eq(sim.race_seed, 3727621506, "seed")
	# 1.5 s of warning plus half of the 12 s period.
	near(sim.world.rabbit.first_start_s if sim.world != null else 0.0, 7.5, 1e-9, "first crossing")


func test_a_seeded_draw_repeats_for_the_same_seed() -> void:
	var one := RallySim.seeded_draw(7)
	var two := RallySim.seeded_draw(7)
	var first: Array[float] = [one.call(), one.call()]
	var again: Array[float] = [two.call(), two.call()]
	eq(first, again, "same seed")
	check(first[0] != first[1], "draws move on: %s" % [first])
	check(first[0] >= 0.0 and first[0] <= 1.0, "in 0..1: %s" % first[0])
