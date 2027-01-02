## The effects drawn under the paper at a change of page: a quick drawing stays bare paper, a slow one (an empty
## graphics cache, every shader made anew) shows the loading screen's faces and bar until the next page stands.
extends "res://tests/title_front_case.gd"

const Loading := preload("res://scripts/loading_screen.gd")
const Entry := preload("res://scripts/effect_entry.gd")

var _now := 0


# 400 ms is the brief's limit: bare paper before it, faces and bar after it.
func test_a_slow_drawing_shows_the_faces_and_a_bar_that_grows_to_full() -> void:
	var cover := await _cover(40)
	_now = 390
	await tree.process_frame
	eq(_seen(cover, "Faces"), false, "faces at 390 ms")
	eq(_seen(cover, "Bar"), false, "bar at 390 ms")
	_now = 410
	await tree.process_frame
	eq(_seen(cover, "Faces"), true, "faces at 410 ms")
	eq(_seen(cover, "Bar"), true, "bar at 410 ms")
	var widths: Array[float] = await _widths_to_done(cover)
	var sorted := widths.duplicate()
	sorted.sort()
	eq(widths, sorted, "never goes back")
	check(widths.size() > 10 and widths[0] < widths[-1], "grows: %s" % [widths])
	check(is_equal_approx(widths[-1], _full(cover)), "full at the end: %s" % widths[-1])


func test_a_quick_drawing_never_shows_them_and_goes_at_once() -> void:
	var cover := await _cover(5)
	var seen := [false]
	cover.done.connect(func() -> void: seen[0] = seen[0] or _seen(cover, "Faces") or _seen(cover, "Bar"))
	for i in 10:
		if is_instance_valid(cover):
			seen[0] = seen[0] or _seen(cover, "Faces") or _seen(cover, "Bar")
		await tree.process_frame
	eq(seen[0], false, "faces or bar seen")
	eq(is_instance_valid(cover), false, "gone, without a fade")


# The last entry may be the slow one: all is drawn by then, so nothing flashes up.
func test_faces_do_not_come_when_all_is_drawn() -> void:
	var cover := await _cover(2)
	cover.entries.append(Entry.new("slow", func() -> Node3D:
		_now = 2000
		return Node3D.new()))
	var seen := [false]
	cover.done.connect(func() -> void: seen[0] = _seen(cover, "Faces"))
	var widths: Array[float] = await _widths_to_done(cover)
	eq(seen[0], false, "faces at the end: %s" % [widths])


# Given up after 10 s with entries left: the bar still ends full.
func test_the_bar_ends_full_when_the_drawing_is_given_up() -> void:
	var cover := await _cover(1000)
	_now = 500
	await tree.process_frame
	var full := [0.0]
	cover.done.connect(func() -> void: full[0] = (cover.find_child("Fill", true, false) as Control).size.x)
	_now = 10100
	await tree.process_frame
	await tree.process_frame
	check(is_equal_approx(full[0], _full(cover)), "full: %s" % full[0])


func test_the_next_page_stands_before_the_faces_go_and_presses_wait_with_it() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	var covers := _slow_covers(page)
	let_in()
	world.calm = true
	button(page, "Play").pressed.emit()
	await until(func() -> bool: return not covers.is_empty())
	var cover: Loading = covers[0]
	await _frames(3)
	_now = 500
	await _frames(2)
	eq(_seen(cover, "Faces"), true, "faces")
	var party := page.current
	var done_button := party.find_child("Done", true, false) as Button
	check(done_button != null and done_button.is_visible_in_tree(), "the picking page stands under the faces")
	eq(page.get_child(page.get_child_count() - 1), cover, "and the cover is over it")
	# Its guard against early presses has run out: only the cover can hold a press back now.
	party.call("pass_time", INF)
	done_button.grab_focus()
	var pressed := [0]
	done_button.pressed.connect(func() -> void: pressed[0] += 1)
	touch(done_button, true)
	touch(done_button, false)
	ok(page)
	await _frames(2)
	eq(pressed[0], 0, "a tap or OK reaches nothing under the faces")
	check(is_instance_valid(cover) and cover.modulate.a == 1.0, "still drawing")
	await until(_leaving.bind(covers))
	eq(cover.mouse_filter, Control.MOUSE_FILTER_IGNORE, "leaves as the loading screen does")
	check(done_button.is_visible_in_tree(), "onto the standing page")
	await until(_gone.bind(covers))
	eq(is_instance_valid(cover), false, "gone")
	eq(pressed[0], 0, "nothing carried out late")
	ok(page)
	eq(pressed[0], 1, "the same OK counts afterwards")


func test_back_under_the_faces_goes_one_step_and_once() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	var covers := _slow_covers(page)
	let_in()
	world.calm = true
	button(page, "Play").pressed.emit()
	await until(func() -> bool: return not covers.is_empty())
	var cover: Loading = covers[0]
	await _frames(3)
	_now = 500
	await _frames(2)
	var party := page.current
	var title: Control = party.get("title")
	party.call("pass_time", INF)
	eq(title.visible, false, "on the picking page")
	page.go_back()
	await _frames(3)
	eq(title.visible, true, "one step: back on the title")
	eq(page.current, party, "the party's page stays")
	eq(quits, 0, "and the app")
	check(is_instance_valid(cover) and _seen(cover, "Faces"), "the drawing goes on")


# A TV draws them after its show: the cover has to outlast the title that started it.
func test_a_tv_s_slow_first_start_keeps_the_faces_until_the_lobby_stands() -> void:
	var page := await app(TitleFront.Kind.TV)
	var covers: Array[Loading] = []
	page.front.child_entered_tree.connect(_take.bind(covers))
	let_in()
	world.over = true
	await until(func() -> bool: return not covers.is_empty())
	var cover := covers[0]
	await _frames(3)
	_now = 500
	await _frames(2)
	eq(_seen(cover, "Faces"), true, "faces")
	await until(_leaving.bind(covers))
	eq(parties.size(), 1, "the lobby is there")
	check(page.front == null, "the title is gone")
	check(is_instance_valid(cover) and cover.is_inside_tree(), "the faces are still there, fading")
	eq(page.get_child(page.get_child_count() - 1), cover, "over the lobby")
	await until(_gone.bind(covers))
	eq(is_instance_valid(cover), false, "gone")


# A cover over `count` made-up entries on a made-up clock.
func _cover(count: int) -> Loading:
	_now = 0
	var cover := Loading.new()
	cover.plain = true
	cover.clock = func() -> int: return _now
	for i in count:
		cover.entries.append(Entry.new("e%d" % i, func() -> Node3D: return Node3D.new()))
	var vp := SubViewport.new()
	vp.size = SCREEN
	vp.add_child(cover)
	tree.root.add_child(vp)
	_mounted.append(vp)
	return cover


# The app's own covers, on the made-up clock from their first picture on.
func _slow_covers(page: Start) -> Array[Loading]:
	_now = 0
	var covers: Array[Loading] = []
	page.child_entered_tree.connect(_take.bind(covers))
	return covers


func _take(node: Node, covers: Array[Loading]) -> void:
	var cover := node as Loading
	if cover != null and cover.plain:
		cover.clock = func() -> int: return _now
		covers.append(cover)


func _seen(cover: Loading, part: String) -> bool:
	return (cover.find_child(part, true, false) as Control).is_visible_in_tree()


# Fading: it lets presses through. Asked of the list, as a lambda that holds a freed cover is an error.
func _leaving(covers: Array[Loading]) -> bool:
	return _gone(covers) or covers[0].mouse_filter == Control.MOUSE_FILTER_IGNORE


func _gone(covers: Array[Loading]) -> bool:
	return not is_instance_valid(covers[0])


# The bar's inside: its width less an edge of a tenth of its height on both sides (loading_screen.gd).
func _full(cover: Loading) -> float:
	var bar := cover.find_child("Bar", true, false) as Control
	return bar.size.x - bar.size.y * 0.1 * 2.0


# The fill's width in every picture until the drawing is done, the last one at done itself.
func _widths_to_done(cover: Loading) -> Array[float]:
	var fill := cover.find_child("Fill", true, false) as Control
	var widths: Array[float] = []
	var finished := [false]
	cover.done.connect(func() -> void:
		widths.append(fill.size.x)
		finished[0] = true)
	var frames := 0
	while not finished[0] and frames < 200:
		await tree.process_frame
		frames += 1
		if not finished[0]:
			widths.append(fill.size.x)
	return widths


func _frames(count: int) -> void:
	for i in count:
		await tree.process_frame
