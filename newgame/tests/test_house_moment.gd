## The times of the moment after a game: roofs lift, then all 1-star floors come in, then 2, then 3, a second each;
## the camera goes to the one or two 3-star houses and back; at 8.0 s it is as if there had been no moment.
extends "res://tests/case.gd"

const Moment := preload("res://scripts/house/house_moment.gd")

const STEP_S := 0.05
const NEAR := 0.06


static func _moment(stars: Array, doubles: Array = []) -> Moment:
	var own: Array[int] = []
	own.assign(stars)
	var twice: Array[bool] = []
	for i in own.size():
		twice.append(i < doubles.size() and doubles[i])
	return Moment.new(own, twice)


# The first sampled time a floor is on its way, and the first it is all the way in; 99 when never.
static func _first(moment: Moment, house: int, floor: int, least := 0.001) -> float:
	for i in 161:
		if moment.arrived(house, floor, i * STEP_S) >= least:
			return i * STEP_S
	return 99.0


func test_one_stars_come_first_then_two_then_three_a_second_apart() -> void:
	var moment := _moment([3, 1, 2])
	var one := _first(moment, 1, 0)
	var two := _first(moment, 2, 0)
	var three := _first(moment, 0, 0)
	check(absf(two - one - 1.0) < NEAR, "2 stars %s after 1 star %s" % [two, one])
	check(absf(three - two - 1.0) < NEAR, "3 stars %s after 2 stars %s" % [three, two])
	check(_first(moment, 1, 0, 1.0) <= two, "the 1-star floor is in before the next group")


func test_a_group_nobody_has_takes_no_time() -> void:
	var one := _first(_moment([1]), 0, 0)
	check(absf(_first(_moment([3, 3]), 0, 0) - one) < NEAR, "only 3 stars start at once")
	check(absf(_first(_moment([1, 3]), 1, 0) - one - 1.0) < NEAR, "3 stars a second after 1 star")


func test_each_roof_lifts_just_before_its_own_floor() -> void:
	var moment := _moment([1, 3])
	eq([moment.opened(0, 0.0), moment.opened(1, 0.0)], [0.0, 0.0], "roofs at the start")
	var first := _first(moment, 0, 0)
	var second := _first(moment, 1, 0)
	eq(moment.opened(0, first), 1.0, "the 1-star roof is open as its floor comes")
	check(first > 0.3, "the lift takes its own time: %s" % first)
	# The 3-star group starts a second after the 1-star one, so its roof waits that second: no roof hangs over posts.
	eq(moment.opened(1, 0.99), 0.0, "the 3-star roof still rests while the 1-star floor comes")
	check(moment.opened(1, 1.3) > 0.0 and moment.opened(1, 1.3) < 1.0, "lifting: %s" % moment.opened(1, 1.3))
	eq(moment.opened(1, second), 1.0, "open as the 3-star floor comes")


func test_each_floor_gets_its_plus() -> void:
	var moment := _moment([2])
	eq(moment.plus_shown(0, 0, 0.0), 0.0, "no sign before the floor")
	eq(moment.plus_shown(0, 0, _first(moment, 0, 0, 1.0) + 0.3), 1.0, "a sign once it is in")


func test_at_eight_seconds_all_is_as_without_a_moment() -> void:
	var moment := _moment([1, 2, 3], [true, true, true])
	for time_s: float in [8.0, 100.0]:
		for house in 3:
			eq([moment.opened(house, time_s), moment.arrived(house, 0, time_s), moment.arrived(house, 1, time_s)],
				[1.0, 1.0, 1.0], "house %d in at %s" % [house, time_s])
			eq([moment.plus_shown(house, 0, time_s), moment.plus_shown(house, 1, time_s)], [0.0, 0.0], "no signs")
		eq([moment.nearness(time_s), moment.writing_shown(time_s)], [0.0, 1.0], "camera back, writing shown")


func test_a_double_entry_drops_two_floors_one_after_the_other() -> void:
	var moment := _moment([2, 3], [true, true])
	eq([moment.floors_of(0), moment.floors_of(1)], [2, 2], "floors")
	check(_first(moment, 0, 1) >= _first(moment, 0, 0, 1.0) - NEAR, "the second starts when the first is in")
	check(_first(moment, 0, 1, 1.0) <= _first(moment, 0, 0) + 1.0 + NEAR, "both inside their group's second")
	check(_first(moment, 1, 0) >= _first(moment, 0, 1, 1.0) - NEAR, "3 stars after the pair of 2 stars")
	var late := _first(moment, 0, 1, 1.0) + 0.3
	eq([moment.plus_shown(0, 0, late), moment.plus_shown(0, 1, late)], [1.0, 1.0], "a sign each")


func test_one_winner_gets_the_camera_and_cheers() -> void:
	var moment := _moment([1, 3, 2])
	eq(moment.close_ones(), [1] as Array[int], "close to")
	eq(moment.cheering(), [1] as Array[int], "cheering")
	var in_s := _first(moment, 1, 0, 1.0)
	eq(moment.nearness(in_s - 0.1), 0.0, "no glide before the floor is in")
	eq(moment.nearness(5.5), 1.0, "close")
	eq(moment.cheer(in_s), 0.0, "no cheer yet")
	check(moment.cheer(5.5) > 0.1 and moment.cheer(5.5) < 1.0, "cheering while close: %s" % moment.cheer(5.5))
	eq(moment.writing_shown(5.5), 0.0, "writing faded out while away")
	eq(moment.plus_shown(0, 0, 5.5), 0.0, "another house's sign is gone while the camera is close")


func test_one_two_and_eight_players_with_three_stars() -> void:
	eq(_moment([3]).close_ones(), [0] as Array[int], "one")
	eq(_moment([3, 3]).close_ones(), [0, 1] as Array[int], "two")
	for stars: Array in [[3, 3, 3, 3, 3, 3, 3, 3], [1, 2, 1], [3, 3, 3]]:
		var moment := _moment(stars)
		eq(moment.close_ones(), [] as Array[int], "stays on the row: %s" % [stars])
		for i in 161:
			eq(moment.nearness(i * STEP_S), 0.0, "no glide for %s" % [stars])
	eq(_moment([3, 3, 3, 3, 3, 3, 3, 3]).cheering().size(), 8, "all eight cheer")


func test_a_house_without_a_new_floor_stays() -> void:
	var moment := _moment([0, 2])
	eq([moment.floors_of(0), moment.floors_of(1)], [0, 1], "floors")
	eq(moment.plus_shown(0, 0, 3.0), 0.0, "no sign")
