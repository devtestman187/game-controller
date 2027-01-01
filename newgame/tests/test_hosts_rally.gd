## The Rally's moments: each is told once with the right facts, and asked again before its answer. The race is made by
## hand: three cars, teal (p0), purple (p1) and blue (p2), in that order at first.
extends "res://tests/case.gd"

const Rally := preload("res://scripts/party/screens/hosts_rally.gd")
const Ear := preload("res://tests/hosts_ear.gd")
const Race := preload("res://tests/hosts_race.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")

const TEAL := 3
const PURPLE := 2
const BLUE := 0
## The step of the made-up time.
const STEP_S := 0.1

var _ear: Ear
var _rally: Rally
var _race: Race


func _make(count := 3, laps := 3) -> void:
	var colors: Array[int] = [TEAL, PURPLE, BLUE]
	var people: Array[RacePlayer] = []
	for i in count:
		people.append(RacePlayer.new("p%d" % i, colors[i]))
	_ear = Ear.new()
	_rally = Rally.new(_ear)
	_race = Race.new(laps, people)
	# Well apart, early in the first lap.
	for i in count:
		_race.place_at("p%d" % i, 6.0 - 2.0 * i)
		_race.gap("p%d" % i, -1.0 if i == 0 else 1.0 * i)
	_race.sim.race_time_s = 10.0
	_rally.picture(_race, 0)
	_ear.told.clear()


func unmount() -> void:
	super()
	if _ear != null:
		_ear.free()
		_ear = null


func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP_S):
		_race.sim.race_time_s += STEP_S
		_rally.picture(_race, 0)


func _order(ids: Array[String]) -> void:
	_race.order = ids


func _gravel(id: String, on: bool) -> void:
	var car: RallyCar = _race.sim.cars[id]
	car.edges.grass_side = 1.0 if on else 0.0


func _bump(id: String) -> void:
	_rally.hear([RallySimEvent.new(id, RallyCar.Event.WALL_BUMP)] as Array[RallySimEvent])


func _count_of(slug: String) -> int:
	return _ear.leads().count(slug)


func test_each_number_of_the_count_and_go_are_told_once() -> void:
	_make()
	_race.sim.race_time_s = 0.0
	_race.count_left_s = 3.0
	_rally.leave()
	for left: float in [3.0, 2.5, 2.0, 1.5, 1.0, 0.5, 0.0, 0.0]:
		_race.count_left_s = left
		_rally.picture(_race, 0)
	eq(_ear.leads(), ["man-count-3", "man-count-2", "man-count-1", "man-go"] as Array[String], "count")
	check(_ear.told.all(func(m: Moment) -> bool: return m.free), "free of the quiet rules")


func test_after_a_pause_the_numbers_come_again_and_no_go() -> void:
	_make()
	_ear.held_now = true
	_rally.picture(_race, 3000)
	eq(_ear.told.size(), 0, "held")
	_ear.held_now = false
	for left_ms: int in [3000, 2000, 1000, 0, 0]:
		_rally.picture(_race, left_ms)
	eq(_ear.leads(), ["man-count-3", "man-count-2", "man-count-1"] as Array[String], "no go")


func test_a_new_leader_is_told_once_after_0_8_s() -> void:
	_make()
	_order(["p1", "p0", "p2"])
	_race.gap("p0", 0.5)
	_run(0.7)
	eq(_ear.told.size(), 0, "not yet")
	_run(2.0)
	eq(_ear.leads(), ["man-purple-takes-the-lead"] as Array[String], "once")
	eq(_ear.answer(), "woman-but-look-out-teals-only-half-a-second-behind", "close behind")


func test_half_a_second_is_said_only_from_0_2_to_0_9_s() -> void:
	_make()
	_order(["p1", "p0", "p2"])
	_race.gap("p0", 0.5)
	_run(1.0)
	for gap: float in [0.19, 0.91, -1.0]:
		_race.gap("p0", gap)
		eq(_ear.answer(), "", "gap %s" % gap)
	_race.gap("p0", 0.2)
	check(_ear.answer() != "", "0.2 still")
	_race.gap("p0", 0.9)
	check(_ear.answer() != "", "0.9 still")
	_order(["p1", "p2", "p0"])
	eq(_ear.answer(), "", "somebody else is behind now")


func test_no_new_leader_in_the_first_5_s() -> void:
	_make()
	_race.sim.race_time_s = 1.0
	_order(["p1", "p0", "p2"])
	_race.gap("p0", 0.5)
	_run(3.0)
	eq(_ear.told.size(), 0, "too early")
	_run(3.0)
	eq(_ear.told.size(), 0, "and no news later")


func test_a_leader_far_ahead_is_out_in_front_at_most_once_in_20_s() -> void:
	_make()
	# Long enough at the back that the gain is not also a "coming from behind".
	_run(7.0)
	_order(["p0", "p2", "p1"])
	_run(6.5)
	_order(["p2", "p0", "p1"])
	_race.gap("p0", 2.5)
	_run(1.5)
	eq(_ear.leads(), ["man-blue-is-out-in-front"] as Array[String], "only that")
	_race.gap("p0", 1.0)
	_run(5.0)
	_race.gap("p0", 2.5)
	_run(2.0)
	eq(_ear.told.size(), 1, "within 20 s")
	_race.gap("p0", 1.0)
	_run(14.0)
	_race.gap("p0", 2.5)
	_run(1.0)
	eq(_count_of("man-blue-is-out-in-front"), 2, "after 20 s")


func test_the_leader_in_the_gravel_and_who_passes() -> void:
	_make()
	_gravel("p0", true)
	_run(0.1)
	eq(_ear.leads(), ["man-oh-no-the-leaders-in-the-gravel"] as Array[String], "once")
	eq(_ear.answer(), "", "nobody has passed")
	_order(["p1", "p0", "p2"])
	eq(_ear.answer(), "woman-and-purple-takes-the-lead", "somebody has")
	_race.gap("p0", 0.5)
	_run(3.0)
	eq(_ear.told.size(), 1, "the new leader is not told twice")


func test_another_car_in_the_gravel_is_no_news() -> void:
	_make()
	_gravel("p2", true)
	_run(1.0)
	eq(_ear.told.size(), 0, "nothing")


func test_the_third_trip_of_one_car_is_told_once_a_race() -> void:
	_make()
	for trip in 4:
		_gravel("p2", true)
		_run(0.5)
		_gravel("p2", false)
		_run(1.5)
		eq(_count_of("woman-thats-three-trips-into-the-gravel-so-far"), 0 if trip < 2 else 1, "trip %d" % trip)
	for trip in 3:
		_gravel("p1", true)
		_run(0.5)
		_gravel("p1", false)
		_run(1.5)
	eq(_count_of("woman-thats-three-trips-into-the-gravel-so-far"), 1, "once a race")


func test_a_wheel_in_and_out_within_1_s_is_one_trip() -> void:
	_make()
	for i in 4:
		_gravel("p2", true)
		_run(0.2)
		_gravel("p2", false)
		_run(0.3)
	eq(_ear.told.size(), 0, "one trip")


func test_a_wall_bump_names_the_car_at_most_once_in_10_s() -> void:
	_make()
	_bump("p1")
	_run(0.1)
	eq(_ear.leads(), ["man-purple-bumps-the-wall"] as Array[String], "told")
	_run(9.0)
	_bump("p2")
	_run(0.1)
	eq(_ear.told.size(), 1, "within 10 s")
	_run(1.0)
	_bump("p2")
	_run(0.1)
	eq(_ear.leads()[-1], "man-blue-bumps-the-wall", "after 10 s")


func test_two_cars_side_by_side_for_1_s_at_most_once_in_20_s() -> void:
	_make()
	# 0.1 s of driving apart.
	var car: RallyCar = _race.sim.cars["p1"]
	_race.place_at("p1", 6.0 - 0.1 * car.speed)
	_run(0.9)
	eq(_ear.told.size(), 0, "not yet 1 s")
	_run(0.3)
	eq(_ear.leads(), ["man-theyre-side-by-side"] as Array[String], "told")
	_run(15.0)
	eq(_ear.told.size(), 1, "within 20 s")
	_run(6.0)
	eq(_ear.told.size(), 2, "after 20 s")


func test_the_last_car_two_places_up_within_6_s_is_coming_from_behind() -> void:
	_make()
	_run(5.0)
	_order(["p2", "p0", "p1"])
	_run(0.1)
	eq(_ear.leads(), ["man-blue-is-coming-from-behind"] as Array[String], "told")


func test_a_gain_over_more_than_6_s_is_not_from_behind() -> void:
	_make()
	_order(["p0", "p2", "p1"])
	_run(6.5)
	_order(["p2", "p0", "p1"])
	_run(0.5)
	eq(_count_of("man-blue-is-coming-from-behind"), 0, "too slow")


func test_two_cars_have_nobody_coming_from_behind() -> void:
	_make(2)
	_order(["p1", "p0"])
	_run(0.5)
	eq(_count_of("man-purple-is-coming-from-behind"), 0, "two cars")


func test_the_last_lap_is_told_as_the_leader_starts_it() -> void:
	_make()
	var lap := _race.sim.track.length()
	_race.place_at("p0", 2.0 * lap - 0.5)
	_run(0.5)
	eq(_count_of("woman-this-is-the-last-lap"), 0, "not yet")
	_race.place_at("p0", 2.0 * lap + 0.1)
	_run(1.0)
	eq(_count_of("woman-this-is-the-last-lap"), 1, "once")


func test_a_one_lap_race_has_no_last_lap_line() -> void:
	_make(3, 1)
	_run(1.0)
	eq(_count_of("woman-this-is-the-last-lap"), 0, "none")


func test_nothing_lesser_is_told_just_before_the_last_lap() -> void:
	_make()
	var car: RallyCar = _race.sim.cars["p0"]
	_race.place_at("p0", 2.0 * _race.sim.track.length() - 2.0 * car.speed)
	_bump("p1")
	_run(0.1)
	eq(_ear.told.size(), 0, "2 s before it")


func test_a_close_finish_is_told_on_the_last_fifth_of_the_last_lap() -> void:
	_make()
	var lap := _race.sim.track.length()
	_race.gap("p1", 0.4)
	_race.place_at("p0", 2.75 * lap)
	_run(0.5)
	eq(_count_of("man-its-going-to-be-close"), 0, "before the last fifth")
	_race.place_at("p0", 2.82 * lap)
	_run(0.5)
	eq(_count_of("man-its-going-to-be-close"), 1, "once")


func test_the_win_is_told_as_the_first_car_is_home_and_what_a_race_if_close() -> void:
	_make()
	_order(["p1", "p0", "p2"])
	_race.finish("p1", 60.0)
	_run(0.5)
	eq(_count_of("man-purple-wins"), 1, "once")
	eq(_ear.answer(), "", "second is not home")
	_race.finish("p0", 61.5)
	eq(_ear.answer(), "woman-what-a-race", "1.5 s behind")
	_race.finish("p0", 61.6)
	eq(_ear.answer(), "", "1.6 s behind")


func test_a_race_come_upon_already_won_has_no_win_line() -> void:
	_make()
	_rally.leave()
	_race.finish("p0", 60.0)
	_run(0.5)
	eq(_ear.told.size(), 0, "nothing")


func test_leaving_the_race_forgets_and_another_race_starts_anew() -> void:
	_make()
	_bump("p1")
	_run(0.1)
	var before := _ear.forgot
	_rally.leave()
	eq(_ear.forgot, before + 1, "forgotten")
	_run(0.1)
	_bump("p1")
	_run(0.1)
	eq(_count_of("man-purple-bumps-the-wall"), 2, "the new race has its own")


func test_every_line_has_its_recording_s_name() -> void:
	var slugs := Rally.slugs()
	# Man: 5 lines of 8 colors, 3 without and 4 of the count. Woman: 2 of 8 colors and 3 without.
	eq(slugs.size(), 5 * 8 + 3 + 4 + 2 * 8 + 3, "how many")
	for slug: String in ["man-teal-takes-the-lead", "man-oh-no-the-leaders-in-the-gravel", "man-count-3", "man-go",
			"woman-and-teal-takes-the-lead", "woman-but-look-out-blues-only-half-a-second-behind",
			"woman-thats-three-trips-into-the-gravel-so-far", "man-green-is-coming-from-behind"]:
		check(slugs.has(slug), slug)


func test_side_by_side_comes_half_as_often_while_somebody_is_close_behind_the_leader() -> void:
	_make()
	_race.gap("p1", 0.5)
	var car: RallyCar = _race.sim.cars["p2"]
	_race.place_at("p2", 4.0 - 0.1 * car.speed)
	_run(1.2)
	_run(38.0)
	eq(_count_of("man-theyre-side-by-side"), 1, "within 40 s")
	_run(3.0)
	eq(_count_of("man-theyre-side-by-side"), 2, "after 40 s")


func test_no_line_is_said_twice_within_20_s() -> void:
	_make()
	_bump("p1")
	_run(11.0)
	_bump("p1")
	_run(0.1)
	eq(_count_of("man-purple-bumps-the-wall"), 1, "the same line after 11 s")
	_bump("p2")
	_run(10.0)
	eq(_count_of("man-blue-bumps-the-wall"), 1, "another line")
	_bump("p1")
	_run(0.1)
	eq(_count_of("man-purple-bumps-the-wall"), 2, "after 20 s")


func test_a_new_leader_not_yet_said_is_told_again_while_it_is_true() -> void:
	_make()
	_order(["p1", "p0", "p2"])
	_race.gap("p0", 0.5)
	_ear.deaf = true
	_run(2.0)
	_ear.deaf = false
	_ear.told.clear()
	_run(0.5)
	_run(3.0)
	eq(_ear.leads(), ["man-purple-takes-the-lead"] as Array[String], "told until said, then no more")


func test_a_new_leader_not_said_3_s_after_counting_is_old_news() -> void:
	_make()
	_order(["p1", "p0", "p2"])
	_ear.deaf = true
	# Counts after 0.8 s, old 3 s later.
	_run(4.0)
	_ear.told.clear()
	_run(2.0)
	eq(_ear.told.size(), 0, "given up")


func test_a_new_leader_does_not_push_the_gravel_line_aside() -> void:
	_make()
	_ear.deaf = true
	_gravel("p0", true)
	_run(0.1)
	_order(["p1", "p0", "p2"])
	_run(1.0)
	eq(_ear.leads()[-1], "man-oh-no-the-leaders-in-the-gravel", "the gravel has its second")


func test_the_third_trip_not_yet_said_is_told_again() -> void:
	_make()
	for trip in 3:
		_ear.deaf = trip == 2
		_gravel("p2", true)
		_run(0.5)
		_gravel("p2", false)
		_run(1.5)
	_ear.deaf = false
	_ear.told.clear()
	_run(3.0)
	eq(_ear.leads(), ["woman-thats-three-trips-into-the-gravel-so-far"] as Array[String], "once")


func test_after_12_s_of_quiet_a_leader_with_somebody_right_behind_is_out_in_front() -> void:
	_make()
	_race.gap("p1", 0.5)
	_run(11.8)
	eq(_ear.told.size(), 0, "not yet 12 s")
	_run(0.4)
	eq(_ear.leads(), ["man-teal-is-out-in-front"] as Array[String], "told")
	eq(_ear.answer(), "woman-but-look-out-purples-only-half-a-second-behind", "and who is behind")


func test_quiet_with_nobody_right_behind_has_no_such_line() -> void:
	_make()
	_race.gap("p1", 1.5)
	_run(15.0)
	eq(_ear.told.size(), 0, "nothing")


func test_a_leader_still_far_ahead_is_told_again_after_20_s() -> void:
	_make()
	_race.gap("p1", 2.5)
	_run(19.0)
	eq(_count_of("man-teal-is-out-in-front"), 1, "once")
	_run(3.0)
	eq(_count_of("man-teal-is-out-in-front"), 2, "again")


func test_a_close_finish_not_yet_said_is_told_again_while_it_is_true() -> void:
	_make()
	_race.gap("p1", 0.4)
	_race.place_at("p0", 2.82 * _race.sim.track.length())
	_ear.deaf = true
	_run(0.3)
	_ear.deaf = false
	_ear.told.clear()
	_run(0.5)
	eq(_count_of("man-its-going-to-be-close"), 1, "told until said, then no more")


func test_small_things_come_only_6_s_after_the_last_sentence_began() -> void:
	_make()
	_ear.started.emit("man-go")
	_run(5.8)
	_bump("p1")
	_run(0.1)
	eq(_ear.told.size(), 0, "5.9 s after")
	_run(0.2)
	_bump("p1")
	_run(0.1)
	eq(_ear.leads(), ["man-purple-bumps-the-wall"] as Array[String], "6.2 s after")


func test_the_last_lap_line_not_yet_said_is_told_again_for_5_s() -> void:
	_make()
	_race.place_at("p0", 2.0 * _race.sim.track.length() + 0.1)
	_ear.deaf = true
	_run(2.0)
	_ear.deaf = false
	_ear.told.clear()
	_run(2.0)
	eq(_count_of("woman-this-is-the-last-lap"), 1, "told until said, then no more")
	_rally.leave()
	_ear.deaf = true
	_run(6.0)
	_ear.told.clear()
	_run(1.0)
	eq(_count_of("woman-this-is-the-last-lap"), 0, "given up after 5 s")
