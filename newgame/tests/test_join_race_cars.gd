## The host's party race, the cars: who gets a car and which seat, how a car steers, and what a start, a repeat and a
## stop do to the cars. The cars are compared with a RaceSession the test drives itself with the inputs the rules say
## the host must feed. What each phone is sent is in test_join_race_phones.gd.
extends "res://tests/join_race_case.gd"


func test_the_first_four_connected_seats_in_seat_order_get_the_cars() -> void:
	_join([5, 3, 1, 2, 4])
	eq(race.start(_short(), SEED), true, "started")
	eq(_ids(), ["s1", "s2", "s3", "s4"] as Array[String], "the cars")
	_picture(100)
	eq(_last(5).get("phase"), "wait", "the fifth phone")


func test_a_seat_kept_for_a_gone_phone_gets_no_car() -> void:
	_join([1, 2, 3, 4, 5])
	race.gone(2)
	race.start(_short(), SEED)
	eq(_ids(), ["s1", "s3", "s4", "s5"] as Array[String], "seat 2 is passed over")


func test_one_phone_races_three_computer_cars_and_two_race_alone() -> void:
	_join([2])
	race.start(_short(), SEED)
	eq([race.session.sim.cars.size(), race.session.drivers.size()], [4, 3], "one phone")
	_picture(100)
	eq(_last(2).get("of"), 4.0, "of four cars")
	_join([3])
	race.start(_short(), SEED)
	eq([race.session.sim.cars.size(), race.session.drivers.size()], [2, 0], "two phones")


func test_no_phone_no_race() -> void:
	eq(race.start(_short(), SEED), false, "not started")
	check(race.session == null, "no session")


func test_each_car_has_its_seat_color_or_the_lowest_free_one() -> void:
	_join([1, 2, 5, 6])
	race.start(_short(), SEED)
	var colors: Array[int] = []
	for player in race.session.players:
		colors.append(player.color)
	eq(colors, [0, 1, 2, 3] as Array[int], "colors")


func test_the_newest_input_of_a_seat_steers_its_car() -> void:
	var reference := _racing()
	race.input(1, 1.0)
	race.input(1, -1.0)
	race.input(2, 1.0)
	reference.set_input("s1", Steer.Kind.LEFT)
	reference.set_input("s2", Steer.Kind.RIGHT)
	_picture(100)
	reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "left and right")


func _after_silence(silent_ms: int, held: Steer.Kind) -> void:
	var reference := _racing()
	race.input(1, -1.0)
	_picture(0)
	reference.set_input("s1", held)
	_picture(silent_ms)
	reference.run_for(silent_ms / 1000.0)
	eq(_spots(race.session), _spots(reference), "%d ms after the input" % silent_ms)


func test_the_input_still_holds_499_ms_after_it() -> void:
	_after_silence(499, Steer.Kind.LEFT)


func test_the_car_goes_straight_500_ms_after_the_last_input() -> void:
	_after_silence(500, Steer.Kind.NONE)


func test_straight_and_left_differ_in_six_steps() -> void:
	var reference := _racing()
	var other := _reference()
	for i in COUNTDOWN_PICTURES:
		other.run_for(0.1)
	reference.set_input("s1", Steer.Kind.LEFT)
	reference.run_for(0.1)
	other.run_for(0.1)
	check(_spots(reference) != _spots(other), "the two checks above can tell left from straight")


func test_values_other_than_minus_one_zero_and_one_change_nothing() -> void:
	var reference := _racing()
	race.input(1, -1.0)
	reference.set_input("s1", Steer.Kind.LEFT)
	_picture(100)
	race.input(1, 0.5)
	_picture(100)
	# A call each: one call makes up 0.1 s at most.
	reference.run_for(0.1)
	reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "still left")


func test_a_seat_without_a_car_changes_nothing() -> void:
	var reference := _racing()
	_join([3])
	race.input(3, -1.0)
	race.input(7, 1.0)
	race.gone(8)
	_picture(100, 3)
	for i in 3:
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "the cars")
	eq(_last(3).get("phase"), "wait", "the late joiner")
	eq(_ids(), ["s1", "s2"] as Array[String], "no new car")


func test_a_gone_phone_is_driven_by_the_computer_until_its_first_input_back() -> void:
	var reference := _racing()
	race.gone(1)
	reference.set_away("s1", true)
	_picture(100, 3)
	race.joined(1, 1)
	_picture(100, 3)
	for i in 6:
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "back but silent: still the computer")
	race.input(1, -1.0)
	reference.set_away("s1", false)
	reference.set_input("s1", Steer.Kind.LEFT)
	_picture(100, 3)
	for i in 3:
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "the player steers again")


func test_a_new_player_on_a_gone_seat_gets_no_car_and_the_player_keeps_it_on_another_seat() -> void:
	var reference := _racing()
	race.gone(1)
	reference.set_away("s1", true)
	race.joined(1, 9)
	race.input(1, -1.0)
	_picture(100, 3)
	for i in 3:
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "a stranger steers nothing")
	eq(_last(1).get("phase"), "wait", "and waits")
	race.joined(6, 1)
	race.input(6, 1.0)
	reference.set_away("s1", false)
	reference.set_input("s1", Steer.Kind.RIGHT)
	_picture(100, 3)
	for i in 3:
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "the same player on seat 6 steers s1")
	eq(_last(6).get("phase"), "race", "and sees the race")


func _scripted(held: Array[float]) -> Array[Vector2]:
	var other := HostRace.new(_take)
	other.joined(1, 1)
	other.joined(2, 2)
	other.start(_short(), SEED)
	for i in 90:
		other.input(1, held[(i / 7) % held.size()])
		other.input(2, held[(i / 11) % held.size()])
		other.step(50)
	return _spots(other.session)


func test_the_same_inputs_at_the_same_steps_give_the_same_race() -> void:
	var held: Array[float] = [0.0, 1.0, 0.0, -1.0]
	eq(_scripted(held), _scripted(held), "twice the same")
	check(_scripted(held) != _scripted([0.0] as Array[float]), "and the inputs do matter")


func test_again_picks_the_cars_anew_and_keeps_the_seats() -> void:
	_join([1, 2, 3, 4, 5])
	race.start(_short(), SEED)
	race.gone(2)
	race.start(_short(), SEED + 1)
	eq(_ids(), ["s1", "s3", "s4", "s5"] as Array[String], "the gone seat is out, the waiting one is in")


func test_start_twice_at_once_starts_one_race() -> void:
	_join([1, 2])
	eq(race.start(_short(), SEED), true, "started")
	var first := race.session
	eq(race.start(_short(), SEED + 1), false, "the second changes nothing")
	check(race.session == first, "the same race")


func test_again_after_the_race_is_over_starts_a_new_one() -> void:
	_join([1, 2])
	race.start(_short(), SEED)
	var first := race.session
	for i in 20000:
		if race.session.race_over():
			break
		race.session.run_for(0.25)
	check(race.session.race_over(), "over")
	_picture(100)
	eq(race.start(_short(), SEED + 1), true, "again")
	check(race.session != first, "a new race")
