extends "res://tests/case.gd"
## The "Bump strength" setting: its start value, the saved file, Reset and what the race's rules take from it.

const FakeFile := preload("res://tests/fake_race_file.gd")
const FakeGraphics := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const Graphics := preload("res://scripts/graphics.gd")
const RaceScene := preload("res://scripts/race/race_scene.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const SliderRow := preload("res://scripts/race/race_slider.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")

const PHONE := Vector2i(844, 390)
## The panel's second row, under "Car speed".
const ROW := 1


func _loaded(text: String) -> float:
	return Sliders.load_from(FakeFile.new(text)).bump_strength


func _race(saved: String) -> RaceScene:
	var scene: RaceScene = (load("res://scenes/race.tscn") as PackedScene).instantiate()
	var screen := func() -> float: return 60.0
	scene.graphics = Graphics.new(FakeGraphics.new(), screen, Graphics.Kind.COMPUTER, FakeGpu.new())
	scene.race_file = FakeFile.new(saved)
	await mount(scene, PHONE)
	return scene


func test_the_rules_have_no_kick_unless_a_race_asks() -> void:
	eq(RallySettings.new().kick_strength, 0.0, "the rules' default")


func test_a_new_player_and_a_file_from_before_start_at_one_and_a_half() -> void:
	eq(Options.new().bump_strength, 1.5, "a new race")
	eq(_loaded(""), 1.5, "no file")
	eq(_loaded('{"car_speed": 3, "car_size": 0.6, "help": 2, "laps": 7}'), 1.5, "saved before this setting")


func test_the_row_is_under_car_speed_from_zero_to_two_in_quarters() -> void:
	var row: SliderRow = Sliders.every()[ROW]
	eq([row.key, row.words], ["bump_strength", "Bump strength"], "the row")
	# (2-0)/0.25+1 = 9 steps.
	eq(Array(row.values), [0.0, 0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0], "steps")
	eq(Array(row.texts), ["0", "0.25", "0.5", "0.75", "1", "1.25", "1.5", "1.75", "2"], "as shown")


func test_the_choice_is_saved_and_comes_back() -> void:
	var file := FakeFile.new()
	var o := Options.new()
	o.bump_strength = 1.75
	Sliders.save(o, file)
	var written: Dictionary = JSON.parse_string(file.text)
	eq(written.get("bump_strength"), 1.75, "in the file")
	eq(Sliders.load_from(file).bump_strength, 1.75, "read back")
	eq(_loaded('{"bump_strength": 0}'), 0.0, "none at all is a choice")


func test_a_broken_value_means_the_start_value() -> void:
	for value: String in ['"2"', "true", "null", "2.25", "-0.25", "[1]"]:
		eq(_loaded('{"bump_strength": %s, "laps": 7}' % value), 1.5, "from " + value)


func test_the_race_takes_the_strength_and_clamps_it() -> void:
	# A saved 1.5 reaches the rules; a value set past an end is held at that end.
	var scene := await _race('{"bump_strength": 1.5}')
	eq(scene.session.sim.settings.kick_strength, 1.5, "saved")
	for spec: Array in [[3.0, 2.0], [-1.0, 0.0], [0.0, 0.0]]:
		var o := Options.new()
		o.bump_strength = spec[0]
		scene.use_options(o)
		eq(scene.session.sim.settings.kick_strength, spec[1], "from %s" % spec[0])


func test_the_panels_row_steps_and_reset_brings_the_start_value_back() -> void:
	var scene := await _race('{"bump_strength": 0.5}')
	scene.start_card.sliders_pressed.emit()
	await settle()
	var panel := scene.sliders
	eq([panel.names[ROW].text, panel.shown[ROW].text], ["Bump strength", "0.5"], "the row")
	panel.plus[ROW].pressed.emit()
	eq(Sliders.load_from(scene.race_file).bump_strength, 0.75, "one step, saved")
	panel.reset.pressed.emit()
	eq(panel.shown[ROW].text, "1.5", "shown after Reset")
	eq(Sliders.load_from(scene.race_file).bump_strength, 1.5, "saved after Reset")
	panel.back.pressed.emit()
	scene.start_card.start_pressed.emit()
	eq(scene.session.sim.settings.kick_strength, 1.5, "the next race")
