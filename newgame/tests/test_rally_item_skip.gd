## A car far from every item does not look through them again until it could have reached one, and it still touches
## each item on the very step it comes into reach.
extends "res://tests/rally/rally_car_case.gd"

const Items := preload("res://scripts/rally/rally_items.gd")
const CarItems := preload("res://scripts/rally/rally_car_items.gd")
const Rabbit := preload("res://scripts/rally/rally_rabbit.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")


# One item of the track, of `kind`, moved to (10, 10); a rabbit that keeps away.
func _world(kind: ItemSpec.Kind, size: float) -> Items:
	var track: RallyTrack = RallyTrack.by_id("loop_a")
	var rabbit: Rabbit = Rabbit.from_draw(0.0)
	rabbit.keep_away()
	var world := Items.new(track, rabbit, size)
	var placed := false
	for i in track.items.size():
		var here: bool = not placed and track.items[i].kind == kind
		placed = placed or here
		world.positions[i] = RallyVec.new(10.0, 10.0) if here else RallyVec.new(1000.0, 1000.0)
	return world


func test_a_car_far_from_every_item_looks_through_them_once() -> void:
	var car := RallyCar.new("a", 5.0, 10.0, 0.0)
	var items := CarItems.new(car, _world(ItemSpec.Kind.BOLT, 1.0))
	# Thirty steps of 0.01 tiles stay far inside the 5 tiles to the item less its reach.
	for step in 30:
		items.update(DT, step * DT, false)
		car.x += 0.01
	eq(items.scans, 1, "times the items were looked through")


func test_a_car_put_next_to_an_item_looks_again() -> void:
	var car := RallyCar.new("a", 5.0, 10.0, 0.0)
	var items := CarItems.new(car, _world(ItemSpec.Kind.BOLT, 1.0))
	items.update(DT, 0.0, false)
	car.x = 10.0
	items.update(DT, DT, false)
	eq(car.bolts, 1, "bolts")


# The expected step is worked out here: the first whose distance to (10, 10) is under the reach.
func _first_touch(kind: ItemSpec.Kind, size: float, back_half: bool, reach: float) -> void:
	var car := RallyCar.new("a", 7.0, 10.1, 0.0)
	var items := CarItems.new(car, _world(kind, size))
	var want := -1
	var got := -1
	for step in 200:
		var dx := car.x - 10.0
		var dy := car.y - 10.0
		if want < 0 and dx * dx + dy * dy < reach * size * reach * size:
			want = step
		var events := items.update(DT, step * DT, back_half)
		var touched := car.bolts > 0 or car.has_shield or events.has(RallyCar.Event.PAD_BOOST)
		if got < 0 and touched:
			got = step
		car.x += 0.037
	check(want > 0, "the car comes into reach")
	eq(got, want, "step of the first touch of kind %d, size %s" % [kind, size])


func test_each_item_is_touched_on_the_step_it_comes_into_reach() -> void:
	for size: float in [1.0, 0.5]:
		_first_touch(ItemSpec.Kind.BOLT, size, false, Rules.ITEM_PICKUP_RADIUS_TILES)
		_first_touch(ItemSpec.Kind.PAD, size, false, Rules.ITEM_PICKUP_RADIUS_TILES)
		_first_touch(ItemSpec.Kind.SHIELD, size, true, Rules.SHIELD_RADIUS_BACK_HALF_TILES)


func test_a_pad_boosts_again_after_the_car_left_it() -> void:
	var car := RallyCar.new("a", 10.0, 10.0, 0.0)
	var items := CarItems.new(car, _world(ItemSpec.Kind.PAD, 1.0))
	var boosts := 0
	for x: float in [10.0, 10.0, 14.0, 14.01, 10.0]:
		car.x = x
		boosts += int(items.update(DT, 0.0, false).has(RallyCar.Event.PAD_BOOST))
	eq(boosts, 2, "boosts")
