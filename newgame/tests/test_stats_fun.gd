## The page "Was that fun?": three faces (3, 2, 1) and "Skip". One press answers once, the face hops, then the page
## goes; it goes by itself after 20 s; faces are big, apart and inside the area; the words and Skip are fully shown.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/fun_page.gd")
const Device := preload("res://scripts/device.gd")

## The last six: iPad, iPad Pro 13 and iPad mini, in points and in their own pixels (twice that).
const SCREENS: Array[Vector2i] = [Vector2i(956, 440), Vector2i(844, 390), Vector2i(1280, 800), Vector2i(1180, 820),
	Vector2i(1366, 1024), Vector2i(1133, 744), Vector2i(2360, 1640), Vector2i(2732, 2048), Vector2i(2266, 1488)]
## A face is at least this many px across on a phone (brief: 120 px).
const FACE_MIN_PX := 120.0
## The page goes by itself after 20 s with nothing pressed (brief).
const TIMEOUT_S := 20.0
## The hop is over within one second (the test's bound; the page's own hop is shorter).
const HOP_WITHIN_S := 1.0
const TITLE_WORDS := "Was that fun?"
const SKIP_WORDS := "Skip"


func _open(screen := Vector2i(844, 390)) -> Page:
	var page := Page.new()
	mount(page, screen)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.lay_out(Rect2(Vector2.ZERO, Vector2(screen)))
	page.show_page()
	# Time comes from advance() in these tests only, never from the frames that run meanwhile.
	page.set_process(false)
	return page


func _press(page: Page, node_name: String) -> bool:
	var b := page.find_child(node_name, true, false) as Button
	if b == null:
		return false
	b.pressed.emit()
	return true


func _rect(page: Page, node_name: String) -> Rect2:
	var c := page.find_child(node_name, true, false) as Control
	return c.get_rect() if c != null else Rect2()


func test_each_face_gives_its_value_once() -> void:
	for value: int in [3, 2, 1]:
		var page := _open()
		var answers: Array[int] = []
		page.answered.connect(func(v: int) -> void: answers.append(v))
		check(_press(page, "Face_%d" % value), "face %d is on the page" % value)
		check(answers == [value], "face %d gives [%d] once, got %s" % [value, value, answers])


func test_a_second_press_does_nothing() -> void:
	var page := _open()
	var answers: Array[int] = []
	page.answered.connect(func(v: int) -> void: answers.append(v))
	_press(page, "Face_3")
	_press(page, "Face_1")
	check(answers == [3], "the second face is ignored, got %s" % [answers])


func test_skip_sends_the_page_away_with_no_answer() -> void:
	var page := _open()
	var answers: Array[int] = []
	var gone: Array[int] = []
	page.answered.connect(func(v: int) -> void: answers.append(v))
	page.gone.connect(func() -> void: gone.append(1))
	check(_press(page, "Skip"), "Skip is on the page")
	check(gone.size() == 1, "Skip sends it away once, got %d" % gone.size())
	check(answers.is_empty(), "Skip gives no answer, got %s" % [answers])


func test_goes_by_itself_at_20_seconds_with_no_answer() -> void:
	var page := _open()
	var answers: Array[int] = []
	var gone: Array[int] = []
	page.answered.connect(func(v: int) -> void: answers.append(v))
	page.gone.connect(func() -> void: gone.append(1))
	# 19.5 + 0.375 = 19.875 s: just under 20, and exact in binary so the sum does not drift.
	page.advance(19.5)
	page.advance(0.375)
	check(gone.is_empty(), "19.875 s: not gone yet, got %d" % gone.size())
	# 19.875 + 0.125 = 20.0 s exactly.
	page.advance(0.125)
	check(gone.size() == 1, "at %s s: gone once, got %d" % [TIMEOUT_S, gone.size()])
	check(answers.is_empty(), "the timeout gives no answer, got %s" % [answers])


func test_an_answer_hops_then_the_page_goes_once() -> void:
	var page := _open()
	var answers: Array[int] = []
	var gone: Array[int] = []
	page.answered.connect(func(v: int) -> void: answers.append(v))
	page.gone.connect(func() -> void: gone.append(1))
	_press(page, "Face_2")
	check(answers == [2], "the face answers 2, got %s" % [answers])
	check(gone.is_empty(), "the face hops before the page goes, got %d gone" % gone.size())
	page.advance(HOP_WITHIN_S)
	check(gone.size() == 1, "gone after the hop, got %d" % gone.size())
	page.advance(TIMEOUT_S)
	check(gone.size() == 1, "gone only once, got %d" % gone.size())


func test_faces_are_big_and_apart_inside_the_area() -> void:
	for screen: Vector2i in SCREENS:
		var page := _open(screen)
		var area := Rect2(Vector2.ZERO, Vector2(screen))
		var faces: Array[Rect2] = [_rect(page, "Face_3"), _rect(page, "Face_2"), _rect(page, "Face_1")]
		var skip := _rect(page, "Skip")
		for i in faces.size():
			var f := faces[i]
			check(f.size.x >= FACE_MIN_PX and f.size.y >= FACE_MIN_PX, "%s face %d is %s, want at least %s px"
				% [screen, i, f.size, FACE_MIN_PX])
			check(area.encloses(f), "%s face %d %s is inside the area" % [screen, i, f])
			check(not f.intersects(skip), "%s face %d does not cover Skip" % [screen, i])
			for j in range(i + 1, faces.size()):
				check(not f.intersects(faces[j]), "%s faces %d and %d do not overlap" % [screen, i, j])


func test_faces_grow_with_a_big_page_and_stay_in_its_middle() -> void:
	# A side is the smaller of 42 % of the height and 20 % of the width; the row stands 24 % down, and lower by half of
	# what a width-limited face leaves of the 42 %. TV: 0.2 * 1920 = 384; 259.2 + (453.6 - 384) / 2 = 294.
	# iPad Pro pixels: 0.2 * 2732 = 546.4; 491.52 + (860.16 - 546.4) / 2 = 648.4.
	# Phone, height-limited: 0.42 * 440 = 184.8; 0.24 * 440 = 105.6, as before.
	for want: Array in [[Vector2i(1920, 1080), 384.0, 294.0], [Vector2i(2732, 2048), 546.4, 648.4],
			[Vector2i(956, 440), 184.8, 105.6]]:
		var face := _rect(_open(want[0]), "Face_3")
		check(absf(face.size.x - float(want[1])) < 0.1, "%s: side %s, want %s" % [want[0], face.size.x, want[1]])
		check(absf(face.position.y - float(want[2])) < 0.1, "%s: top %s, want %s" % [want[0], face.position.y, want[2]])


func test_the_words_and_skip_are_fully_visible() -> void:
	for screen: Vector2i in SCREENS:
		var page := _open(screen)
		var area := Rect2(Vector2.ZERO, Vector2(screen))
		var words: Array[String] = []
		for node in page.find_children("*", "Control", true, false):
			if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
				var text := String(node.get("text"))
				if text != "":
					words.append(text)
		check(words.size() == 2 and words.has(TITLE_WORDS) and words.has(SKIP_WORDS),
			"%s: only the title and Skip, got %s" % [screen, words])
		for node_name: String in ["Title", "Skip"]:
			var c := page.find_child(node_name, true, false) as Control
			check(c != null, "%s: %s is on the page" % [screen, node_name])
			if c == null:
				continue
			check(area.encloses(c.get_rect()), "%s: %s %s is inside the area" % [screen, node_name, c.get_rect()])
			var need := c.get_combined_minimum_size()
			check(need.x <= c.size.x and need.y <= c.size.y, "%s: %s words fit, need %s, have %s"
				% [screen, node_name, need, c.size])


func _send(page: Page, event: InputEvent) -> void:
	page.get_viewport().push_input(event)


func _key(page: Page, code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		_send(page, event)


func _pad(page: Page, button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		_send(page, event)


## A push of the left stick, and back to rest.
func _stick(page: Page, axis: JoyAxis, way: float) -> void:
	for value: float in [way, 0.0]:
		var event := InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = value
		_send(page, event)


func _marked(page: Page) -> String:
	var owner := page.get_viewport().gui_get_focus_owner()
	return "" if owner == null else str(owner.name)


func test_it_comes_with_nothing_marked() -> void:
	var page := _open()
	eq(_marked(page), "", "no face is marked")


func test_it_takes_the_mark_from_what_it_covers() -> void:
	var under := Button.new()
	mount(under, Vector2i(844, 390))
	under.grab_focus()
	var page := Page.new()
	under.get_parent().add_child(page)
	page.show_page()
	eq(_marked(page), "", "the covered button is let go")


func test_ok_before_the_first_arrow_does_nothing() -> void:
	Device.add_remote_ok()
	var page := _open()
	var answers: Array[int] = []
	var gone: Array[int] = []
	page.answered.connect(func(v: int) -> void: answers.append(v))
	page.gone.connect(func() -> void: gone.append(1))
	_key(page, KEY_ENTER)
	_key(page, KEY_SPACE)
	_pad(page, JOY_BUTTON_A)
	eq(answers, [] as Array[int], "no answer")
	eq(gone.size(), 0, "and it stays")
	eq(_marked(page), "", "nothing marked")


func test_the_first_arrow_pad_or_stick_press_marks_the_middle_face() -> void:
	var presses: Dictionary[String, Callable] = {}
	for code: Key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		presses["key %d" % code] = _key.bind(code)
	for button: JoyButton in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP,
			JOY_BUTTON_DPAD_DOWN]:
		presses["pad %d" % button] = _pad.bind(button)
	for way: float in [-1.0, 1.0]:
		presses["stick x %d" % way] = _stick.bind(JOY_AXIS_LEFT_X, way)
		presses["stick y %d" % way] = _stick.bind(JOY_AXIS_LEFT_Y, way)
	for press: String in presses:
		var page := _open()
		var answers: Array[int] = []
		page.answered.connect(func(v: int) -> void: answers.append(v))
		presses[press].call(page)
		eq(_marked(page), "Face_2", "the middle face after " + press)
		eq(answers, [] as Array[int], "no answer from " + press)
		unmount()


func test_from_the_middle_the_arrows_and_ok_work_as_before() -> void:
	var page := _open()
	var answers: Array[int] = []
	page.answered.connect(func(v: int) -> void: answers.append(v))
	_key(page, KEY_LEFT)
	_key(page, KEY_LEFT)
	eq(_marked(page), "Face_3", "the next press moves on")
	_key(page, KEY_DOWN)
	eq(_marked(page), "Skip", "Skip is reached")
	_key(page, KEY_UP)
	_key(page, KEY_ENTER)
	eq(answers.size(), 1, "OK on a marked face answers")
