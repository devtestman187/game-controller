## A press on the title before the game is in: kept, shown, and acted on once, whenever it comes.
extends "res://tests/title_front_case.gd"


func test_the_title_is_built_under_the_faces_and_the_party_waits() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	check(page.front != null, "a title in front")
	if page.front == null:
		return
	eq(world.ran, 3, "steps run")
	eq(world.begun, [true] as Array[bool], "the show begins once")
	await until(func() -> bool: return page.get_node_or_null("Leaving") == null)
	check(page.get_node_or_null("Loading") == null, "the faces are gone")
	eq(parties.size(), 0, "no party page while the code is out")
	eq(world.laid.size(), 2, "the street is told where the name ends and the buttons begin")
	var focused := page.get_viewport().gui_get_focus_owner()
	eq(str(focused.name) if focused != null else "", "Join", "a phone's main button has the focus")


func test_a_press_in_the_first_picture_fills_and_another_changes_it() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	if page.front == null:
		check(false, "no title in front")
		return
	var title: MadeTitle = page.front.get("title")
	touch(button(page, "Join"), true)
	touch(button(page, "Join"), false)
	await settle()
	eq(title.filled, [&"join", 0.0], "pressed, nothing read yet")
	held.got = 2
	await settle()
	eq(title.filled, [&"join", 0.5], "fills with the reader")
	button(page, "Play").pressed.emit()
	await settle()
	eq(title.filled, [&"play", 0.5], "another button changes it")
	button(page, "Play").pressed.emit()
	await settle()
	eq(title.filled, [&"play", 0.5], "the same again keeps it")
	eq(parties.size(), 0, "not yet")


func test_back_takes_the_choice_away_and_only_then_leaves() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	if page.front == null:
		check(false, "no title in front")
		return
	var title: MadeTitle = page.front.get("title")
	button(page, "Join").pressed.emit()
	await settle()
	page.go_back()
	await settle()
	eq(title.filled[0], &"", "cleared")
	eq(quits, 0, "the app stays")
	page.go_back()
	eq(quits, 1, "nothing waits: Back leaves")
	let_in()
	world.calm = true
	await until(func() -> bool: return not parties.is_empty())
	eq(parties.size(), 1, "the party page")
	if parties.size() == 1:
		eq(choice_of(parties[0]), &"", "the press that was taken back is not acted on")


## A name whose picture is made when the test says.
class SlowName extends TitleFront.TitleName:
	static var made := false

	func is_ready() -> bool:
		return made


func test_the_show_waits_for_the_names_picture_but_not_forever() -> void:
	for made: bool in [true, false]:
		SlowName.made = false
		TitleFront.make_title = func() -> Title:
			var title := MadeTitle.new()
			title.name_sign.free()
			title.name_sign = SlowName.new()
			return title
		TitleFront.make_world = func() -> TitleWorld:
			world = MadeWorld.new()
			return world
		TitleFront.make_reader = func() -> CodeAhead: return held
		TitleFront.default_kind = func() -> TitleFront.Kind: return TitleFront.Kind.PHONE
		world = null
		start()
		await until(func() -> bool: return world != null and world.ran == 3)
		for i in 20:
			await tree.process_frame
		eq(world.begun.size(), 0, "no show before the name is made")
		SlowName.made = made
		await until(func() -> bool: return not world.begun.is_empty())
		eq(world.begun.size(), 1, "the show, name made: %s" % made)
		unmount()


# Each path's arrival is one step of the bar: a press on either side of each is kept, and the last one counts.
func test_a_press_at_each_step_of_the_reading_is_kept_and_acted_on_once() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	if page.front == null:
		check(false, "no title in front")
		return
	var title: MadeTitle = page.front.get("title")
	var names: Array[String] = ["Join", "Play", "Host", "Play"]
	var ways: Array[StringName] = [&"join", &"play", &"host", &"play"]
	for i in 4:
		held.got = i
		button(page, names[i]).pressed.emit()
		await settle()
		eq(title.filled, [ways[i], i / 4.0], "step %d" % i)
	var street := world.get_instance_id()
	let_in()
	await until(func() -> bool: return not parties.is_empty())
	await settle()
	eq(parties.size(), 1, "one party page")
	if parties.size() == 1:
		eq(choice_of(parties[0]), &"play", "the last choice")
		eq(parties[0].get("kind"), Page.Kind.PHONE, "the same kind of device")
		eq(parties[0].get("graphics"), page.graphics, "the same graphics")
		eq(parties[0].get_meta("street", street), street, "the same street")
	check(page.front == null, "the front is gone")


func test_a_press_in_the_picture_the_code_comes_in_is_acted_on() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	if page.front == null:
		check(false, "no title in front")
		return
	let_in()
	# Before the front has had a picture to see that the code is in.
	button(page, "Host").pressed.emit()
	await until(func() -> bool: return not parties.is_empty())
	eq(parties.size(), 1, "one party page")
	if parties.size() == 1:
		eq(choice_of(parties[0]), &"host", "the choice")


func test_a_finger_still_down_when_the_code_comes_in_keeps_the_page_until_it_is_up() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	if page.front == null:
		check(false, "no title in front")
		return
	world.calm = true
	touch(button(page, "Play"), true)
	let_in()
	for i in 6:
		await tree.process_frame
	eq(parties.size(), 0, "no party page under a finger")
	if page.front == null:
		return
	touch(button(page, "Play"), false)
	await until(func() -> bool: return not parties.is_empty())
	eq(parties.size(), 1, "one party page")
	if parties.size() == 1:
		eq(choice_of(parties[0]), &"play", "the press that was held over")


func test_without_a_press_the_party_page_waits_for_a_calm_picture() -> void:
	var page := await app(TitleFront.Kind.BIG)
	if page.front == null:
		check(false, "no title in front")
		return
	button(page, "Play").grab_focus()
	var street := world
	let_in()
	for i in 6:
		await tree.process_frame
	eq(parties.size(), 0, "not while something moves")
	street.calm = true
	await until(func() -> bool: return not parties.is_empty())
	eq(parties.size(), 1, "then the party page")
	if parties.size() != 1:
		return
	eq(choice_of(parties[0]), &"", "nothing chosen")
	eq(parties[0].get("title_world"), street, "with the street")
	eq(parties[0].call("swallows_back"), false, "it takes a press at once")
	var focused := page.get_viewport().gui_get_focus_owner()
	eq(str(focused.name) if focused != null else "", "Play", "the focus stays on its button")
	check(page.get_node_or_null("UnderPaper") == null, "nothing covers the title")
	var shown: Title = parties[0].get("title")
	shown.main.pressed.emit()
	check(page.get_node_or_null("UnderPaper") != null, "the effects are drawn behind the first page change")


func test_a_choice_that_waits_has_the_effects_drawn_behind_it() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	if page.front == null:
		check(false, "no title in front")
		return
	button(page, "Join").pressed.emit()
	let_in()
	await until(func() -> bool: return not parties.is_empty())
	check(page.get_node_or_null("UnderPaper") != null, "under the paper")
	await until(func() -> bool: return page.get_node_or_null("UnderPaper") == null)
	check(page.get_node_or_null("UnderPaper") == null, "and the paper goes")


func test_settings_pressed_early_opens_once_the_code_is_in() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	if page.front == null:
		check(false, "no title in front")
		return
	var title: MadeTitle = page.front.get("title")
	button(page, "Settings").pressed.emit()
	await settle()
	eq(title.filled[0], TitleList.SETTINGS, "it fills")
	let_in()
	await until(func() -> bool: return not parties.is_empty())
	eq(parties.size(), 1, "the party page")
	if parties.size() == 1:
		eq(choice_of(parties[0]), &"", "no way in")
		var gate: RefCounted = parties[0].get("settings")
		check(gate.get("page") != null, "Settings is open")


func test_test_pages_pressed_early_opens_once_the_code_is_in() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	if page.front == null:
		check(false, "no title in front")
		return
	button(page, "TestPages").pressed.emit()
	await settle()
	check(not page.buttons[0].visible, "not yet")
	let_in()
	await until(func() -> bool: return page.front == null)
	check(page.buttons[0].visible, "the trial page")
	eq(parties.size(), 0, "no party page was asked for")
	page.go_back()
	eq(parties.size(), 1, "Back goes to the party's title")


func test_reading_that_never_ends_is_left_after_30_s_of_pictures() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	if page.front == null:
		check(false, "no title in front")
		return
	button(page, "Join").pressed.emit()
	# Pictures of a quarter second: 119 of them are 29.75 s, the 121st is past 30 s. Longer ones count as a quarter.
	for i in 100:
		page.front.call("_process", 5.0)
	eq(parties.size(), 0, "25 s")
	for i in 30:
		if page.front != null:
			page.front.call("_process", 0.25)
	eq(parties.size(), 1, "past 30 s")


func test_closing_the_app_while_reading_stops_the_reader() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	if page.front == null:
		check(false, "no title in front")
		return
	unmount()
	eq(held.stopped, 1, "stopped")
	# And with the real reader, which is in the middle of a file: the runner fails a test on any engine error.
	page = start()
	await until(func() -> bool: return page.front != null and page.front.get("reader") != null)
	unmount()
	await settle()
	check(not is_instance_valid(page), "closed while reading")


## The engine takes each crossing of the stick's push point for a new push; the title's latch makes them one.
func test_one_push_of_a_stick_moves_one_button_while_the_title_waits() -> void:
	var page := await app(TitleFront.Kind.PHONE)
	if page.front == null:
		check(false, "no title in front")
		return
	# A phone's row, from the left: Play, Join, Host.
	button(page, "Play").grab_focus()
	var seen: Array[String] = []
	for value: float in [0.55, 0.45, 0.55, 0.0]:
		await _stick(value)
		var focused := page.get_viewport().gui_get_focus_owner()
		seen.append("" if focused == null else str(focused.name))
	eq(seen, ["Join", "Join", "Join", "Join"] as Array[String], "the focus")


# Through Input as a real one is, as the engine's own move of the focus asks Input what was just pushed.
func _stick(value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await tree.process_frame


# The real reader, stopped in the middle: what it had asked for is taken, so the engine is left with nothing open.
func test_a_stopped_reader_takes_what_it_asked_for() -> void:
	var paths: Array[String] = ["res://scripts/results_view.gd", "res://scripts/speed_log.gd"]
	var reader := CodeAhead.new(paths)
	reader.poll()
	reader.stop()
	eq(reader.share(), 0.5, "the first one is in")


func test_a_scene_at_the_start_skips_the_title() -> void:
	var page := start(["--scene=speed"])
	await until(func() -> bool: return page.current != null)
	check(page.front == null, "no title in front")
	check(page.current != null and page.current.scene_file_path == "res://scenes/speed.tscn", "the scene")


# The front may not load the party's page, so it has these tables itself: they must say the same.
func test_the_front_offers_the_ways_in_of_the_party_page() -> void:
	eq(TitleFront.Kind.keys(), Page.Kind.keys(), "kinds")
	eq(TitleFront.MAIN_WAY.values(), Page.MAIN_WAY.values(), "main ways")
	eq(TitleFront.OTHER_WAYS.values(), Page.OTHER_WAYS.values(), "other ways")
