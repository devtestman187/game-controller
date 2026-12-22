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


func test_a_host_that_cannot_host_has_no_row() -> void:
	var holder := TCPServer.new()
	holder.listen(0, LOOPBACK)
	await open_host(Vector2i(1280, 800), [MADE_UP], holder.get_local_port())
	check(not _laps().is_visible_in_tree(), "no row without hosting")
	holder.stop()
