## The page "Was that fun?": three faces (3, 2, 1) and "Skip". One press answers once, the face hops, then the page
## goes; it goes by itself after 20 s; faces are big, apart and inside the area; the words and Skip are fully shown.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/fun_page.gd")

const SCREENS: Array[Vector2i] = [Vector2i(956, 440), Vector2i(844, 390), Vector2i(1280, 800)]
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
