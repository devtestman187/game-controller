extends "res://tests/case.gd"
## The settings panel's nine rows: a column of five and one of four, what a child can hit and read, the walk with a remote or pad,
## and the camera that moves behind it.

const Readability := preload("res://tests/readability.gd")
const FakeFile := preload("res://tests/fake_race_file.gd")
const FakeGraphics := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const Graphics := preload("res://scripts/graphics.gd")
const RaceScene := preload("res://scripts/race/race_scene.gd")
const RaceCamera := preload("res://scripts/race/race_camera.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const Panel_ := preload("res://scripts/race/race_sliders_panel.gd")

## The smallest phone: its safe area, beside a notch.
const PHONE := Vector2i(844, 390)
const PHONE_SAFE := Rect2(47, 0, 750, 369)
const TABLET := Vector2i(1024, 768)
## Rows in the order of the panel: the left column, then the right.
const LAPS := 6
const CAMERA := 7
const TILT := 8
## The left column's rows; the right column starts at this index and has one fewer.
const LEFT := 5
## The words' and the title's size before there were two columns: 0.055 and 0.08 of the safe height (369 and 768).
const PHONE_TEXT_PX := 20
const PHONE_TITLE_PX := 30
const TABLET_TEXT_PX := 42
const TABLET_TITLE_PX := 61
## The least a finger can hit.
const TOUCH_PX := 48.0
const INK := Color("241c3a")
const GREY_INK := Color("666666")
const SIDES: Array[Side] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]


func _race(saved := "", size := PHONE, safe: Variant = PHONE_SAFE) -> RaceScene:
	var scene: RaceScene = (load("res://scenes/race.tscn") as PackedScene).instantiate()
	scene.safe = safe
	var screen := func() -> float: return 60.0
	scene.graphics = Graphics.new(FakeGraphics.new(), screen, Graphics.Kind.COMPUTER, FakeGpu.new())
	scene.race_file = FakeFile.new(saved)
	await mount(scene, size)
	return scene


## The open panel, or null when it has not its nine rows.
func _open(scene: RaceScene) -> Panel_:
	scene.start_card.sliders_pressed.emit()
	await settle()
	eq(scene.sliders.minus.size(), 10, "rows in the panel")
	return scene.sliders if scene.sliders.minus.size() == 9 else null


func _key(scene: RaceScene, code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		scene.get_viewport().push_input(e)
	await settle()


func _click(scene: RaceScene, b: Button) -> void:
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = b.get_global_rect().get_center()
		click.pressed = down
		scene.get_viewport().push_input(click)
	await settle()


func _buttons(panel: Panel_) -> Array[Button]:
	var out: Array[Button] = [panel.reset, panel.back]
	out.append_array(panel.minus)
	out.append_array(panel.plus)
	return out


func _labels(panel: Panel_) -> Array[Label]:
	var out: Array[Label] = [panel.title]
	out.append_array(panel.names)
	out.append_array(panel.shown)
	return out


func _check_sizes(panel: Panel_, safe: Rect2, text_px: int, title_px: int) -> void:
	var things: Array[Control] = []
	things.append_array(_buttons(panel))
	things.append_array(_labels(panel))
	# Reset, Back, 9 minus, 9 plus, the title, 9 names and 9 values.
	eq(things.size(), 39, "things")
	for i in things.size():
		var box := things[i].get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s %s outside %s" % [things[i].name, box, safe])
		for j in range(i + 1, things.size()):
			check(not box.intersects(things[j].get_global_rect()),
				"%s runs into %s" % [things[i].name, things[j].name])
	for b in _buttons(panel):
		check(b.size.x >= TOUCH_PX and b.size.y >= TOUCH_PX, "%s is %s" % [b.name, b.size])
	for l in _labels(panel):
		var want := title_px if l == panel.title else text_px
		check(l.get_theme_font_size("font_size") >= want,
			"%s text %d px, today %d" % [l.name, l.get_theme_font_size("font_size"), want])
	for b: Button in [panel.reset, panel.back]:
		check(b.get_theme_font_size("font_size") >= text_px, "%s text" % b.name)
	for b: Button in panel.minus + panel.plus:
		check(b.get_theme_font_size("font_size") >= title_px, "%s sign" % b.name)
	var card := (panel.title.get_parent() as Control).get_global_rect()
	check(safe.grow(0.5).encloses(card), "the card %s outside %s" % [card, safe])


func _check_columns(panel: Panel_) -> void:
	for i in LEFT:
		var left := panel.names[i].get_global_rect()
		eq(left.position.x, panel.names[0].get_global_rect().position.x, "left column, row %d" % i)
		if i > 0:
			check(left.position.y > panel.minus[i - 1].get_global_rect().position.y, "row %d is under row above" % i)
		if i == LEFT - 1:
			continue
		var right := panel.names[i + LEFT].get_global_rect()
		eq(right.position.x, panel.names[LEFT].get_global_rect().position.x, "right column, row %d" % i)
		eq(right.position.y, left.position.y, "the two columns' row %d is one line" % i)
		check(right.position.x > panel.plus[i].get_global_rect().end.x, "row %d: right of the left column" % i)


## The words of the nine rows, and each row's longest value: the top of every row, then "1.25 tiles".
func _check_case(size: Vector2i, safe: Rect2, text_px: int, title_px: int) -> void:
	var scene := await _race("", size, safe)
	var panel := await _open(scene)
	if panel == null:
		return
	eq(panel.names.map(func(l: Label) -> String: return l.text), ["Car speed", "Bump strength", "Car size", "Jump length",
		"Other drivers", "Steering help", "Laps", "Camera", "Camera tilt"], "the words")
	for long_values: bool in [false, true]:
		if long_values:
			for row in 9:
				for i in 20:
					# The camera stays on Near, so that the tilt row is measured lit as well.
					if row != CAMERA:
						panel.plus[row].pressed.emit()
			for i in 3:
				panel.minus[3].pressed.emit()
			await settle()
			eq([panel.shown[3].text, panel.shown[LAPS].text, panel.shown[TILT].text],
				["1.25 tiles", "10", "80°"], "long values")
		var found: Dictionary = Readability.check(panel, Vector2(size))
		eq(found.faults, [] as Array[String], "faults at %s" % size)
		_check_sizes(panel, safe, text_px, title_px)
		_check_columns(panel)
	panel.plus[CAMERA].pressed.emit()
	panel.plus[CAMERA].pressed.emit()
	await settle()
	eq(panel.shown[CAMERA].text, "Behind", "the longest camera word")
	eq(Readability.check(panel, Vector2(size)).faults, [] as Array[String], "faults with a dimmed row")
	_check_sizes(panel, safe, text_px, title_px)


func test_the_smallest_phone_holds_both_columns() -> void:
	await _check_case(PHONE, PHONE_SAFE, PHONE_TEXT_PX, PHONE_TITLE_PX)


func test_a_tablet_holds_them_with_text_no_smaller_than_before() -> void:
	await _check_case(TABLET, Rect2(Vector2.ZERO, TABLET), TABLET_TEXT_PX, TABLET_TITLE_PX)


## Every button that can be reached from the first minus by the four ways.
func _reached(panel: Panel_) -> Array[Control]:
	var seen: Array[Control] = [panel.minus[0]]
	var at := 0
	while at < seen.size():
		for side in SIDES:
			var next := seen[at].get_node_or_null(seen[at].get_focus_neighbor(side)) as Control
			if next != null and not seen.has(next):
				seen.append(next)
		at += 1
	return seen


func test_a_remote_walks_both_columns_and_is_never_stuck() -> void:
	for saved: String in ["", '{"camera_view": 2}']:
		var scene := await _race(saved)
		var panel := await _open(scene)
		if panel == null:
			return
		var open_buttons: Array[Button] = _buttons(panel).filter(func(b: Button) -> bool: return not b.disabled)
		# Behind greys the tilt's minus and plus.
		eq(open_buttons.size(), 20 if saved == "" else 18, "buttons to walk")
		var reached := _reached(panel)
		eq(reached.size(), open_buttons.size(), "reached with '%s'" % saved)
		for b in open_buttons:
			check(reached.has(b), "%s is not reached" % b.name)
			var ways := SIDES.filter(func(side: Side) -> bool:
				var next := b.get_node_or_null(b.get_focus_neighbor(side)) as Button
				return next != null and next != b and not next.disabled)
			check(ways.size() >= 2, "%s has %d ways out" % [b.name, ways.size()])
			for side in SIDES:
				check(not (b.get_node(b.get_focus_neighbor(side)) as Button).disabled, "%s leads to grey" % b.name)
		unmount()


func test_the_arrow_keys_cross_from_column_to_column() -> void:
	var scene := await _race()
	var panel := await _open(scene)
	if panel == null:
		return
	var viewport := scene.get_viewport()
	# The right column begins with Steering help, at index LEFT. The left column's fifth row is reached by going down.
	var steps: Array[Array] = [[KEY_RIGHT, panel.plus[0]], [KEY_RIGHT, panel.minus[LEFT]],
		[KEY_RIGHT, panel.plus[LEFT]], [KEY_DOWN, panel.plus[LAPS]], [KEY_DOWN, panel.plus[CAMERA]],
		[KEY_DOWN, panel.plus[TILT]], [KEY_LEFT, panel.minus[TILT]], [KEY_LEFT, panel.plus[3]],
		[KEY_DOWN, panel.plus[4]], [KEY_UP, panel.plus[3]], [KEY_UP, panel.plus[2]], [KEY_UP, panel.plus[1]],
		[KEY_UP, panel.plus[0]], [KEY_UP, panel.reset], [KEY_RIGHT, panel.back], [KEY_DOWN, panel.plus[LEFT]],
		[KEY_UP, panel.back], [KEY_LEFT, panel.reset], [KEY_DOWN, panel.minus[0]]]
	for i in steps.size():
		await _key(scene, steps[i][0])
		eq(viewport.gui_get_focus_owner(), steps[i][1], "step %d" % i)


func test_behind_dims_the_tilt_row_and_it_takes_no_press() -> void:
	var scene := await _race('{"camera_view": 2}')
	var panel := await _open(scene)
	if panel == null:
		return
	eq([panel.minus[TILT].disabled, panel.plus[TILT].disabled], [true, true], "tilt buttons off")
	for l: Label in [panel.names[TILT], panel.shown[TILT]]:
		eq(l.get_theme_color("font_color"), GREY_INK, "%s dimmed" % l.name)
	eq(panel.names[CAMERA].get_theme_color("font_color"), INK, "the camera row is lit")
	await _click(scene, panel.plus[TILT])
	await _click(scene, panel.minus[TILT])
	eq(Sliders.load_from(scene.race_file).camera_tilt_deg, 50.0, "the tilt as it was")
	eq(panel.shown[TILT].text, "50°", "shown")
	await _click(scene, panel.minus[CAMERA])
	eq([panel.minus[TILT].disabled, panel.plus[TILT].disabled], [false, false], "tilt buttons on in Far")
	eq(panel.names[TILT].get_theme_color("font_color"), INK, "lit again")
	await _click(scene, panel.plus[TILT])
	eq(panel.shown[TILT].text, "55°", "and it takes a press")


func _check_tilt(scene: RaceScene, deg: float, what: String) -> void:
	var got := scene.world.camera.rotation_degrees.x
	check(absf(got + deg) < 0.01, "%s: the camera looks down %.2f deg, want %.0f" % [what, -got, deg])


func test_camera_and_tilt_move_the_camera_behind_the_panel_at_once() -> void:
	var scene := await _race()
	var panel := await _open(scene)
	if panel == null:
		return
	var camera := scene.world.camera
	_check_tilt(scene, 50.0, "at the start")
	panel.plus[TILT].pressed.emit()
	_check_tilt(scene, 55.0, "one step of tilt")
	var near_high := camera.position.y
	panel.plus[CAMERA].pressed.emit()
	# Far sees 9 tiles from top to bottom and Near 7, so it stands 9/7 as high.
	check(absf(camera.position.y / near_high - 9.0 / 7.0) < 0.001, "Far: %f of Near" % (camera.position.y / near_high))
	panel.plus[CAMERA].pressed.emit()
	eq(scene.world.camera_view(), CameraAbove.View.BEHIND, "Behind")
	eq(camera.fov, RaceCamera.FOV_DEG, "Behind's own lens")
	panel.reset.pressed.emit()
	eq(scene.world.camera_view(), CameraAbove.View.NEAR, "Reset: Near")
	_check_tilt(scene, 50.0, "Reset")


func test_behind_and_the_tilt_are_remembered_after_a_restart() -> void:
	var first := await _race()
	var panel := await _open(first)
	if panel == null:
		return
	panel.plus[TILT].pressed.emit()
	panel.plus[CAMERA].pressed.emit()
	panel.plus[CAMERA].pressed.emit()
	var saved: String = first.race_file.read()
	unmount()
	var second := await _race(saved)
	eq(second.world.camera_view(), CameraAbove.View.BEHIND, "Behind")
	eq(second.world.camera_tilt_deg(), 55.0, "the tilt")
	second.start_card.start_pressed.emit()
	eq(second.world.camera_view(), CameraAbove.View.BEHIND, "in the race")


func test_a_saved_camera_is_used_when_the_page_opens() -> void:
	var scene := await _race('{"camera_view": 1, "camera_tilt_deg": 70}')
	eq(scene.world.camera_view(), CameraAbove.View.FAR, "Far")
	_check_tilt(scene, 70.0, "the saved tilt")
