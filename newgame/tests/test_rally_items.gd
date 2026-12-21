## Bolts, pads, shields, puddles and cones, with the cases of today's rally_items_test.dart.
extends "res://tests/rally/rally_items_case.gd"

const Kind := ItemSpec.Kind


func _taken(items: RallyCarItems) -> Array:
	return Array(items.taken_items())


func test_items_sit_beside_the_road_where_the_track_says() -> void:
	var track := track_with([ItemSpec.new(Kind.CONE, 5.0, 0.4)])
	var world := RallyItems.new(track, RallyRabbit.from_draw(0.5))
	eq(world.positions.size(), 1, "positions")
	if world.positions.size() == 1:
		var p := track.point_at(5.0)
		var t := track.tangent_at(5.0)
		# The right of the heading (tx, ty) is (-ty, tx).
		near(world.positions[0].x, p.x - t.y * 0.4, NEAR, "x")
		near(world.positions[0].y, p.y + t.x * 0.4, NEAR, "y")


func test_a_car_takes_a_bolt_once_per_lap() -> void:
	var track := one_item(Kind.BOLT, 3.0)
	var car := new_car()
	var items := items_of(track, car)
	visit(items, track, 3.0)
	eq([car.bolts, car.bolts_this_lap], [1, 1], "after the first visit")
	visit(items, track, 3.0)
	eq([car.bolts, car.bolts_this_lap], [1, 1], "after the second visit")
	eq(_taken(items), [0], "taken")
	items.lap_started()
	eq(_taken(items), [], "taken after the lap")
	eq(car.bolts_this_lap, 0, "bolts this lap")
	visit(items, track, 3.0)
	eq([car.bolts, car.bolts_this_lap], [2, 1], "next lap")


func test_every_third_bolt_gives_a_boost_of_0_8_s() -> void:
	var track := one_item(Kind.BOLT, 3.0)
	var car := new_car()
	var items := items_of(track, car)
	for i in 2:
		visit(items, track, 3.0)
		items.lap_started()
	eq(car.bolts, 2, "bolts")
	near(car.boost_remaining, 0.0, NEAR, "no boost after two")
	visit(items, track, 3.0)
	eq(car.bolts, 3, "bolts")
	near(car.boost_remaining, 0.8, NEAR, "boost after three")
	car.boost_remaining = 0.0
	for i in 2:
		items.lap_started()
		visit(items, track, 3.0)
	near(car.boost_remaining, 0.0, NEAR, "no boost after five")
	items.lap_started()
	visit(items, track, 3.0)
	near(car.boost_remaining, 0.8, NEAR, "boost after six")


func test_a_pad_gives_a_boost_once_per_visit() -> void:
	var track := one_item(Kind.PAD, 3.0)
	var car := new_car()
	var items := items_of(track, car)
	eq(Array(visit(items, track, 3.0)), [RallyCar.Event.PAD_BOOST], "events on entering")
	near(car.boost_remaining, 1.5, NEAR, "boost")
	car.boost_remaining = 1.0
	eq(Array(visit(items, track, 3.0)), [], "events while staying")
	near(car.boost_remaining, 1.0, NEAR, "not renewed while staying")
	visit(items, track, 6.0)
	visit(items, track, 3.0)
	near(car.boost_remaining, 1.5, NEAR, "renewed on the next visit")
	eq(_taken(items), [], "a pad is never taken")


func test_a_longer_boost_than_the_pad_is_kept() -> void:
	var track := one_item(Kind.PAD, 3.0)
	var car := new_car()
	car.grant_boost(2.0)
	visit(items_of(track, car), track, 3.0)
	near(car.boost_remaining, 2.0, NEAR, "boost")


func test_a_shield_absorbs_one_puddle_then_the_next_one_hurts() -> void:
	var track := track_with([ItemSpec.new(Kind.SHIELD, 3.0), ItemSpec.new(Kind.PUDDLE, 5.0),
			ItemSpec.new(Kind.PUDDLE, 7.0)])
	var car := new_car()
	var items := items_of(track, car)
	visit(items, track, 3.0)
	eq(car.has_shield, true, "shield")
	visit(items, track, 5.0)
	eq(car.has_shield, false, "shield popped")
	near(car.speed_scale, 1.0, NEAR, "not slowed")
	visit(items, track, 7.0)
	near(car.speed_scale, 0.6, NEAR, "slowed by the next")


func test_a_shield_absorbs_one_cone() -> void:
	var track := track_with([ItemSpec.new(Kind.SHIELD, 3.0), ItemSpec.new(Kind.CONE, 5.0),
			ItemSpec.new(Kind.CONE, 7.0)])
	var car := new_car()
	var items := items_of(track, car)
	visit(items, track, 3.0)
	visit(items, track, 5.0)
	eq(car.has_shield, false, "shield popped")
	near(car.speed_scale, 1.0, NEAR, "not slowed")
	eq(_taken(items), [0, 1], "the cone is taken anyway")
	visit(items, track, 7.0)
	near(car.speed_scale, 0.75, NEAR, "slowed by the next")


func test_a_car_holds_one_shield_and_the_second_stays_on_the_road() -> void:
	var track := track_with([ItemSpec.new(Kind.SHIELD, 3.0), ItemSpec.new(Kind.SHIELD, 5.0),
			ItemSpec.new(Kind.PUDDLE, 7.0)])
	var car := new_car()
	var items := items_of(track, car)
	visit(items, track, 3.0)
	visit(items, track, 5.0)
	eq(_taken(items), [0], "only the first taken")
	visit(items, track, 7.0)
	eq(car.has_shield, false, "popped")
	visit(items, track, 5.0)
	eq(car.has_shield, true, "second shield")
	eq(_taken(items), [0, 1], "both taken")


func test_a_puddle_slows_by_40_percent_for_1_s() -> void:
	var track := one_item(Kind.PUDDLE, 3.0)
	var car := new_car()
	var items := items_of(track, car)
	visit(items, track, 3.0)
	near(car.speed_scale, 0.6, NEAR, "scale")
	near(items.slow_remaining(), 1.0, NEAR, "time left")
	for i in 99:
		visit(items, track, 6.0)
	# 1.0 - 99 * 0.01 = 0.01 s left.
	near(car.speed_scale, 0.6, NEAR, "still slow at 0.99 s")
	for i in 2:
		visit(items, track, 6.0)
	near(car.speed_scale, 1.0, NEAR, "over after 1.01 s")
	near(items.slow_factor(), 1.0, NEAR, "factor when over")


func test_a_drifting_car_loses_only_half_in_a_puddle() -> void:
	var track := one_item(Kind.PUDDLE, 3.0)
	var car := drifting_car()
	visit(items_of(track, car), track, 3.0)
	near(car.speed_scale, 0.8, NEAR, "scale")


func test_a_cone_slows_by_25_percent_for_0_6_s_and_is_taken() -> void:
	var track := one_item(Kind.CONE, 3.0)
	var car := new_car()
	var items := items_of(track, car)
	visit(items, track, 3.0)
	near(car.speed_scale, 0.75, NEAR, "scale")
	near(items.slow_remaining(), 0.6, NEAR, "time left")
	visit(items, track, 3.0)
	near(items.slow_remaining(), 0.59, NEAR, "not renewed")
	eq(_taken(items), [0], "taken")


func test_slows_never_stack_the_strongest_and_the_longest_win() -> void:
	var items := items_of(track_with([]), new_car())
	items.apply_slow(0.6, 0.5)
	items.apply_slow(0.9, 2.0)
	near(items.slow_factor(), 0.6, NEAR, "factor")
	near(items.slow_remaining(), 2.0, NEAR, "time")
	items.apply_slow(0.75, 1.0)
	near(items.slow_factor(), 0.6, NEAR, "factor after a weaker one")
	near(items.slow_remaining(), 2.0, NEAR, "time after a shorter one")


func test_a_small_car_has_a_smaller_reach() -> void:
	var track := one_item(Kind.CONE, 5.0)
	# Reach 0.4 * 0.5 = 0.2 tiles at half size, 0.4 at full size.
	for row: Array in [[0.5, 0.3, 1.0], [0.5, 0.15, 0.75], [1.0, 0.3, 0.75], [1.0, 0.45, 1.0]]:
		var size: float = row[0]
		var lateral: float = row[1]
		var want: float = row[2]
		var car := new_car()
		visit(items_of(track, car, size), track, 5.0, lateral)
		near(car.speed_scale, want, NEAR, "size %s at %s" % [size, lateral])


func test_the_back_half_picks_up_a_shield_from_twice_as_far() -> void:
	var track := one_item(Kind.SHIELD, 5.0)
	# Reach 0.8 * size for the back half, 0.4 * size for the front.
	for row: Array in [[0.5, 0.45, true, false], [0.5, 0.35, true, true], [1.0, 0.75, true, true],
			[1.0, 0.75, false, false]]:
		var size: float = row[0]
		var lateral: float = row[1]
		var back: bool = row[2]
		var want: bool = row[3]
		var car := new_car()
		var items := items_of(track, car, size)
		put(car, track, 5.0, lateral)
		items.update(VISIT_DT, 0.0, back)
		eq(car.has_shield, want, "size %s at %s, back half %s" % [size, lateral, back])
