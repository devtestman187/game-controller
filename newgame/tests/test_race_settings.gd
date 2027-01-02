extends "res://tests/case.gd"
## The race's Laps, Camera and Camera tilt settings: their choices, the saved file and Reset.

const FakeFile := preload("res://tests/fake_race_file.gd")
const FakeGraphics := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Style := preload("res://scripts/style.gd")
const RaceScene := preload("res://scripts/race/race_scene.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const SliderRow := preload("res://scripts/race/race_slider.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")

const PHONE := Vector2i(844, 390)


# Laps, camera (Near 0, Far 1, Behind 2) and tilt in degrees.
func _values(o: Options) -> Array[float]:
	return [float(o.laps), float(o.camera_view), o.camera_tilt_deg]


func _loaded(text: String) -> Array[float]:
	return _values(Sliders.load_from(FakeFile.new(text)))


func test_the_start_values_are_five_laps_near_and_fifty_degrees() -> void:
	eq(_values(Options.new()), [5.0, 0.0, 50.0] as Array[float], "a new race")
	eq(_loaded(""), [5.0, 0.0, 50.0] as Array[float], "no file")


func test_the_ten_rows_stand_left_column_then_right() -> void:
	var keys: Array[String] = []
	for row in Sliders.every():
		keys.append(row.key)
	eq(keys, ["car_speed", "bump_strength", "car_size", "jump_tiles", "driver_strength", "help", "laps", "camera_view",
		"camera_tilt_deg", "drift"] as Array[String], "rows")


func test_laps_camera_and_tilt_have_their_words_and_choices() -> void:
	var rows: Array[SliderRow] = Sliders.every()
	eq(rows.size(), 10, "rows")
	if rows.size() != 10:
		return
	var got: Array = []
	for row: SliderRow in rows.slice(6):
		got.append([row.words, Array(row.values), Array(row.texts)])
	# 45 to 80 in steps of 5 is (80-45)/5+1 = 8 steps.
	eq(got, [
		["Laps", [3.0, 5.0, 7.0, 10.0], ["3", "5", "7", "10"]],
		["Camera", [0.0, 1.0, 2.0], ["Near", "Far", "Behind"]],
		["Camera tilt", [45.0, 50.0, 55.0, 60.0, 65.0, 70.0, 75.0, 80.0],
			["45°", "50°", "55°", "60°", "65°", "70°", "75°", "80°"]],
		["Drift", [0.0, 1.0], ["Old", "New"]],
	], "words and choices")


func test_both_of_the_games_fonts_have_the_degree_sign() -> void:
	# U+00B0 is the degree sign.
	check(Style.title_font().has_char(0x00B0), "the title font")
	check(Style.number_font().has_char(0x00B0), "the number font")


func test_the_three_choices_are_saved_and_come_back() -> void:
	var file := FakeFile.new()
	var o := Options.new()
	o.laps = 10
	o.camera_view = CameraAbove.View.BEHIND
	o.camera_tilt_deg = 65.0
	Sliders.save(o, file)
	var written: Dictionary = JSON.parse_string(file.text)
	eq([written.get("laps"), written.get("camera_view"), written.get("camera_tilt_deg")], [10.0, 2.0, 65.0],
		"in the file")
	eq(_values(Sliders.load_from(file)), [10.0, 2.0, 65.0] as Array[float], "read back")


# Laps and camera are picks: only one of them counts. The tilt is a range from 45 to 80.
func test_a_bad_value_means_its_own_start_value_and_the_others_are_kept() -> void:
	var cases: Array[Array] = [
		['"laps": 4, "camera_view": 1, "camera_tilt_deg": 65', [5.0, 1.0, 65.0]],
		['"laps": "7", "camera_view": 1, "camera_tilt_deg": 65', [5.0, 1.0, 65.0]],
		['"laps": 7, "camera_view": 1.4, "camera_tilt_deg": 65', [7.0, 0.0, 65.0]],
		['"laps": 7, "camera_view": 3, "camera_tilt_deg": 65', [7.0, 0.0, 65.0]],
		['"laps": 7, "camera_view": "Far", "camera_tilt_deg": 65', [7.0, 0.0, 65.0]],
		['"laps": 7, "camera_view": 1, "camera_tilt_deg": 35', [7.0, 1.0, 50.0]],
		['"laps": 7, "camera_view": 1, "camera_tilt_deg": 85', [7.0, 1.0, 50.0]],
		['"laps": 7, "camera_view": 1, "camera_tilt_deg": null', [7.0, 1.0, 50.0]],
		['"camera_view": 2', [5.0, 2.0, 50.0]],
		['"camera_tilt_deg": 40', [5.0, 0.0, 50.0]],
		['"camera_tilt_deg": 45', [5.0, 0.0, 45.0]],
		['"camera_tilt_deg": 80', [5.0, 0.0, 80.0]],
	]
	for case_: Array in cases:
		eq(_loaded("{%s}" % case_[0]), Array(case_[1], TYPE_FLOAT, "", null), "from %s" % case_[0])


func test_a_file_from_before_keeps_its_choices() -> void:
	var o := Sliders.load_from(FakeFile.new(
		'{"car_speed": 3, "car_size": 0.6, "jump_tiles": 1.5, "driver_strength": 0.25, "help": 2, "laps": 7}'))
	eq([o.car_speed, o.car_size, o.jump_tiles, o.driver_strength, o.help], [3.0, 0.6, 1.5, 0.25, 2], "kept")
	eq(_values(o), [7.0, 0.0, 50.0] as Array[float], "laps kept, the new ones at their start")


func test_reset_brings_back_all_eight() -> void:
	var scene: RaceScene = (load("res://scenes/race.tscn") as PackedScene).instantiate()
	var screen := func() -> float: return 60.0
	scene.graphics = Graphics.new(FakeGraphics.new(), screen, Graphics.Kind.COMPUTER, FakeGpu.new())
	var file := FakeFile.new('{"car_speed": 3, "car_size": 0.6, "jump_tiles": 1.5, "driver_strength": 0.25, '
		+ '"help": 2, "laps": 10, "camera_view": 2, "camera_tilt_deg": 70}')
	scene.race_file = file
	await mount(scene, PHONE)
	scene.start_card.sliders_pressed.emit()
	await settle()
	scene.sliders.reset.pressed.emit()
	var o := Sliders.load_from(file)
	eq([o.car_speed, o.car_size, o.jump_tiles, o.driver_strength, o.help], [2.0, 1.0, 1.0, 0.5, 1], "the first five")
	eq(_values(o), [5.0, 0.0, 50.0] as Array[float], "laps, camera and tilt")
