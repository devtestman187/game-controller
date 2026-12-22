extends "res://tests/case.gd"
## The pace a race starts at, the laps a host can choose and how they are saved, and the long stop that grows with a
## long race.

const Options := preload("res://scripts/race/race_options.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const FakeFile := preload("res://tests/fake_race_file.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const DriverRace := preload("res://tests/rally/driver_race.gd")


func _loop_a_lap() -> float:
	var track: RallyTrack = RallyTrack.by_id("loop_a")
	return track.length()


func test_a_new_player_drives_at_car_speed_two_for_five_laps() -> void:
	eq([Options.new().car_speed, Options.new().laps], [2.0, 5], "speed and laps")
	var loaded := Sliders.load_from(FakeFile.new())
	eq([loaded.car_speed, loaded.laps], [2.0, 5], "from an empty file")


func test_a_saved_speed_still_wins() -> void:
	eq(Sliders.load_from(FakeFile.new('{"car_speed": 1}')).car_speed, 1.0, "saved speed")


func test_each_lap_choice_is_saved_and_read_back() -> void:
	for laps: int in [3, 5, 7, 10]:
		var file := FakeFile.new()
		var options := Options.new()
		options.laps = laps
		Sliders.save(options, file)
		eq(Sliders.load_from(file).laps, laps, "laps %d from '%s'" % [laps, file.text])


func test_a_saved_lap_count_that_is_no_choice_gives_five() -> void:
	for text: String in ['{"laps": 4}', '{"laps": 11}', '{"laps": 0}', '{"laps": "7"}', '{"laps": 7.5}']:
		eq(Sliders.load_from(FakeFile.new(text)).laps, 5, "from '%s'" % text)


# 150 s was made for 5 laps of loop A, about 174 tiles (5 of 34.8).
func test_five_laps_of_loop_a_or_fewer_keep_the_150_s_stop() -> void:
	var lap := _loop_a_lap()
	for laps: int in [1, 3, 5]:
		eq(Rules.hard_stop_s(laps, lap), 150.0, "%d laps" % laps)


# Twice the distance, twice the time: 150 s * 348 / 174 = 300 s.
func test_ten_laps_of_loop_a_stop_at_about_twice_the_time() -> void:
	var got: float = Rules.hard_stop_s(10, _loop_a_lap())
	check(got > 297.0 and got < 301.0, "got %.1f s, want about 300" % got)


func test_a_slow_car_finishes_ten_laps_of_loop_a() -> void:
	_runs_all_ten("loop_a")


func test_a_slow_car_finishes_ten_laps_of_loop_b() -> void:
	_runs_all_ten("loop_b")


func _runs_all_ten(track_id: String) -> void:
	var rules := RallySettings.new()
	rules.laps = 10
	rules.speed = 1.0
	var race := DriverRace.new([0.5], 3, rules, track_id)
	while not race.sim.race_over():
		race.step()
	var car: RallyCar = race.sim.cars["c0"]
	eq(car.laps_completed, 10, "laps on %s, stopped at %.1f s" % [track_id, race.sim.race_time_s])
