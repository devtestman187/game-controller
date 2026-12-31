extends "res://tests/case.gd"
## The way out of a running race: the race's own Back, for a phone with no system Back, and what Back does then.

const Readability := preload("res://tests/readability.gd")
const FakeRace := preload("res://tests/fake_race.gd")
const Start := preload("res://scripts/start.gd")
const RaceScene := preload("res://scripts/race/race_scene.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const PHONE := Vector2i(844, 390)
## Each screen size with all of it safe, then with a notch at each side and a home bar below.
const SCREENS: Array[Vector2i] = [Vector2i(956, 440), Vector2i(844, 390), Vector2i(1280, 800), Vector2i(1920, 1080)]
const NOTCH_PX := 47.0
const BAR_PX := 21.0
## The least a child's finger hits.
const FINGER_PX := 48.0
## "Along the top edge": the HUD's own margin is 2 % of the safe height, so no more than 3 %.
const TOP_SHARE := 0.03


## The race page as the start page opens it, on the start card. Its own clock is off: the tests move the race.
func _open(size := PHONE, safe: Variant = null) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	page.safe = safe
	await mount(page, size)
	page.open("race")
	await settle()
	(page.current as RaceScene).set_process(false)
	return page


func _running(page: Start, steps: int) -> RaceScene:
	var scene: RaceScene = page.current
	scene.start_card.start_pressed.emit()
	for i in steps:
		scene.advance(0.1)
	await settle()
	return scene


func _mouse(page: Start, at: Vector2, down: bool, device := 0) -> void:
	var click := InputEventMouseButton.new()
	click.device = device
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.pressed = down
	page.get_viewport().push_input(click)


## A finger as the engine reports it: the touch, and for the first finger the mouse event made from it.
func _finger(page: Start, index: int, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.position = at
	touch.pressed = down
	page.get_viewport().push_input(touch)
	if index == 0:
		_mouse(page, at, down, InputEvent.DEVICE_ID_EMULATION)


func _key(page: Start, code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	page.get_viewport().push_input(e)


func _tap_key(page: Start, code: Key) -> void:
	_key(page, code, true)
	_key(page, code, false)
	await settle()


func _click_back(page: Start) -> void:
	var at: Vector2 = (page.current as RaceScene).back.get_global_rect().get_center()
	_mouse(page, at, true)
	_mouse(page, at, false)
	await settle()


func _on_a_fresh_card(page: Start, old_line: String, what: String) -> void:
	var scene := page.current as RaceScene
	check(scene != null, what + ": the race page stays")
	if scene == null:
		return
	eq(scene.phase, RaceScene.Phase.CARD, what + ": the start card")
	check(scene.start_card.visible and not scene.hud.visible and not scene.back.visible, what + ": only the card")
	eq(scene.session.sim.time_s, 0.0, what + ": a race not yet run")
	check(scene.session.start_line() != old_line, what + ": a new seed")
	check(scene.race_log.closed, what + ": the speed log is closed")


func test_back_shows_in_the_race_only() -> void:
	var page := await _open()
	var scene: RaceScene = page.current
	check(not scene.back.visible, "not on the start card")
	scene.start_card.sliders_pressed.emit()
	check(not scene.back.visible, "not over the sliders")
	scene.sliders.back.pressed.emit()
	await _running(page, 1)
	check(scene.back.is_visible_in_tree(), "in the countdown")
	# An arrow in a circle instead of the word; its name stays for tests.
	eq([scene.back.text, String(scene.back.name)], ["", "BackFromRace"], "no word, same name")
	var options := Options.new()
	options.laps = 1
	options.car_speed = 3.0
	scene.use_options(options)
	await _running(page, 1500)
	eq(scene.phase, RaceScene.Phase.PLACES, "raced to the end")
	check(not scene.back.visible, "not on the places, which have their own")


func test_a_click_on_back_leaves_the_countdown_and_the_driving_for_a_fresh_race() -> void:
	var page := await _open()
	# 1 step is in the countdown, 60 steps of 0.1 s are well past its 3 s.
	for steps: int in [1, 60]:
		var scene := await _running(page, steps)
		var line: String = scene.session.start_line()
		check(not scene.race_log.closed, "the speed log runs")
		await _click_back(page)
		_on_a_fresh_card(page, line, "after %d steps" % steps)
		if page.current == null:
			return
	var next := await _running(page, 0)
	check(not next.race_log.closed, "the next race has its own log")
	check(next.session.countdown_left_s() > 0.0, "and counts down again")
	eq(next.hud.count_chip.label.text, "3", "from the start")


func test_the_system_back_in_a_race_goes_to_the_start_card_and_from_there_leaves() -> void:
	var page := await _open()
	for way: String in ["Escape", "the app's Back"]:
		var scene := await _running(page, 60)
		var line: String = scene.session.start_line()
		if way == "Escape":
			await _tap_key(page, KEY_ESCAPE)
		else:
			page.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			await settle()
		_on_a_fresh_card(page, line, way)
		if page.current == null:
			return
	await _tap_key(page, KEY_ESCAPE)
	eq(page.current, null, "from the card to the start page")


func test_a_finger_or_mouse_on_back_does_not_steer_and_leaves_nothing_held() -> void:
	var page := await _open()
	var scene := await _running(page, 1)
	var at := scene.back.get_global_rect().get_center()
	# Back is in the right half, where a press would steer right.
	check(at.x > PHONE.x / 2.0, "Back at %s" % at)
	_finger(page, 0, at, true)
	eq(scene.input.steer(), Steer.Kind.NONE, "a finger on Back")
	_finger(page, 0, at, false)
	await settle()
	eq(scene.phase, RaceScene.Phase.CARD, "the finger left the race")
	await _running(page, 1)
	eq(scene.input.steer(), Steer.Kind.NONE, "nothing held in the next race")
	_mouse(page, at, true)
	eq(scene.input.steer(), Steer.Kind.NONE, "the mouse button on Back")
	_mouse(page, at, false)
	await settle()


func test_a_second_finger_on_back_leaves_and_does_not_steer_on_the_way() -> void:
	var page := await _open()
	var scene := await _running(page, 1)
	var left := Vector2(PHONE.x * 0.25, PHONE.y * 0.8)
	var at := scene.back.get_global_rect().get_center()
	_finger(page, 0, left, true)
	_finger(page, 1, at, true)
	# Counted as a press on the right half it would make this straight.
	eq(scene.input.steer(), Steer.Kind.LEFT, "still left")
	_finger(page, 1, at, false)
	await settle()
	eq(scene.phase, RaceScene.Phase.CARD, "a second finger reaches Back")
	eq(scene.input.steer(), Steer.Kind.NONE, "and the first finger's steer is let go")
	_finger(page, 0, left, false)
	await _running(page, 1)
	eq(scene.input.steer(), Steer.Kind.NONE, "nothing held in the next race")


func test_a_steering_finger_that_lifts_over_back_is_let_go_and_stays_racing() -> void:
	var page := await _open()
	var scene := await _running(page, 1)
	_finger(page, 0, Vector2(PHONE.x * 0.25, PHONE.y * 0.8), true)
	_finger(page, 0, scene.back.get_global_rect().get_center(), false)
	await settle()
	eq(scene.input.steer(), Steer.Kind.NONE, "lifted over Back")
	eq(scene.phase, RaceScene.Phase.RACE, "a lift is not a press")


func test_back_takes_no_focus_and_the_arrows_keep_steering() -> void:
	var page := await _open()
	var scene := await _running(page, 1)
	for code: Key in [KEY_LEFT, KEY_RIGHT]:
		_key(page, code, true)
		eq(scene.input.steer(), Steer.Kind.LEFT if code == KEY_LEFT else Steer.Kind.RIGHT, "arrow %d" % code)
		_key(page, code, false)
	await _tap_key(page, KEY_UP)
	await _tap_key(page, KEY_TAB)
	check(page.get_viewport().gui_get_focus_owner() == null, "nothing takes the focus")
	await _tap_key(page, KEY_ENTER)
	eq(scene.phase, RaceScene.Phase.RACE, "OK does not leave")


## The race with every HUD text at its longest and the count showing.
func _full_race(size: Vector2i, safe: Rect2) -> RaceScene:
	var page := await _open(size, safe)
	var scene := await _running(page, 1)
	await _show_longest(scene, 3.0)
	return scene


## With countdown_s 0 the count is gone and the last call shows, which waits while the count does.
func _show_longest(scene: RaceScene, countdown_s: float) -> void:
	var options := Options.new()
	options.laps = 10
	var race := FakeRace.new(options, 1)
	race.lap_shown = 10
	race.bolts_shown = 99
	race.countdown_s = countdown_s
	race.last_call_s = 10.0
	scene.hud.refresh(race, Steer.Kind.LEFT, 0.0)
	await settle()


func _check_place_of_back(scene: RaceScene, size: Vector2i, safe: Rect2) -> void:
	var box := scene.back.get_global_rect()
	var what := "Back %s at %s in %s" % [box, size, safe]
	check(scene.back.is_visible_in_tree(), what + " not shown")
	check(box.size.x >= FINGER_PX and box.size.y >= FINGER_PX, what + " too small")
	check(safe.grow(0.5).encloses(box), what + " outside the safe area")
	check(box.position.y - safe.position.y <= safe.size.y * TOP_SHARE, what + " not along the top")
	var hud := scene.hud
	var others: Array[Rect2] = [hud.place_chip.get_global_rect(), hud.lap_chip.get_global_rect(),
		hud.bolts_chip.get_global_rect(), hud.map.get_global_rect(), hud.arrows.arrow_rect(Steer.Kind.LEFT),
		hud.arrows.arrow_rect(Steer.Kind.RIGHT)]
	for chip: Control in [hud.count_chip, hud.call_chip]:
		if chip.visible:
			others.append(chip.get_global_rect())
	for i in others.size():
		check(others[i].has_area() and not box.intersects(others[i]), what + " meets part %d %s" % [i, others[i]])
		check(safe.grow(0.5).encloses(others[i]), "part %d %s outside %s" % [i, others[i], safe])


func test_back_is_readable_big_and_clear_of_the_hud_at_every_size() -> void:
	for size in SCREENS:
		for safe: Rect2 in [Rect2(Vector2.ZERO, size),
				Rect2(NOTCH_PX, 0, size.x - 2.0 * NOTCH_PX, size.y - BAR_PX)]:
			var scene := await _full_race(size, safe)
			for countdown_s: float in [3.0, 0.0]:
				await _show_longest(scene, countdown_s)
				_check_place_of_back(scene, size, safe)
				var report := Readability.check(scene, Vector2(size))
				eq(report.faults, [] as Array[String], "faults at %s in %s" % [size, safe])
				# The place (number and suffix), the lap (number and "of 10"), the bolts; then the countdown, or the last
				# call's words and number. The round Back has no word.
				eq(report.seen, 6 if countdown_s > 0.0 else 7, "texts at %s" % size)
			unmount()
