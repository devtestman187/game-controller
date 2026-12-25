extends "res://tests/join_page_case.gd"
## The "Laps" row on the Host page: it reads and fits, a remote and a finger change it, and the race takes it.

const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")

const ROW_SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1280, 800),
	Vector2i(956, 440), Vector2i(844, 390)]
## The least a finger's button is high, in logical px.
const TOUCH_PX := 48.0


func _hosting(saved := "", size := Vector2i(1280, 800)) -> void:
	await open_host(size)
	host.rally.race_file = FakeRaceFile.new(saved)


func _phones(count: int) -> void:
	for i in count:
		player()
	tick(TICK_MS)
	await settle()


func _laps() -> Button:
	return host.rally.laps.button


func _saved() -> int:
	return Sliders.load_from(host.rally.race_file).laps


func _press(action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		page.get_viewport().push_input(event)
	await settle()


func _tap(at: Control) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at.get_global_rect().get_center()
		event.global_position = event.position
		page.get_viewport().push_input(event)
	await settle()


func _focused() -> Control:
	return page.get_viewport().gui_get_focus_owner()


# Every label, button and seat box in view, without what sits inside one of them.
func _shown() -> Array[Control]:
	var out: Array[Control] = []
	for node in page.find_children("*", "Control", true, false):
		var c := node as Control
		var inside_one := c.get_parent() is Button or str(c.get_parent().name).begins_with("Seat")
		if (c is Label or c is Button or c.name.begins_with("Seat")) and c.is_visible_in_tree() and not inside_one:
			out.append(c)
	return out


func _check_row(area: Rect2, size: Vector2i, at: String) -> void:
	check(_laps().is_visible_in_tree(), "row " + at)
	eq(_laps().text, "Laps 5", "its words " + at)
	eq(Readability.check(page, Vector2(size)).faults, [] as Array[String], "faults " + at)
	var rect := _laps().get_global_rect()
	check(area.grow(0.5).encloses(rect), "inside the safe area, %s %s" % [rect, at])
	check(rect.size.y >= TOUCH_PX, "%.1f px high %s" % [rect.size.y, at])
	eq(_laps().get_theme_font_size("font_size"), page.back_button.get_theme_font_size("font_size"),
		"Back's text size " + at)
	var all := _shown()
	for i in all.size():
		for j in range(i + 1, all.size()):
			check(not all[i].get_global_rect().intersects(all[j].get_global_rect()),
				"%s runs into %s %s" % [all[i].name, all[j].name, at])


func test_the_row_reads_and_covers_nothing_at_every_size() -> void:
	for size in ROW_SIZES:
		for count: int in [0, 1, 8]:
			await _hosting("", size)
			await _phones(count)
			_check_row(Rect2(Vector2.ZERO, size), size, "at %s with %d phones" % [size, count])
			unmount()
			clients.clear()


func test_the_row_stays_inside_a_notch() -> void:
	var size := Vector2i(956, 440)
	var inset := Rect2(60, 24, 836, 392)
	await _hosting("", size)
	page.safe = inset
	page._lay_out()
	await _phones(1)
	_check_row(inset, size, "beside a notch")


func test_up_from_back_reaches_the_row_and_down_returns() -> void:
	await _hosting()
	eq(_focused(), page.back_button as Control, "Back first with no phone")
	await _press("ui_up")
	eq(_focused(), _laps() as Control, "up to Laps")
	await _press("ui_down")
	eq(_focused(), page.back_button as Control, "down to Back")


func test_with_a_phone_up_from_rally_reaches_the_row() -> void:
	await _hosting()
	await _phones(1)
	eq(_focused(), host.rally.button as Control, "Rally first")
	await _press("ui_up")
	eq(_focused(), _laps() as Control, "up to Laps")
	await _press("ui_down")
	eq(_focused(), host.rally.button as Control, "down to Rally")


func test_left_and_right_step_through_the_laps_and_stop_at_the_ends() -> void:
	await _hosting()
	await _press("ui_up")
	var seen: Array[String] = []
	for action: String in ["ui_right", "ui_right", "ui_right", "ui_left", "ui_left", "ui_left", "ui_left"]:
		await _press(action)
		seen.append("%s/%d" % [_laps().text, _saved()])
	eq(seen, ["Laps 7/7", "Laps 10/10", "Laps 10/10", "Laps 7/7", "Laps 5/5", "Laps 3/3", "Laps 3/3"]
		as Array[String], "shown and saved")
	eq(_focused(), _laps() as Control, "focus stays on the row")


func test_a_tap_takes_the_next_number_and_wraps() -> void:
	await _hosting('{"laps": 7}')
	eq(_laps().text, "Laps 7", "saved choice shown")
	await _tap(_laps())
	eq([_laps().text, _saved()], ["Laps 10", 10], "next")
	await _tap(_laps())
	eq([_laps().text, _saved()], ["Laps 3", 3], "round to the least")


func test_a_change_keeps_the_other_saved_choices() -> void:
	await _hosting('{"car_speed": 3}')
	await _tap(_laps())
	eq(Sliders.load_from(host.rally.race_file).car_speed, 3.0, "speed kept")


func test_the_race_and_the_phones_take_the_chosen_laps() -> void:
	await _hosting('{"laps": 10}')
	await _phones(1)
	await _tap(host.rally.button)
	eq(host.rally.race.session.sim.settings.laps, 10, "the race's laps")
	check(until(func() -> bool:
		return clients[0].messages.any(func(t: String) -> bool: return t.contains('"laps":10'))),
		"the phone hears 10 laps")


func test_the_row_leaves_for_the_race_and_comes_back() -> void:
	await _hosting()
	await _phones(1)
	await _tap(host.rally.button)
	check(not _laps().is_visible_in_tree(), "gone in the race")
	page.go_back()
	await settle()
	check(_laps().is_visible_in_tree(), "back on the Host page")


func _the_phone_leaves() -> void:
	clients[0].socket.close()
	check(until(func() -> bool: return server.connection_of(1) == -1), "phone gone")
	tick(TICK_MS)
	await settle()


func test_a_phone_joining_or_leaving_leaves_the_focus_on_the_row() -> void:
	await _hosting()
	await _press("ui_up")
	await _phones(1)
	eq(_focused(), _laps() as Control, "after a phone joined")
	await _press("ui_accept")
	eq([host.rally.racing(), _laps().text], [false, "Laps 7"], "OK steps the laps and starts no race")
	await _the_phone_leaves()
	eq(_focused(), _laps() as Control, "after the phone left")


func test_after_a_race_the_focus_is_on_rally() -> void:
	await _hosting()
	await _press("ui_up")
	await _phones(1)
	await _tap(host.rally.button)
	page.go_back()
	await settle()
	eq(_focused(), host.rally.button as Control, "as before the race")


# A TV may cut the outer 2.5% of the picture. The lower edge is today's: 0.12 of the height under the top.
func test_on_a_tv_the_row_keeps_off_the_edges() -> void:
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		await _hosting("", size)
		host.rally.is_tv = func() -> bool: return true
		page._lay_out()
		await _phones(8)
		var rect := _laps().get_global_rect()
		var at := "%s at %s" % [rect, size]
		check(rect.position.x >= size.x * 0.025 - 0.01, "off the left edge, " + at)
		check(rect.position.y >= size.y * 0.025 - 0.01, "off the top edge, " + at)
		check(rect.end.y <= size.y * 0.12 + 0.5, "no lower than before, " + at)
		_check_row(Rect2(Vector2.ZERO, size), size, "on a TV, " + at)
		unmount()
		clients.clear()


func test_without_a_tv_the_row_stays_at_the_top() -> void:
	await _hosting()
	host.rally.is_tv = func() -> bool: return false
	page._lay_out()
	# 0.02 of 1280 from the left, at the top; 0.24 of 1280 wide and 0.12 of 800 high.
	check(_laps().get_global_rect().is_equal_approx(Rect2(25.6, 0, 307.2, 96)),
		"got %s" % _laps().get_global_rect())


func _stick(value: float, device := 0) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	page.get_viewport().push_input(event)
	await settle()


func test_one_push_of_a_stick_is_one_step() -> void:
	await _hosting()
	await _press("ui_up")
	for value: float in [0.6, 0.8, 1.0, 0.9]:
		await _stick(value)
	eq(_saved(), 7, "one step from 5 for one push")
	await _stick(0.0)
	await _stick(1.0)
	eq(_saved(), 10, "the next push steps again")
	eq(_focused(), _laps() as Control, "focus stays on the row")


# 0.5 is where a push begins; 0.45 and 0.35 are under it but not at rest, 0.2 is at rest.
func test_a_stick_dithering_where_a_push_begins_is_one_step() -> void:
	await _hosting()
	await _press("ui_up")
	for value: float in [0.55, 0.45, 0.55, 0.35, 0.55]:
		await _stick(value)
	eq(_saved(), 7, "one step from 5 for one push")
	await _stick(0.2)
	await _stick(0.55)
	eq(_saved(), 10, "after rest it steps again")


func test_a_stick_thrown_the_other_way_steps_at_once() -> void:
	await _hosting()
	await _press("ui_up")
	var seen: Array[int] = []
	for value: float in [1.0, -1.0, -0.8, 0.0, -1.0]:
		await _stick(value)
		seen.append(_saved())
	eq(seen, [7, 5, 5, 5, 3] as Array[int], "right, left, held, let go, left")


func test_a_second_pad_at_rest_does_not_end_a_push() -> void:
	await _hosting()
	await _press("ui_up")
	await _stick(1.0, 0)
	await _stick(0.0, 1)
	await _stick(0.9, 0)
	eq(_saved(), 7, "still the one push")


func test_a_stick_let_go_elsewhere_steps_on_its_next_push() -> void:
	await _hosting()
	await _press("ui_up")
	await _stick(1.0)
	await _press("ui_down")
	await _stick(0.0)
	await _press("ui_up")
	await _stick(1.0)
	eq(_saved(), 10, "two pushes, two steps")


func test_a_held_key_repeats() -> void:
	await _hosting()
	await _press("ui_up")
	for echo: bool in [false, true]:
		var event := InputEventKey.new()
		event.keycode = KEY_RIGHT
		event.physical_keycode = KEY_RIGHT
		event.pressed = true
		event.echo = echo
		page.get_viewport().push_input(event)
		await settle()
	eq(_saved(), 10, "the press and its repeat")


func test_a_host_that_cannot_host_has_no_row() -> void:
	var holder := TCPServer.new()
	holder.listen(0, LOOPBACK)
	await open_host(Vector2i(1280, 800), [MADE_UP], holder.get_local_port())
	check(not _laps().is_visible_in_tree(), "no row without hosting")
	holder.stop()
