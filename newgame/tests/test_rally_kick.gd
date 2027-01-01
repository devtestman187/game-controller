## The kick of a hard bump (rally_kick.gd), by hand. A hit's strength is (closing - 0.4) / 1.0, held to 0..1. At the
## setting 1 a full hit throws 0.6 tiles, of which at most 0.2 along the car's way and 0.35 across, over 0.4 s (24 steps)
## with a speed that fades evenly: after half the time three quarters of the way are done. The setting multiplies the
## way, both limits and the speed lost.
extends "res://tests/rally/rally_car_case.gd"

const Kicks := preload("res://scripts/rally/rally_kick.gd")
const NEAR := 1e-6
const KICK_STEPS := 24
const RIGHT := Vector2(0.0, 1.0)
const AHEAD := Vector2(1.0, 0.0)


# Two cars heading along +x; where they stand does not matter to a hit told by hand.
func _pair() -> Array[RallyCar]:
	return [RallyCar.new("a", 5.0, 2.0, 0.0), RallyCar.new("b", 5.0, 3.0, 0.0)]


# How far `car` is thrown in `steps` steps.
func _thrown(kicks: Kicks, cars: Array[RallyCar], car: RallyCar, steps := KICK_STEPS) -> Vector2:
	var way := Vector2.ZERO
	for i in steps:
		kicks.pass_time(DT, cars)
		if kicks.throws(car.id):
			way += kicks.take(DT, car)
	return way


# A hit by a on b, each with its share of the closing speed; returns how far b and a are thrown.
func _hit(strength: float, away: Vector2, from_a: float, from_b: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for which in 2:
		var cars := _pair()
		var kicks := Kicks.new(strength)
		kicks.hit(cars[0], cars[1], away, from_a, from_b)
		out.append(_thrown(kicks, cars, cars[1 - which]))
	return out


func test_the_closing_speed_sets_how_far_a_side_hit_throws_and_never_past_full() -> void:
	# 0.6 x 0, 0.5, 1, 1, at most 0.35 across.
	var want := {0.4: 0.0, 0.9: 0.3, 1.4: 0.35, 7.0: 0.35}
	for closing: float in want:
		var got := _hit(1.0, RIGHT, closing, 0.0)
		var tiles: float = want[closing]
		near(got[0].y, tiles, NEAR, "b, closing at %s" % closing)
		near(got[0].x, 0.0, NEAR, "b is thrown straight aside")
		near(got[1].length(), 0.0, NEAR, "a, whom nobody ran into")


func test_the_setting_multiplies_the_way_and_the_limit_across() -> void:
	# Closing at 0.9: 0.3 tiles at 1, so 0.15 at a half and 0.6 at 2. Full: 0.35 across at 1, 0.175 and 0.7.
	for strength: float in [0.5, 2.0]:
		near(_hit(strength, RIGHT, 0.9, 0.0)[0].y, 0.3 * strength, NEAR, "half a hit at %s" % strength)
		near(_hit(strength, RIGHT, 1.4, 0.0)[0].y, 0.35 * strength, NEAR, "full at %s" % strength)


func test_a_hit_from_behind_throws_at_most_a_fifth_of_a_tile_ahead() -> void:
	# Rear at 4.2, front at 2.8 away from it: closing at 1.4, full. The limit 0.2 grows with the setting.
	for strength: float in [1.0, 2.0]:
		near(_hit(strength, AHEAD, 4.2, -2.8)[0].x, 0.2 * strength, NEAR, "front, full, at %s" % strength)
	# Closing at 0.7: 0.3 of a hit, 0.6 x 0.3 = 0.18.
	near(_hit(1.0, AHEAD, 3.5, -2.8)[0].x, 0.18, NEAR, "front, closing at 0.7")


func test_two_who_close_alike_are_thrown_alike_half_each() -> void:
	# 0.7 each: full in all, half a hit for each: 0.3.
	var got := _hit(1.0, RIGHT, 0.7, 0.7)
	near(got[0].y, 0.3, NEAR, "b")
	near(got[1].y, -0.3, NEAR, "a, the other way")


func test_who_is_named_first_changes_nothing() -> void:
	var one := _hit(1.0, RIGHT, 0.6, 0.2)
	var other := _hit(1.0, -RIGHT, 0.2, 0.6)
	# Closing at 0.8: 0.4 of a full hit, three quarters of it by a: b 0.6 x 0.4 x 0.75 = 0.18, a 0.06.
	near(one[0].y, 0.18, NEAR, "b")
	near(one[1].y, -0.06, NEAR, "a")
	near(other[1].y, 0.18, NEAR, "the harder hit one, named first")
	near(other[0].y, -0.06, NEAR, "the other, named second")


func test_nobody_is_thrown_back_along_their_way() -> void:
	# b is hit from ahead and aside at once: only the part across its way is left, 0.3 x 0.6.
	var got := _hit(1.0, Vector2(-0.8, 0.6), 0.9, 0.0)
	near(got[0].x, 0.0, NEAR, "back")
	near(got[0].y, 0.18, NEAR, "aside")


func test_the_throw_fades_over_0_4_s_and_then_is_over() -> void:
	var cars := _pair()
	var kicks := Kicks.new(1.0)
	kicks.hit(cars[0], cars[1], RIGHT, 1.4, 0.0)
	# 0.35 across: three quarters are 0.2625, the rest 0.0875.
	near(_thrown(kicks, cars, cars[1], 12).y, 0.2625, NEAR, "three quarters in half the time")
	check(kicks.throws("b"), "still under way")
	near(_thrown(kicks, cars, cars[1], 12).y, 0.0875, NEAR, "the rest")
	near(_thrown(kicks, cars, cars[1], 12).y, 0.0, NEAR, "then nothing")
	check(not kicks.throws("b"), "over")


func test_at_two_no_step_of_a_throw_is_longer_than_0_066_tiles() -> void:
	# Both limits at once, 0.4 ahead and 0.7 across: 0.806, and the first of 24 steps takes 1 - (23/24)^2 of it.
	var cars := _pair()
	var kicks := Kicks.new(2.0)
	kicks.hit(cars[0], cars[1], Vector2(0.5, 0.866), 1.4, 0.0)
	var longest := 0.0
	for i in KICK_STEPS:
		longest = maxf(longest, _thrown(kicks, cars, cars[1], 1).length())
	check(longest > 0.06 and longest <= 0.066, "longest step %s" % longest)


func test_neither_car_of_a_pair_has_a_new_kick_for_a_second() -> void:
	for again_as_first: bool in [false, true]:
		for steps: int in [59, 60]:
			var cars := _pair()
			var third := RallyCar.new("c", 5.0, 4.0, 0.0)
			var all: Array[RallyCar] = [cars[0], cars[1], third]
			var kicks := Kicks.new(1.0)
			kicks.hit(cars[0], cars[1], RIGHT, 1.4, 0.0)
			_thrown(kicks, all, cars[1], steps)
			# The third runs into the one that was hit, or into the one that ran in.
			var at := cars[0] if again_as_first else cars[1]
			kicks.hit(at, third, RIGHT, 0.0, 1.4)
			near(_thrown(kicks, all, at).y, -0.35 if steps == 60 else 0.0, NEAR, "%s after %d steps" % [at.id, steps])


func test_a_car_already_slowed_is_thrown_half_as_far() -> void:
	for on_gravel: bool in [false, true]:
		var cars := _pair()
		if on_gravel:
			cars[1].edges._grass_left_s = 1.0
		else:
			cars[1].speed_scale = 0.75
		var kicks := Kicks.new(1.0)
		kicks.hit(cars[0], cars[1], RIGHT, 1.4, 0.0)
		near(_thrown(kicks, cars, cars[1]).y, 0.3, NEAR, "on gravel %s" % on_gravel)


func test_a_stand_in_is_not_thrown_but_who_ran_into_it_still_loses_speed() -> void:
	var cars := _pair()
	cars[1].stand_in = true
	var kicks := Kicks.new(1.0)
	kicks.hit(cars[0], cars[1], RIGHT, 1.4, 0.0)
	check(not kicks.throws("b"), "b")
	near(cars[0].hit_scale, 0.8, NEAR, "a")


func test_who_runs_in_loses_speed_for_half_a_second_as_much_as_the_setting_says() -> void:
	# From behind a tenth, from the side a fifth, times the setting.
	for spec: Array in [[1.0, false, 0.9], [1.0, true, 0.8], [2.0, false, 0.8], [2.0, true, 0.6]]:
		var strength: float = spec[0]
		var side: bool = spec[1]
		var cars := _pair()
		cars[0].grant_boost(5.0)
		var kicks := Kicks.new(strength)
		kicks.hit(cars[0], cars[1], RIGHT if side else AHEAD, 2.1 if not side else 1.4, -0.7 if not side else 0.0)
		var slow_steps := 0
		for i in 40:
			cars[0].step(DT, Steer.Kind.NONE, wide())
			# 1.4 x 1.5 by the boost, which goes on.
			var share := cars[0].speed / 2.1
			if share < 0.999:
				slow_steps += 1
				near(share, spec[2], NEAR, "share of the boosted speed, %s" % [spec])
			kicks.pass_time(DT, cars)
		eq(slow_steps, 30, "steps slowed, %s" % [spec])
		near(cars[1].hit_scale, 1.0, NEAR, "the one that was hit loses nothing")


func test_a_car_in_the_air_drops_its_throw() -> void:
	var cars := _pair()
	var kicks := Kicks.new(1.0)
	kicks.hit(cars[0], cars[1], RIGHT, 1.4, 0.0)
	check(kicks.throws("b"), "thrown")
	cars[1].take_off(1.0, 0.0)
	kicks.pass_time(DT, cars)
	check(not kicks.throws("b"), "in the air")
