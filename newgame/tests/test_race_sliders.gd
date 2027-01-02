extends "res://tests/case.gd"
## The race's sliders: their limits and steps, the saved file, the panel, and what the race takes from them.

const Readability := preload("res://tests/readability.gd")
const FakeFile := preload("res://tests/fake_race_file.gd")
const FakeGraphics := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const Start := preload("res://scripts/start.gd")
const RaceScene := preload("res://scripts/race/race_scene.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const SliderRow := preload("res://scripts/race/race_slider.gd")
const Panel_ := preload("res://scripts/race/race_sliders_panel.gd")

const PHONE := Vector2i(844, 390)
const PAGE_SIZES: Array[Vector2i] = [Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800), Vector2i(1920, 1080)]
## Rows in the order the panel shows them.
const SPEED := 0
const SIZE := 2
const JUMP := 3
const STRENGTH := 4
const HELP := 5


func _values(o: Options) -> Array[float]:
	return [o.car_speed, o.car_size, o.jump_tiles, o.driver_strength, float(o.help)]


# Twice the rules' pace, the model as drawn, a one-tile jump, half strength and Light (1) help.
func _defaults() -> Array[float]:
	return [2.0, 1.0, 1.0, 0.5, 1.0]


func _race(size := PHONE, safe: Variant = null, saved := "") -> RaceScene:
	var scene: RaceScene = (load("res://scenes/race.tscn") as PackedScene).instantiate()
	scene.safe = safe
	var screen := func() -> float: return 60.0
	scene.graphics = Graphics.new(FakeGraphics.new(), screen, Graphics.Kind.COMPUTER, FakeGpu.new())
	scene.race_file = FakeFile.new(saved)
	await mount(scene, size)
	return scene


func _open(scene: RaceScene) -> Panel_:
	scene.start_card.sliders_pressed.emit()
	await settle()
	return scene.sliders


func _press(panel: Panel_, row: int, by: int, times := 1) -> void:
	for i in times:
		(panel.plus[row] if by > 0 else panel.minus[row]).pressed.emit()


func test_an_empty_file_gives_the_defaults() -> void:
	eq(_values(Sliders.load_from(FakeFile.new())), _defaults(), "values")


func test_each_row_has_its_limits_and_steps() -> void:
	var rows: Array[SliderRow] = Sliders.every()
	eq(rows.size(), 10, "rows")
	if rows.size() != 10:
		return
	# (5-1)/0.25+1, (2-0)/0.25+1, (1-0.5)/0.1+1, (2-0.5)/0.25+1, (1-0)/0.25+1, Off Light Strong.
	var want: Array[Array] = [[17, 1.0, 5.0], [9, 0.0, 2.0], [6, 0.5, 1.0], [7, 0.5, 2.0], [5, 0.0, 1.0],
		[3, 0.0, 2.0]]
	# Laps, Camera and Camera tilt, the last three, are in test_race_settings.gd.
	for i in want.size():
		var v: PackedFloat64Array = rows[i].values
		eq([v.size(), v[0], v[v.size() - 1]], want[i], "row %d" % i)


func test_a_press_moves_one_step_and_stops_at_the_ends() -> void:
	var scene := await _race(PHONE, null, '{"car_speed": 1}')
	var panel := await _open(scene)
	var file := scene.race_file as FakeFile
	_press(panel, SPEED, -1)
	eq(Sliders.load_from(file).car_speed, 1.0, "stays at the least")
	_press(panel, SPEED, 1)
	eq(Sliders.load_from(file).car_speed, 1.25, "one step")
	_press(panel, SPEED, 1, 30)
	eq(Sliders.load_from(file).car_speed, 5.0, "stays at the most")
	_press(panel, HELP, 1)
	eq(panel.shown[HELP].text, "Strong", "help words")


func test_a_saved_choice_comes_back() -> void:
	var file := FakeFile.new()
	var o := Options.new()
	o.car_speed = 2.25
	o.car_size = 0.7
	o.jump_tiles = 1.75
	o.driver_strength = 0.0
	o.help = 0
	Sliders.save(o, file)
	check(file.text.begins_with("{"), "written: '%s'" % file.text)
	eq(_values(Sliders.load_from(file)), [2.25, 0.7, 1.75, 0.0, 0.0] as Array[float], "read back")


func test_a_bad_file_or_a_value_out_of_range_gives_the_default() -> void:
	for text: String in ["not json", "[1, 2]", "",
			'{"car_speed": 5.1, "car_size": 0.4, "jump_tiles": "2", "driver_strength": -0.1, "help": 3}',
			'{"car_speed": 0.9, "car_size": 1.1, "jump_tiles": 2.5, "driver_strength": true, "help": null}']:
		eq(_values(Sliders.load_from(FakeFile.new(text))), _defaults(), "from '%s'" % text)
	var one := Sliders.load_from(FakeFile.new('{"car_speed": 9, "jump_tiles": 2}'))
	eq(_values(one), [2.0, 1.0, 2.0, 0.5, 1.0] as Array[float], "the good one is kept")


func test_the_file_on_the_device_is_read_as_it_stands() -> void:
	eq(RaceFile.new().path, "user://race.json", "the player's file")
	var saved := RaceFile.new("res://tests/fixtures/graphics_saved.json")
	eq(saved.read().strip_edges(), '{"high_fps": true}', "content")
	eq(RaceFile.new("res://tests/fixtures/no_such_file.json").read(), "", "missing")


func test_the_sliders_open_from_the_start_card_and_back_returns() -> void:
	var scene := await _race()
	eq(scene.start_card.title.text, "Rally", "the card's title")
	var panel := await _open(scene)
	eq(scene.phase, RaceScene.Phase.SLIDERS, "open")
	check(panel.visible and not scene.start_card.visible, "the panel in place of the card")
	var heard := [0]
	scene.back_requested.connect(func() -> void: heard[0] += 1)
	panel.back.pressed.emit()
	eq(scene.phase, RaceScene.Phase.CARD, "Back returns")
	check(scene.start_card.visible and not panel.visible, "the card again")
	eq(heard[0], 0, "the race page stays")


func test_the_apps_back_and_escape_go_to_the_start_card_first() -> void:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	var screen := func() -> float: return 60.0
	page.graphics = Graphics.new(FakeGraphics.new(), screen, Graphics.Kind.COMPUTER, FakeGpu.new())
	page.results = SpeedResults.new(FakeResults.new())
	await mount(page, PHONE)
	for way: String in ["app", "escape"]:
		page.open("race")
		var scene := page.current as RaceScene
		await _open(scene)
		if way == "app":
			page.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		else:
			var key := InputEventKey.new()
			key.keycode = KEY_ESCAPE
			key.physical_keycode = KEY_ESCAPE
			key.pressed = true
			page.get_viewport().push_input(key)
		await settle()
		eq(page.current, scene, "%s: still the race page" % way)
		eq(scene.phase, RaceScene.Phase.CARD, "%s: on the start card" % way)
		page.go_back()
		eq(page.current, null, "%s: Back again leaves" % way)


func test_a_change_is_saved_at_once_and_reset_brings_the_defaults() -> void:
	var scene := await _race()
	var options := Options.new()
	options.laps = 2
	options.car_speed = 1.0
	scene.use_options(options)
	var panel := await _open(scene)
	_press(panel, SPEED, 1, 2)
	_press(panel, STRENGTH, -1)
	var file := scene.race_file as FakeFile
	eq(_values(Sliders.load_from(file)), [1.5, 1.0, 1.0, 0.25, 1.0] as Array[float], "saved")
	eq(panel.shown[SPEED].text, "1.5", "speed shown")
	eq(panel.shown[STRENGTH].text, "25%", "strength shown")
	panel.reset.pressed.emit()
	eq(panel.shown[SPEED].text, "2", "speed after Reset")
	eq(_values(Sliders.load_from(file)), _defaults(), "the defaults are saved")
	panel.back.pressed.emit()
	eq(scene.session.sim.settings.laps, 5, "Reset brings the laps back too")


func test_the_values_reach_the_next_race_and_size_is_only_the_picture() -> void:
	var scene := await _race(PHONE, null, '{"car_speed": 1}')
	var panel := await _open(scene)
	_press(panel, SPEED, 1)
	_press(panel, SIZE, -1, 2)
	eq(panel.shown[SIZE].text, "80%", "size shown")
	# Drawn a tenth under the setting: 80% x 0.9 = 0.72.
	check(is_equal_approx(scene.world.cars["you"].basis.get_scale().x, 0.72), "seen at once: %s"
		% scene.world.cars["you"].basis.get_scale())
	_press(panel, JUMP, 1)
	_press(panel, STRENGTH, 1)
	_press(panel, HELP, 1)
	panel.back.pressed.emit()
	scene.start_card.start_pressed.emit()
	var rules := scene.session.sim.settings
	eq([rules.speed, rules.jump_tiles, rules.help], [1.25, 1.25, 2], "the rules")
	eq(rules.car_size, 1.0, "the rules' car size")
	eq(scene.session.drivers["cpu1"].strength, 0.75, "the drivers")
	var line := scene.session.start_line()
	for part: String in ["car speed 1.25", "car size 0.80", "jump length 1.25", "driver strength 0.75",
			"steering help strong"]:
		check(line.contains(part), "%s not in '%s'" % [part, line])


func test_a_saved_choice_is_used_when_the_page_opens() -> void:
	var scene := await _race(PHONE, null, '{"car_speed": 3, "car_size": 0.6}')
	eq(scene.session.sim.settings.speed, 3.0, "speed")
	# 0.6 x 0.9 = 0.54.
	check(is_equal_approx(scene.world.cars["you"].basis.get_scale().x, 0.54), "car size")


func _key(scene: RaceScene, code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		scene.get_viewport().push_input(e)
	await settle()


func test_keys_a_pad_and_a_click_change_the_values() -> void:
	var scene := await _race(PHONE, null, '{"car_speed": 1}')
	var panel := await _open(scene)
	var viewport := scene.get_viewport()
	eq(viewport.gui_get_focus_owner(), panel.minus[SPEED], "focus for a remote")
	await _key(scene, KEY_DOWN)
	await _key(scene, KEY_RIGHT)
	# The second row, under "Car speed", is "Bump strength".
	eq(viewport.gui_get_focus_owner(), panel.plus[1], "down and right")
	await _key(scene, KEY_UP)
	await _key(scene, KEY_ENTER)
	eq(panel.shown[SPEED].text, "1.25", "Enter on the speed's plus")
	for down: bool in [true, false]:
		var pad := InputEventJoypadButton.new()
		pad.button_index = JOY_BUTTON_A
		pad.pressed = down
		viewport.push_input(pad)
	await settle()
	eq(panel.shown[SPEED].text, "1.5", "the pad's A")
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = panel.minus[SPEED].get_global_rect().get_center()
		click.pressed = down
		viewport.push_input(click)
	await settle()
	eq(panel.shown[SPEED].text, "1.25", "a click or tap on minus")
	await _key(scene, KEY_UP)
	eq(viewport.gui_get_focus_owner(), panel.reset, "up from the first row")


func _targets(panel: Panel_) -> Array[Control]:
	var out: Array[Control] = [panel.title, panel.reset, panel.back]
	out.append_array(panel.names)
	out.append_array(panel.shown)
	out.append_array(panel.minus)
	out.append_array(panel.plus)
	return out


func _check_fits(scene: RaceScene, size: Vector2i, safe: Rect2, what: String) -> void:
	var r: Dictionary = Readability.check(scene.sliders, Vector2(size))
	eq(r.faults, [] as Array[String], "faults %s" % what)
	var all := _targets(scene.sliders)
	# The title, Reset, Back, and ten names, values, minus and plus.
	eq(all.size(), 43, "things %s" % what)
	for i in all.size():
		check(safe.grow(0.5).encloses(all[i].get_global_rect()), "%s outside %s" % [all[i].name, what])
		if all[i] is Button:
			check(all[i].size.y >= 48.0, "%s %.1f px high %s" % [all[i].name, all[i].size.y, what])
		for j in range(i + 1, all.size()):
			check(not all[i].get_global_rect().intersects(all[j].get_global_rect()),
				"%s runs into %s %s" % [all[i].name, all[j].name, what])


# The longest words each row can show: the top of every row, then the middle of the jump ("1.25 tiles").
func test_the_panel_reads_and_fits_at_every_size_and_beside_a_notch() -> void:
	var cases: Array[Array] = []
	for size in PAGE_SIZES:
		cases.append([size, Rect2(Vector2.ZERO, size), null])
	var notched := Rect2(47, 0, 750, 369)
	cases.append([PHONE, notched, notched])
	for case_: Array in cases:
		var scene := await _race(case_[0], case_[2])
		var panel := await _open(scene)
		_check_fits(scene, case_[0], case_[1], "%s %s at the start" % [case_[0], case_[1]])
		for row in 9:
			_press(panel, row, 1, 20)
		_press(panel, SPEED, -1)
		_press(panel, JUMP, -1, 3)
		await settle()
		eq([panel.shown[SPEED].text, panel.shown[JUMP].text], ["4.75", "1.25 tiles"], "long values")
		_check_fits(scene, case_[0], case_[1], "%s %s with long values" % [case_[0], case_[1]])
		unmount()
