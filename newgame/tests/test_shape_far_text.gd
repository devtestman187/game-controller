extends "res://tests/case.gd"
## A party's Shape Race on a large screen, read from a sofa: Pause, the clock and Grab follow the screen's height.
## A phone's stay as they were.

const Readability := preload("res://tests/readability.gd")
const Scene := preload("res://scripts/shape/shape_scene.gd")
const Touch := preload("res://scripts/shape/shape_touch.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")

## Screens 700 px high and higher: the floor is 0.045 of 1080 = 48.6, of 800 = 36, of 768 = 34.56.
const LARGE: Array = [[Vector2i(1920, 1080), 48.6], [Vector2i(1280, 800), 36.0], [Vector2i(1024, 768), 34.56]]
## Phones: screen, safe part, then the text of Pause, of the clock and of Grab, and Pause's size, as before.
## Unit 390: Pause 48 high (the finger's least) x 0.42 = 20 and 0.18 x 390 = 70.2 wide; clock 0.12 x 390 x 0.62 = 29;
## Grab 0.245 x 390 x 0.3 = 29. Unit 440: 20 and 79.2; 0.12 x 440 x 0.62 = 33; 0.245 x 440 x 0.3 = 32.
const PHONES: Array = [
	[Vector2i(844, 390), Rect2(0, 0, 844, 390), 20, 29, 29, Vector2(70.2, 48)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419), 20, 33, 32, Vector2(79.2, 48)],
]
## One step of the scene, exact in binary: 48 of them are the 3 s count.
const STEP_S := 0.0625
const COUNT_STEPS := 48
## Inside a button's far corner, where only a bigger button reaches.
const INSIDE_PX := 4.0


## A party's round in play, on a screen a finger can press.
func _scene(size: Vector2i, safe: Rect2, phone: bool, tv := false) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.safe = safe
	scene.phone = phone
	scene.tv = tv
	scene.finger = true
	scene.party_puzzle = "house"
	scene.party_time_s = 120.0
	scene.tuning_file = FakeFile.new()
	await mount(scene, size)
	scene.set_process(false)
	for i in COUNT_STEPS:
		scene._process(STEP_S) # The scene's own step: the engine's is off, so that the count is exact.
	await settle()
	return scene


func _font(node: Control) -> int:
	return node.get_theme_font_size("font_size")


func _touch(scene: Scene, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = down
	scene.get_viewport().push_input(touch)
	var click := InputEventMouseButton.new()
	click.device = InputEvent.DEVICE_ID_EMULATION
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.pressed = down
	scene.get_viewport().push_input(click)


## Pause, the clock and Grab: whole, on the screen and clear of each other. They lie over the picture, see-through;
## Pause and the clock keep off the shelf's cells.
func _clear(scene: Scene, size: Vector2i, what: String) -> void:
	var rects: Dictionary[String, Rect2] = {"clock": scene.clock.get_global_rect(),
		"Grab": scene.pad.grab.get_global_rect()}
	var texts: Array[Control] = [scene.clock.label, scene.pad.grab.label]
	# Each is read with its own face behind it.
	var faces: Array[Node] = [scene.clock, scene.pad.grab]
	if scene.back.visible:
		rects["Pause"] = scene.back.get_global_rect()
		texts.append(scene.back)
		faces.append(scene.back)
	for name_of: String in rects:
		var rect := rects[name_of]
		check(Rect2(Vector2.ZERO, size).encloses(rect), "%s %s on the screen: %s" % [what, name_of, rect])
		for cell in scene.fit.shelf.cells:
			var box := Rect2(scene.fit.layout.at_field(cell.position), cell.size * scene.fit.layout.px_per_unit)
			check(name_of == "Grab" or not rect.intersects(box), "%s %s over a cell: %s" % [what, name_of, rect])
		for other: String in rects:
			check(other == name_of or not rect.intersects(rects[other]), "%s %s over %s" % [what, name_of, other])
	for face in faces:
		var found: Array[String] = Readability.check(face, size).faults
		eq(found, [] as Array[String], "%s %s reads" % [what, face.name])
	for text in texts:
		var words: String = text.get("text")
		var wide := text.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, _font(text)).x
		check(wide <= text.size.x, "%s '%s' is %s wide in %s" % [what, words, wide, text.size.x])


func test_large_screens_text_follows_the_height() -> void:
	for row: Array in LARGE:
		var size: Vector2i = row[0]
		var floor_px: float = row[1]
		var scene := await _scene(size, Rect2(Vector2.ZERO, size), false)
		for holding: bool in [false, true]:
			scene.pad.show_state(holding)
			var what := "%s %s" % [size, scene.pad.grab.label.text]
			check(_font(scene.back) >= floor_px, "%s Pause text %d, floor %s" % [what, _font(scene.back), floor_px])
			check(_font(scene.clock.label) >= floor_px,
				"%s clock text %d, floor %s" % [what, _font(scene.clock.label), floor_px])
			check(_font(scene.pad.grab.label) >= floor_px,
				"%s Grab text %d, floor %s" % [what, _font(scene.pad.grab.label), floor_px])
			_clear(scene, size, what)
		unmount()


func test_a_tv_clock_and_grab_follow_the_height() -> void:
	var size := Vector2i(1920, 1080)
	var scene := await _scene(size, Rect2(Vector2.ZERO, size), false, true)
	check(not scene.back.visible, "a TV has no Pause button")
	check(_font(scene.clock.label) >= 48.6, "TV clock text %d" % _font(scene.clock.label))
	check(_font(scene.pad.grab.label) >= 48.6, "TV Grab text %d" % _font(scene.pad.grab.label))
	_clear(scene, size, "TV")


func test_the_bigger_pause_and_grab_are_pressed() -> void:
	for row: Array in LARGE:
		var size: Vector2i = row[0]
		var scene := await _scene(size, Rect2(Vector2.ZERO, size), false)
		var asked: Array[bool] = []
		scene.pause_asked.connect(func() -> void: asked.append(true))
		var at := scene.back.get_global_rect().end - Vector2.ONE * INSIDE_PX
		_touch(scene, at, true)
		check(not scene.pad.touch.stick_held(), "%s a press on Pause puts no stick down" % size)
		_touch(scene, at, false)
		eq(asked.size(), 1, "%s Pause asked once by its far corner" % size)
		var grab := scene.pad.grab.get_global_rect().get_center()
		_touch(scene, grab, true)
		check(scene.pad.touch.is_down(Touch.Role.GRAB), "%s Grab goes down" % size)
		_touch(scene, grab, false)
		check(not scene.pad.touch.is_down(Touch.Role.GRAB), "%s Grab comes up" % size)
		unmount()


func test_phones_keep_their_sizes() -> void:
	for row: Array in PHONES:
		var size: Vector2i = row[0]
		var safe: Rect2 = row[1]
		var scene := await _scene(size, safe, true)
		eq(_font(scene.back), row[2], "%s Pause text" % size)
		eq(_font(scene.clock.label), row[3], "%s clock text" % size)
		eq(_font(scene.pad.grab.label), row[4], "%s Grab text" % size)
		var want: Vector2 = row[5]
		check(scene.back.size.is_equal_approx(want), "%s Pause size %s, want %s" % [size, scene.back.size, want])
		_clear(scene, size, str(size))
		unmount()


## A phone's own pixels are more than 700 high too: it is still a phone.
func test_a_dense_phone_is_not_a_large_screen() -> void:
	var size := Vector2i(2532, 1170)
	var scene := await _scene(size, Rect2(Vector2.ZERO, size), true)
	# Unit 1170: Pause 0.1 x 1170 = 117 high x 0.42 = 49, under 0.045 x 1170 = 52.65.
	eq(_font(scene.back), 49, "Pause text on a dense phone")
