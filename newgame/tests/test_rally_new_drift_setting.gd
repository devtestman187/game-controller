extends "res://tests/case.gd"
## The "Drift" setting, "Old" or "New": its start, the saved file, and that a race's cars and record follow it.

const Options := preload("res://scripts/race/race_options.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const FakeFile := preload("res://tests/fake_race_file.gd")
const Session := preload("res://scripts/race/race_session.gd")
const Sim := preload("res://scripts/rally/rally_sim.gd")
const Settings := preload("res://scripts/rally/rally_settings.gd")
const Slot := preload("res://scripts/rally/rally_slot.gd")
const Driver := preload("res://scripts/rally/rally_driver.gd")
const Track := preload("res://scripts/rally/rally_track.gd")
const Steer := preload("res://scripts/rally/steer.gd")


func test_the_row_offers_old_and_new_and_starts_old() -> void:
	eq(Options.new().drift, 0, "a new race")
	var row := Sliders.every()[-1]
	eq([row.key, row.words, Array(row.texts), row.picks_only], ["drift", "Drift", ["Old", "New"], true], "the row")
	eq(Sliders.load_from(FakeFile.new('{"laps": 7}')).drift, 0, "a file from before")
	eq(Sliders.load_from(FakeFile.new('{"drift": 0.4}')).drift, 0, "between the two")


func test_the_choice_is_saved_and_comes_back() -> void:
	var file := FakeFile.new()
	var options := Options.new()
	options.drift = 1
	Sliders.save(options, file)
	var written: Dictionary = JSON.parse_string(file.text)
	eq(written.get("drift"), 1.0, "in the file")
	eq(Sliders.load_from(file).drift, 1, "read back")


func test_the_sessions_rules_follow_the_choice() -> void:
	var options := Options.new()
	check(not Session._settings_from(options).new_drift, "Old")
	options.drift = 1
	check(Session._settings_from(options).new_drift, "New")
	check(not Settings.new().new_drift, "the rules' default")


func test_every_car_of_a_new_race_has_it_and_computer_cars_drive_on() -> void:
	var settings := Settings.new()
	settings.new_drift = true
	settings.speed = 2.0
	var slots: Array[Slot] = []
	var drivers: Array[Driver] = []
	for i in 4:
		slots.append(Slot.new("c%d" % i, Slot.Kind.CPU))
		drivers.append(Driver.new("c%d" % i, 0.5, 10 + i))
	var track := Track.by_id("loop_b")
	var sim := Sim.new(track, slots, settings, Sim.seeded_draw(3))
	check(sim.cars.values().all(func(c: Sim.RallyCar) -> bool: return c.new_drift != null), "each car")
	for step in 900:
		var inputs: Dictionary[String, Steer.Kind] = {}
		for driver in drivers:
			inputs[driver.car_id] = driver.steer(sim)
		sim.step(1.0 / 60.0, inputs)
	# 15 s at 3.36 tiles/s is 50 tiles; half of it is far from standing still.
	for id: String in sim.cars:
		check(sim.cars[id].race_distance(track) > 25.0, "%s drove %s" % [id, sim.cars[id].race_distance(track)])
	settings.new_drift = false
	var old := Sim.new(track, slots, settings, Sim.seeded_draw(3))
	check(old.cars.values().all(func(c: Sim.RallyCar) -> bool: return c.new_drift == null), "none with Old")
