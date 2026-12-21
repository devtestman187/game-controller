## The rabbit's schedule and hit, with the cases of today's rally_items_test.dart.
extends "res://tests/rally/rally_items_case.gd"

## The first draw of round 0, as recorded; its crossing starts at 1.5 + 0.46432120430577384 * 12 = 7.071854451669286 s.
const ROUND_0_DRAW := 0.46432120430577384


func test_the_first_crossing_follows_the_draw() -> void:
	var rabbit: RallyRabbit = RallyRabbit.from_draw(ROUND_0_DRAW)
	near(rabbit.first_start_s, 7.071854451669286, NEAR, "first start")
	near(rabbit.start_of(1), 19.071854451669286, NEAR, "one period later")


func test_crossings_are_active_for_0_8_s_every_12_s() -> void:
	var rabbit := RallyRabbit.new(5.0)
	eq([rabbit.start_of(0), rabbit.start_of(1), rabbit.start_of(2)], [5.0, 17.0, 29.0], "starts")
	for row: Array in [[4.99, -1], [5.0, 0], [5.79, 0], [5.81, -1], [17.1, 1], [29.0, 2]]:
		var time: float = row[0]
		var want: int = row[1]
		eq(rabbit.active_index_at(time), want, "crossing at %s" % time)
		eq(rabbit.active_at(time), want >= 0, "active at %s" % time)


func test_the_warning_starts_1_5_s_before_each_crossing() -> void:
	var rabbit := RallyRabbit.new(5.0)
	for row: Array in [[3.49, false], [3.5, true], [4.99, true], [5.0, false], [15.5, true], [15.49, false]]:
		var time: float = row[0]
		var want: bool = row[1]
		eq(rabbit.warning_at(time), want, "warning at %s" % time)
	near(rabbit.warning_remaining_at(4.0), 1.0, NEAR, "seconds left")
	near(rabbit.warning_remaining_at(3.0), 0.0, NEAR, "no warning")


func test_a_seeded_generator_repeats_the_crossing() -> void:
	var one := RandomNumberGenerator.new()
	var two := RandomNumberGenerator.new()
	one.seed = 7
	two.seed = 7
	var first: RallyRabbit = RallyRabbit.from_rng(one)
	var second: RallyRabbit = RallyRabbit.from_rng(two)
	eq(first.first_start_s, second.first_start_s, "same seed")
	check(first.first_start_s >= 1.5 and first.first_start_s <= 13.5,
			"first start: got %s, want 1.5 to 13.5" % first.first_start_s)


## A car on a track with no items, `offset` tiles along from the rabbit's spot, updated once at `time`.
func _hit(offset: float, time: float, size := 1.0, shield := false) -> RallyCarItems:
	var track := track_with([])
	var car := new_car()
	car.has_shield = shield
	var items := RallyCarItems.new(car, RallyItems.new(track, RallyRabbit.new(5.0), size))
	put(car, track, RABBIT_AT + offset)
	items.update(VISIT_DT, time, false)
	return items


func test_the_rabbit_slows_a_car_by_25_percent_for_0_6_s() -> void:
	var items := _hit(0.0, 5.0)
	near(items.car.speed_scale, 0.75, NEAR, "scale")
	near(items.slow_remaining(), 0.6, NEAR, "time left")


func test_a_shield_absorbs_the_rabbit() -> void:
	var items := _hit(0.0, 5.0, 1.0, true)
	near(items.car.speed_scale, 1.0, NEAR, "scale")
	eq(items.car.has_shield, false, "shield")


func test_the_hit_length_scales_with_the_car_size() -> void:
	# Half-length 0.4 * size tiles each way; offsets past the line's end wrap round the loop.
	for row: Array in [[0.5, 0.3, 1.0], [0.5, 0.1, 0.75], [1.0, 0.3, 0.75], [1.0, -0.3, 0.75], [1.0, 0.5, 1.0],
			[1.0, -0.5, 1.0]]:
		var size: float = row[0]
		var offset: float = row[1]
		var want: float = row[2]
		near(_hit(offset, 5.0, size).car.speed_scale, want, NEAR, "size %s offset %s" % [size, offset])


func test_one_crossing_hits_a_car_only_once() -> void:
	var track := track_with([])
	var car := new_car()
	var items := RallyCarItems.new(car, RallyItems.new(track, RallyRabbit.new(5.0)))
	put(car, track, RABBIT_AT)
	items.update(VISIT_DT, 5.0, false)
	items.update(VISIT_DT, 5.01, false)
	near(items.slow_remaining(), 0.59, NEAR, "not renewed in the same crossing")
	items.update(VISIT_DT, 17.0, false)
	near(items.slow_remaining(), 0.6, NEAR, "the next crossing hits again")
