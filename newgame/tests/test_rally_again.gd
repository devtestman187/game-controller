## What must be as new when it comes round again: the track for a second race (by_id hands out one object for the
## whole run of the app) and a taken bolt for the next lap.
extends "res://tests/rally/rally_car_case.gd"

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")

const SEATS: Array[String] = ["a", "b", "c", "d"]
## 20 s of racing: more than one pass of the items by every car.
const RACE_STEPS := 1200
const BOLT_AT_TILES := 5.0
## Short, so that a car put on an item is still on it after its own step.
const SHORT_S := 0.001
const HALF_S := 0.5


func _half_draw() -> Callable:
	return func() -> float: return 0.5


func _sim(track: RallyTrack, ids: Array[String], rules: RallySettings) -> RallySim:
	var slots: Array[RallySlot] = []
	for id in ids:
		slots.append(RallySlot.new(id))
	return RallySim.new(track, slots, rules, _half_draw())


func _new_loop_a() -> RallyTrack:
	var track := RallyTrack.new("loop_a", Data.loop_a_waypoints(), Data.loop_a_items(), Data.loop_a_corners(),
			Data.LOOP_A_RABBIT_PROGRESS_TILES)
	track.ramps = Data.loop_a_ramps()
	return track


# Every car's state after every step and every event, with the cars held on the road by the strong help.
func _raced(track: RallyTrack) -> Array:
	var rules := RallySettings.new()
	rules.ramps = true
	rules.help = SteeringHelp.Help.STRONG
	var sim := _sim(track, SEATS, rules)
	var told: Array = []
	for i in RACE_STEPS:
		for event in sim.step(DT, {}):
			told.append([event.id, event.kind])
		for car: RallyCar in sim.cars.values():
			told.append([car.x, car.y, car.heading, car.speed, car.laps_completed, car.bolts, car.has_shield])
	told.append(sim.place_order())
	return told


func test_a_second_race_on_the_same_track_object_is_the_race_of_a_fresh_one() -> void:
	var used := _new_loop_a()
	var first := _raced(used)
	var second := _raced(used)
	var fresh := _raced(_new_loop_a())
	# Cars that stood still or took nothing would be alike on any track.
	var bolts: int = fresh[fresh.size() - 2][5]
	check(bolts > 0, "the last car took no bolt")
	eq(second.size(), fresh.size(), "steps and events told")
	check(second == fresh, "the second race differs from the race on a fresh track")
	check(first == fresh, "the first race differs from the race on a fresh track")


func test_a_bolt_taken_in_the_first_lap_is_there_again_in_the_second() -> void:
	var track := RallyTrack.new("one_bolt", Data.loop_a_waypoints(), [ItemSpec.new(ItemSpec.Kind.BOLT, BOLT_AT_TILES)],
			[], 0.0)
	var rules := RallySettings.new()
	rules.help = SteeringHelp.Help.OFF
	var sim := _sim(track, ["a"] as Array[String], rules)
	var car := sim.cars["a"]
	_visit(sim, car, BOLT_AT_TILES)
	eq(car.bolts, 1, "taken in lap 1")
	_visit(sim, car, BOLT_AT_TILES)
	eq(car.bolts, 1, "gone for the rest of lap 1")
	# Quarter by quarter to just past the line.
	for share: float in [0.25, 0.5, 0.75, 1.02]:
		_put(car, track, fposmod(share, 1.0) * track.length())
		sim.step(HALF_S, {})
	eq(car.laps_completed, 1, "in lap 2")
	_visit(sim, car, BOLT_AT_TILES)
	eq(car.bolts, 2, "there again in lap 2")


func _put(car: RallyCar, track: RallyTrack, progress: float) -> void:
	var p := track.point_at(progress)
	var t := track.tangent_at(progress)
	car.x = p.x
	car.y = p.y
	car.heading = atan2(t.y, t.x)


func _visit(sim: RallySim, car: RallyCar, progress: float) -> void:
	_put(car, sim.track, progress)
	sim.step(SHORT_S, {})
