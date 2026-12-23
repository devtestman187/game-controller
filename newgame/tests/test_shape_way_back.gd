## A device with no back key leaves Shape Race by the choice screen's Back, and the resting stick ring stands clear
## of the screen's edge.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Pad := preload("res://scripts/shape/shape_pad.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Player := preload("res://tests/shape_player.gd")
const Start := preload("res://scripts/start.gd")
## A child's finger on the way out: bigger than the 48 px floor of the other controls.
const BACK_PX := 64.0
## The least gap that reads as a margin. At 844x390 the screen's own margin is 2 % of 390 = 7.8 px.
const GAP_PX := 6.0
## Each view with the whole screen safe, and with a notch left, right or on top and a home bar below.
const VIEWS: Array[Array] = [
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)], [Vector2i(844, 390), Rect2(47, 0, 750, 369)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)], [Vector2i(1280, 800), Rect2(0, 60, 1280, 700)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)], [Vector2i(1920, 1080), Rect2(80, 0, 1760, 1050)]]


func _scene(size := Vector2i(844, 390), safe: Variant = null) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.safe = safe
	await mount(scene, size)
	scene.set_process(false)
	return scene


## Counts how often the scene asks to be left.
func _asks(scene: Scene) -> Array[int]:
	var sent: Array[int] = [0]
	scene.back_requested.connect(func() -> void: sent[0] += 1)
	return sent


func _tap(control: Control) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.pressed = down
		control.get_viewport().push_input(event)


func _key(scene: Scene, code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		scene.get_viewport().push_input(event)


func test_the_choice_shows_a_big_back_clear_of_pictures_and_notch() -> void:
	for view: Array in VIEWS:
		var size: Vector2i = view[0]
		var safe: Rect2 = view[1]
		var scene := await _scene(size, safe)
		await settle()
		var back := scene.choice.back
		var box := back.get_global_rect()
		var what := "Back %s at %s" % [box, size]
		check(back.is_visible_in_tree(), what + " not shown")
		check(box.size.x >= BACK_PX and box.size.y >= BACK_PX, what + " too small")
		check(safe.grow(0.5).encloses(box), what + " outside " + str(safe))
		for button in scene.choice.buttons:
			check(not box.intersects(button.get_global_rect()), what + " on a picture")
		var title: Label = scene.choice.find_child("ChoiceTitle", false, false)
		check(not box.intersects(title.get_global_rect()), what + " on the title")
		unmount()


func test_the_choice_back_has_the_end_cards_word_and_look() -> void:
	var scene := await _scene()
	var here := scene.choice.back
	var there := scene.ending.back
	eq(here.text, "Back", "word")
	var font := here.get_theme_font("font") as FontVariation
	var want_font := there.get_theme_font("font") as FontVariation
	check(font != null and font.base_font == want_font.base_font
		and font.variation_opentype == want_font.variation_opentype, "font")
	eq(here.get_theme_color("font_color"), there.get_theme_color("font_color"), "ink")
	for state: String in ["normal", "focus"]:
		var box := here.get_theme_stylebox(state) as StyleBoxFlat
		var want := there.get_theme_stylebox(state) as StyleBoxFlat
		check(box != null and box.border_color == want.border_color
			and box.border_width_left == want.border_width_left, state + " frame")


func test_a_tap_on_the_choice_back_asks_to_leave() -> void:
	var scene := await _scene()
	var sent := _asks(scene)
	await settle()
	_tap(scene.choice.back)
	eq(sent[0], 1, "asked")
	eq(scene.flow.screen, Flow.Screen.CHOOSE, "no puzzle picked")


func test_a_remote_reaches_back_above_every_picture() -> void:
	for index in 3:
		var scene := await _scene()
		var sent := _asks(scene)
		for i in index:
			_key(scene, KEY_RIGHT)
		_key(scene, KEY_UP)
		check(scene.choice.back.has_focus(), "up from picture %d" % index)
		_key(scene, KEY_ENTER)
		eq(sent[0], 1, "asked from picture %d" % index)
		unmount()


func test_a_pad_reaches_back_and_returns_to_the_easy_picture() -> void:
	var scene := await _scene()
	var sent := _asks(scene)
	var player := Player.new(scene)
	check(scene.choice.buttons[0].has_focus(), "easy is focused first")
	player.press(JOY_BUTTON_DPAD_UP)
	player.press(JOY_BUTTON_DPAD_DOWN)
	check(scene.choice.buttons[0].has_focus(), "down returns to easy")
	player.press(JOY_BUTTON_DPAD_UP)
	player.press(JOY_BUTTON_A)
	eq(sent[0], 1, "asked")


func test_the_choice_back_leads_to_the_start_page() -> void:
	var start := Start.new()
	start.args = PackedStringArray()
	await mount(start, Vector2i(844, 390))
	start.open("shape")
	await settle()
	var scene: Scene = start.current
	_tap(scene.choice.back)
	eq(start.current, null, "scene closed")
	check(start.buttons[0].is_visible_in_tree(), "start page shown")


## No round has started here, so the layout is the plain one at 100 percent and the stick is hidden.
func test_the_resting_stick_ring_has_a_margin_at_full_size() -> void:
	for view: Array in VIEWS:
		var size: Vector2i = view[0]
		var safe: Rect2 = view[1]
		var scene := await _scene(size, safe)
		var pad := scene.pad
		# The control unit is the smaller of height and width * 390 / 844; the stick's travel radius is 0.38 of Grab.
		# On the phone Grab is 0.34 units (radius 0.1292 units), on a tablet or TV, where the controls are a band
		# below the board, 0.21 units (radius 0.38 * 0.21 = 0.0798 units).
		var unit := minf(size.y, size.x * 390.0 / 844.0)
		var share := 0.1292 if size == Vector2i(844, 390) else 0.0798
		var radius := pad.touch.stick_radius_px
		check(absf(radius - share * unit) < 0.01, "radius %s at %s" % [radius, size])
		var reach := radius + pad.edge_px(radius) / 2.0
		var left := pad.idle_at.x - reach - safe.position.x
		check(left >= GAP_PX, "left gap %s at %s in %s" % [left, size, safe])
		# Field x = 16 is the board's left edge, read through the camera as the player sees it.
		var board_left := scene.view.camera.unproject_position(Vector3(16, 0, 49)).x
		var right := board_left - pad.idle_at.x - reach
		check(right >= GAP_PX, "gap to the board %s at %s in %s" % [right, size, safe])
		check(pad.idle_at.y + reach <= safe.end.y - GAP_PX, "bottom gap at %s in %s" % [size, safe])
		check(pad.idle_at.y - reach >= safe.position.y + GAP_PX, "top gap at %s in %s" % [size, safe])
		unmount()
