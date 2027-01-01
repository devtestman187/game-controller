## However deep two cars are in each other, as after a landing on another car, one step's contact takes each of them only
## a small way: a shove over a few pictures, not a jump in one. A body is 0.553 tiles wide, its spine 0.640 long.
extends "res://tests/rally/rally_car_case.gd"

const Field := preload("res://tests/rally/contact_field.gd")
const Bump := preload("res://scripts/rally/rally_bump.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")

## A quarter of a car's width of 0.61 tiles in one step of 1/60 s, at the usual pace and at speed 2.
const MOST_TILES := 0.15
## Speed 2 is 2 x 1.4 = 2.8 tiles/s and speed 5 is 7: a car drives 7 / 60 = 0.1167 tiles in a step there, and may be
## shoved 1.3 times that, 0.1517. At speed 2 that would be 0.061, less than MOST_TILES.
const MOST_AT_SPEED_5_TILES := 0.1517
const NEAR := 1e-4
## The bottom of loop_b's left straight, with a hedge on the left (-): the middle of a car may reach 0.847 there.
const LEFT_STRAIGHT := Vector2(1.55, 6.0)


func _bump(track: RallyTrack) -> Bump:
	var rules := RallySettings.new()
	rules.bump = true
	return Bump.new(track, rules)


# Runs `steps` steps of the contact alone and returns the farthest it took any car in one of them.
func _farthest(track: RallyTrack, cars: Array[RallyCar], steps: int) -> float:
	var bump := _bump(track)
	var far := 0.0
	for i in steps:
		var was := PackedVector2Array()
		for car in cars:
			was.append(Vector2(car.x, car.y))
		bump.step(DT, cars)
		for c in cars.size():
			far = maxf(far, was[c].distance_to(Vector2(cars[c].x, cars[c].y)))
	return far


func _check_apart(cars: Array[RallyCar], what: String) -> void:
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			var deep := Field.depth(cars[i], cars[j])
			check(deep <= 0.005, "%s: cars %d and %d still %.3f deep" % [what, i, j, deep])


# 0.553 in each other, half each: 0.277 a car.
func _on_one_line(speed: float) -> Array[RallyCar]:
	return [RallyCar.new("a", 5.0, 2.0, 0.0, speed), RallyCar.new("b", 5.3, 2.0, 0.0, speed)]


func test_two_cars_on_one_line_part_in_small_steps() -> void:
	for speed: float in [1.0, 2.0]:
		var cars := _on_one_line(speed)
		var far := _farthest(wide(), cars, 2)
		check(far <= MOST_TILES + NEAR, "speed %s: a car was taken %.3f tiles in one step" % [speed, far])
		_check_apart(cars, "speed %s, after 2 steps" % speed)


func test_in_a_faster_race_they_part_in_steps_as_much_larger() -> void:
	var cars := _on_one_line(5.0)
	var far := _farthest(wide(), cars, 2)
	check(far <= MOST_AT_SPEED_5_TILES + NEAR, "a car was taken %.3f tiles in one step" % far)
	_check_apart(cars, "after 2 steps")


func test_beside_the_hedge_the_car_that_takes_both_shares_moves_in_small_steps_too() -> void:
	# 0.12 beside each other, so 0.433 in each other. a has 0.007 to the hedge; b takes the other 0.426, in three steps.
	var track := RallyTrack.by_id("loop_b")
	var from := track.nearest_progress(LEFT_STRAIGHT.x, LEFT_STRAIGHT.y)
	var cars: Array[RallyCar] = []
	for place: Vector2 in [Vector2(0.0, -0.84), Vector2(0.3, -0.72)]:
		var at := track.point_beside(from + place.x, place.y)
		var along := track.tangent_at(from + place.x)
		cars.append(RallyCar.new("ab"[cars.size()], at.x, at.y, atan2(along.y, along.x)))
	var far := _farthest(track, cars, 3)
	check(far <= MOST_TILES + NEAR, "a car was taken %.3f tiles in one step" % far)
	_check_apart(cars, "after 3 steps")


func test_a_car_pushed_by_two_others_gets_one_small_step_and_not_two() -> void:
	# a and b are in line and clear of each other; c lies 0.25 to the right of both, 0.303 in each.
	var cars: Array[RallyCar] = [RallyCar.new("a", 5.0, 2.0, 0.0), RallyCar.new("b", 6.3, 2.0, 0.0),
		RallyCar.new("c", 5.65, 2.25, 0.0)]
	var far := _farthest(wide(), cars, 4)
	check(far <= MOST_TILES + NEAR, "a car was taken %.3f tiles in one step" % far)
	_check_apart(cars, "after 4 steps")
