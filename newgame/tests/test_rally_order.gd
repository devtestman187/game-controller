## A step needs the standings only for the back half, and in most steps nobody has passed anybody: then it is handed
## the list it had, with nothing ranked anew. The rules' own ranking() is the reference.
extends "res://tests/case.gd"

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const STEP_S := 1.0 / 60.0
## Half a minute after a countdown of a few seconds: the bunched start and many passes.
const STEPS := 35 * 60
const CARS := 5


## The rules, counting the full rankings built and keeping the back half a step drove with.
class CountingSim extends "res://scripts/rally/rally_sim.gd":
	var ranked := 0
	var handed: Array[String] = []

	func ranking() -> Array[RallyPlace]:
		ranked += 1
		return super()

	# Private, but the only place that shows what the step took the back half to be.
	func _drive(dt: float, inputs: Dictionary[String, Steer.Kind], running: Array[RallyCar],
			back: Array[String]) -> Dictionary[String, Array]:
		handed = back.duplicate()
		return super(dt, inputs, running, back)


func _sim() -> CountingSim:
	var rules := RallySettings.new()
	rules.ramps = true
	rules.countdown = true
	rules.laps = 100
	var slots: Array[RallySlot] = []
	for i in CARS:
		slots.append(RallySlot.new("p%d" % i, RallySlot.Kind.PHONE))
	return CountingSim.new(RallyTrack.by_id("loop_b"), slots, rules, RallySim.seeded_draw(1))


# Of five places the back half is the fourth and fifth: places ceil(5/2)+1 = 4 to 5.
func test_a_driven_race_s_steps_have_the_rules_back_half_and_sort_only_at_a_change() -> void:
	var sim := _sim()
	var drivers: Dictionary[String, RallyDriver] = {}
	for i in CARS:
		drivers["p%d" % i] = RallyDriver.new("p%d" % i, 0.8, i)
	var last: Array[String] = []
	var changes := 0
	var wrong := 0
	var in_steps := 0
	for step in STEPS:
		var inputs: Dictionary[String, Steer.Kind] = {}
		for id: String in drivers:
			inputs[id] = drivers[id].steer(sim)
		var racing := sim.phase == RallySim.Phase.RACING
		var want: Array[String] = []
		for place in sim.ranking():
			want.append(place.id)
		var before := sim.ranked
		sim.step(STEP_S, inputs)
		in_steps += sim.ranked - before
		if not racing:
			continue
		wrong += 0 if sim.handed == want.slice(3) else 1
		changes += 0 if want == last else 1
		last = want
	eq(wrong, 0, "steps with another back half than the rules'")
	check(changes > 3, "the order changed %d times" % changes)
	eq(in_steps, 0, "full rankings built by the steps")
	# The counter is the only sight of a sort.
	eq(sim._order.sorts, changes, "sorts: one for each new order, the first included")


func test_while_nobody_passes_the_back_half_is_the_one_kept_list() -> void:
	var sim := _sim()
	var first := sim.back_half_ids()
	eq(first, ["p3", "p4"] as Array[String], "the grid's last two")
	check(is_same(first, sim.back_half_ids()), "no new list at the second ask")
	sim.cars["p4"].bolts = 1
	sim.finish_ticks["p4"] = 7
	eq(sim.back_half_ids(), ["p2", "p3"] as Array[String], "after p4 came first")
