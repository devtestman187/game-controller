## The computer drivers of a race on screen keep lines of their own and go round each other: they clump at most half as
## much as before and drive hardly slower.
extends "res://tests/case.gd"

const Crowding := preload("res://tests/rally/driver_crowding.gd")
const Line := preload("res://scripts/rally/rally_driver_line.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")

## Today's numbers, recorded with this measure before any driver changed (commit c7b386740): the share of the first lap
## with two bodies touching, and the mean lap of a car alone in seconds.
const TODAY_SHARE: Dictionary[String, float] = {"loop_a": 0.1720, "loop_b": 0.0866}
const TODAY_LAP_S: Dictionary[String, float] = {"loop_a": 10.9179, "loop_b": 15.7462}
const SHARE_OF_TODAY := 0.5
const SLOWER_AT_MOST := 1.03


func test_loop_a_cars_touch_at_most_half_as_much_as_before() -> void:
	_check_share("loop_a")


func test_loop_b_cars_touch_at_most_half_as_much_as_before() -> void:
	_check_share("loop_b")


func test_a_driver_alone_laps_at_most_3_percent_slower_than_before() -> void:
	for track_id: String in TODAY_LAP_S:
		var lap_s := Crowding.solo_lap_s(track_id)
		var most_s := TODAY_LAP_S[track_id] * SLOWER_AT_MOST
		check(lap_s > 0.0 and lap_s <= most_s, "%s lap %.4f s, at most %.4f" % [track_id, lap_s, most_s])


## Seeds 30, 31 and 32 are neighbors: left (-0.45), middle (0) and right (+0.45), each within 0.1 of it.
func test_neighbor_seats_keep_left_middle_and_right_lines_after_the_start() -> void:
	var sim := _sim(true)
	var car: RallyCar = sim.cars["c0"]
	for i in 3:
		var line := Line.new(30 + i)
		_put(sim, "c0", 8.0, 0.2)
		_near(line.home(sim, car), 0.2, 0.01, "seed %d holds its start lane" % (30 + i))
		# Past the 5 tiles of the start.
		_put(sim, "c0", 14.0, 0.2)
		_near(line.home(sim, car), -0.45 + 0.45 * i, 0.101, "seed %d's own line" % (30 + i))


## The car ahead is 0.6 tiles on; a body and a little air is 0.45 to its side.
func test_a_driver_goes_round_a_car_close_ahead_on_the_side_it_is_on() -> void:
	var sim := _sim(true)
	var car: RallyCar = sim.cars["c0"]
	_put(sim, "c0", 8.0, 0.0)
	_put(sim, "c1", 8.6, 0.0)
	_near(Line.new(1).around(sim, car, 8.0, 0.0), 0.45, 0.01, "past a car in the middle")
	_put(sim, "c1", 8.6, 0.3)
	_near(Line.new(1).around(sim, car, 8.0, 0.0), -0.15, 0.01, "past a car right of it: 0.3 - 0.45")


func test_a_car_far_ahead_or_well_to_the_side_changes_nothing() -> void:
	var sim := _sim(true)
	var car: RallyCar = sim.cars["c0"]
	_put(sim, "c0", 8.0, 0.0)
	_put(sim, "c1", 11.0, 0.0)
	_near(Line.new(1).around(sim, car, 8.0, 0.0), 0.0, 0.001, "3 tiles ahead")
	_put(sim, "c1", 8.6, 0.5)
	_near(Line.new(1).around(sim, car, 8.0, 0.0), 0.0, 0.001, "0.5 to the side")


func test_with_the_setting_off_the_driver_aims_as_today() -> void:
	var sim := _sim(false)
	var car: RallyCar = sim.cars["c0"]
	_put(sim, "c0", 8.0, 0.2)
	_put(sim, "c1", 8.6, 0.0)
	_near(Line.new(30).home(sim, car), 0.0, 0.0, "the middle")
	_near(Line.new(30).around(sim, car, 8.0, 0.0), 0.0, 0.0, "through the car ahead")


func _sim(lines: bool) -> RallySim:
	var rules := RallySettings.new()
	rules.driver_lines = lines
	var slots: Array[RallySlot] = []
	for id: String in ["c0", "c1"]:
		slots.append(RallySlot.new(id, RallySlot.Kind.CPU))
	return RallySim.new(RallyTrack.by_id("loop_a"), slots, rules, RallySim.seeded_draw(1))


func _put(sim: RallySim, id: String, progress: float, lateral: float) -> void:
	var at := sim.track.point_beside(progress, lateral)
	var car: RallyCar = sim.cars[id]
	car.x = at.x
	car.y = at.y


func _near(got: float, want: float, within: float, what: String) -> void:
	check(absf(got - want) <= within, "%s: got %.4f, want %.4f" % [what, got, want])


func _check_share(track_id: String) -> void:
	var share := Crowding.overlap_share(track_id)
	var most := TODAY_SHARE[track_id] * SHARE_OF_TODAY
	print("%s overlap share %.4f, today %.4f" % [track_id, share, TODAY_SHARE[track_id]])
	check(share <= most, "%s share %.4f, at most %.4f" % [track_id, share, most])
