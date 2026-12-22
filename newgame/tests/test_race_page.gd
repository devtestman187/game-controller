extends "res://tests/case.gd"
## The race page, opened from the start page: card, race, places, the ways back, the inputs and what it leaves behind.

const Readability := preload("res://tests/readability.gd")
const Start := preload("res://scripts/start.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const SpeedResult := preload("res://scripts/speed_result.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")
const RaceScene := preload("res://scripts/race/race_scene.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const PHONE := Vector2i(844, 390)
const PAGE_SIZES: Array[Vector2i] = [Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800), Vector2i(1920, 1080)]
## The longest one-lap race here: 150 s of race time in calls of 0.1 s.
const MOST_CALLS := 1500


## Keeps what the game prints.
class Heard extends Logger:
	var lines: PackedStringArray = []

	func _log_message(message: String, _error: bool) -> void:
		lines.append(message.strip_edges())


func _start(size := PHONE, kept := 0, safe: Variant = null) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	page.safe = safe
	var screen := func() -> float: return 120.0
	page.graphics = Graphics.new(FakeFile.new(), screen, Graphics.Kind.COMPUTER, FakeGpu.new())
	page.results = SpeedResults.new(FakeResults.new())
	for i in kept:
		page.results.add(SpeedResult.new())
	await mount(page, size)
	return page


## The race page as the start page's row opens it, or null.
func _race(page: Start) -> RaceScene:
	var row := page.find_child("Pick_race", false, false) as Button
	if row == null:
		check(false, "no Rally row")
		return null
	row.pressed.emit()
	await settle()
	var scene := page.current as RaceScene
	check(scene != null, "the row opens the race page")
	return scene


## One lap at a quicker car speed, so that a whole race takes little time.
func _short(scene: RaceScene) -> void:
	var options := Options.new()
	options.laps = 1
	options.car_speed = 3.0
	scene.use_options(options)


func _run_to_the_end(scene: RaceScene) -> void:
	for i in MOST_CALLS:
		if scene.phase != RaceScene.Phase.RACE:
			return
		scene.advance(0.1)


## Runs the race to its end as the engine would, one picture at a time, each 100 ms later on the log's clock. Returns
## how many pictures that took.
func _show_pictures_to_the_end(scene: RaceScene) -> int:
	for i in MOST_CALLS:
		if scene.phase != RaceScene.Phase.RACE:
			return i
		scene._process(0.1)
	return MOST_CALLS


func _key(page: Control, code: Key, down_only := false) -> void:
	for down: bool in ([true] if down_only else [true, false]):
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _touch(page: Control, finger: int, x_share: float, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	var size: Vector2 = page.get_viewport().get_visible_rect().size
	e.position = Vector2(size.x * x_share, size.y * 0.8)
	e.pressed = down
	page.get_viewport().push_input(e)
	await settle()


func _shown_buttons(card: Control) -> Array[String]:
	var out: Array[String] = []
	for b: Button in card.get("buttons"):
		if b.visible:
			out.append(b.text)
	return out


func test_the_start_page_lists_rally_and_it_opens_the_start_card() -> void:
	var page := await _start()
	var row := page.find_child("Pick_race", false, false) as Button
	eq(row.text if row != null else "", "Rally", "the row's words")
	var scene := await _race(page)
	if scene == null:
		return
	check(scene.start_card.visible, "the start card shows")
	check(not scene.hud.visible and not scene.places_card.visible, "only the card")
	eq(_shown_buttons(scene.start_card), ["Start", "Sliders", "Back"] as Array[String], "the card's buttons")
	eq((page.get_viewport().gui_get_focus_owner() as Button).text, "Start", "focus for a remote")
	await _key(page, KEY_RIGHT)
	eq((page.get_viewport().gui_get_focus_owner() as Button).text, "Sliders", "right of Start is Sliders")


## A whole race from the card to the places, picture by picture, on a clock that steps 100 ms; returns its start line.
func _first_race(scene: RaceScene) -> String:
	var heard := Heard.new()
	OS.add_logger(heard)
	var finishes := [0]
	scene.finished.connect(func() -> void: finishes[0] += 1)
	_short(scene)
	var now_usec := [0]
	scene.clock = func() -> int:
		now_usec[0] += 100000
		return now_usec[0]
	scene.start_card.start_pressed.emit()
	eq(scene.phase, RaceScene.Phase.RACE, "Start races")
	check(scene.hud.visible and not scene.start_card.visible, "the HUD in place of the card")
	var first_line: String = scene.session.start_line()
	check(heard.lines.has(first_line), "the start line is printed: %s" % first_line)
	var pictures := _show_pictures_to_the_end(scene)
	eq(scene.phase, RaceScene.Phase.PLACES, "the race ends at the places")
	eq(finishes[0], 1, "finished sent once")
	_check_places_and_speed_line(scene, heard, pictures)
	OS.remove_logger(heard)
	return first_line


func _check_places_and_speed_line(scene: RaceScene, heard: Heard, pictures: int) -> void:
	check(scene.places_card.visible and not scene.hud.visible, "only the places card")
	var order: Array[String] = scene.session.places()
	eq(scene.places_card.rows[0].text.begins_with("1st"), true, "first row")
	eq(scene.places_card.rows[order.find("you")].text.ends_with("You"), true, "the player's row")
	var line: String = scene.race_log.final_line
	check(line.begins_with("SPEED-FINAL scene=race "), "the speed log: '%s'" % line)
	check(heard.lines.has(line), "the speed line is printed")
	# The last picture ends the race and is not timed, the first only starts the clock, and the log leaves out its first
	# 5 s, which is 50 pictures of 100 ms.
	check(pictures > 100, "only %d pictures" % pictures)
	check(line.contains(" frames=%d " % (pictures - 52)), "%d pictures, the speed log: '%s'" % [pictures, line])


func test_a_race_from_start_to_places_then_again_and_back() -> void:
	var page := await _start()
	var scene := await _race(page)
	if scene == null:
		return
	var first_line := _first_race(scene)
	scene.places_card.again_pressed.emit()
	eq(scene.phase, RaceScene.Phase.RACE, "Again races at once")
	check(scene.session.start_line() != first_line, "a new seed")
	eq(scene.session.sim.time_s, 0.0, "a new race")
	_run_to_the_end(scene)
	eq(scene.phase, RaceScene.Phase.PLACES, "the second race ends")
	scene.places_card.back_pressed.emit()
	eq(scene.phase, RaceScene.Phase.CARD, "Back on the places goes to the start card")
	check(scene.start_card.visible and not scene.places_card.visible, "the start card again")
	scene.start_card.start_pressed.emit()
	_run_to_the_end(scene)
	await _key(page, KEY_ESCAPE)
	eq(page.current, scene, "Escape on the places keeps the page")
	eq(scene.phase, RaceScene.Phase.CARD, "Escape on the places goes to the start card, as its Back does")
	await _key(page, KEY_ESCAPE)
	eq(page.current, null, "Escape on the start card leaves the race")


## In the countdown and the race, Back goes to the start card (test_race_leave.gd); only from there does it leave.
func test_back_leaves_from_the_card_and_goes_to_it_from_the_countdown_and_the_race() -> void:
	var page := await _start()
	var scene := await _race(page)
	if scene == null:
		return
	scene.start_card.back_pressed.emit()
	eq(page.current, null, "the card's Back")
	await _race(page)
	await _key(page, KEY_ESCAPE)
	eq(page.current, null, "Escape on the card")
	scene = await _race(page)
	scene.start_card.start_pressed.emit()
	scene.advance(0.1)
	check(scene.session.countdown_left_s() > 0.0, "still counting")
	await _key(page, KEY_ESCAPE)
	eq(page.current, scene, "Escape in the countdown keeps the page")
	eq(scene.phase, RaceScene.Phase.CARD, "on its start card")
	scene.start_card.start_pressed.emit()
	for i in 40:
		scene.advance(0.1)
	eq(scene.session.countdown_left_s(), 0.0, "driving")
	page.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	eq(page.current, scene, "the app's Back in the race keeps the page")
	eq(scene.phase, RaceScene.Phase.CARD, "on its start card")
	page.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	eq(page.current, null, "and from there leaves")


func test_both_halves_at_once_steer_straight_through_real_events() -> void:
	var page := await _start()
	var scene := await _race(page)
	if scene == null:
		return
	scene.start_card.start_pressed.emit()
	await _touch(page, 0, 0.25, true)
	eq(scene.input.steer(), Steer.Kind.LEFT, "the left half")
	scene.advance(0.1)
	eq(scene.hud.arrows.lit, Steer.Kind.LEFT, "the arrow lights")
	await _touch(page, 1, 0.75, true)
	eq(scene.input.steer(), Steer.Kind.NONE, "both halves")
	await _touch(page, 0, 0.25, false)
	eq(scene.input.steer(), Steer.Kind.RIGHT, "the right half is left")
	await _touch(page, 1, 0.75, false)
	await _key(page, KEY_LEFT, true)
	eq(scene.input.steer(), Steer.Kind.LEFT, "a key")


func test_a_held_mouse_button_steers_through_real_events() -> void:
	var page := await _start()
	var scene := await _race(page)
	if scene == null:
		return
	scene.start_card.start_pressed.emit()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = Vector2(PHONE.x * 0.75, PHONE.y * 0.8)
		click.pressed = down
		page.get_viewport().push_input(click)
		eq(scene.input.steer(), Steer.Kind.RIGHT if down else Steer.Kind.NONE, "button down %s" % down)


func test_a_lost_focus_and_an_unplugged_pad_let_go() -> void:
	var page := await _start()
	var scene := await _race(page)
	if scene == null:
		return
	scene.start_card.start_pressed.emit()
	await _touch(page, 0, 0.25, true)
	scene.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	eq(scene.input.steer(), Steer.Kind.NONE, "focus lost")
	var press := InputEventJoypadButton.new()
	press.device = 2
	press.button_index = JOY_BUTTON_DPAD_RIGHT
	press.pressed = true
	page.get_viewport().push_input(press)
	eq(scene.input.steer(), Steer.Kind.RIGHT, "the pad")
	Input.joy_connection_changed.emit(2, false)
	eq(scene.input.steer(), Steer.Kind.NONE, "unplugged")


func test_the_sliders_seam_takes_options_and_passes_the_button_on() -> void:
	var page := await _start()
	var scene := await _race(page)
	if scene == null:
		return
	var asked := [0]
	scene.sliders_requested.connect(func() -> void: asked[0] += 1)
	scene.start_card.sliders_pressed.emit()
	eq(asked[0], 1, "the button's signal")
	scene.sliders.back.pressed.emit()
	var options := Options.new()
	options.laps = 2
	scene.use_options(options)
	eq(scene.session.sim.settings.laps, 2, "counts at once")
	scene.start_card.start_pressed.emit()
	eq(scene.session.sim.settings.laps, 2, "and in the race")


func test_the_page_keeps_to_the_safe_area_and_follows_a_resize() -> void:
	# A notch at each side and a home bar below.
	var safe := Rect2(47, 0, 750, 369)
	var page := await _start(PHONE, 0, safe)
	var scene := await _race(page)
	if scene == null:
		return
	scene.start_card.start_pressed.emit()
	scene.advance(0.1)
	check(safe.encloses(scene.hud.place_chip.get_global_rect()),
		"place chip %s" % scene.hud.place_chip.get_global_rect())
	var before: Vector2 = scene.hud.map.size
	scene.safe = null
	(page.get_viewport() as SubViewport).size = Vector2i(1280, 800)
	await settle()
	check(scene.hud.map.size.y > before.y, "the map grows: %s then %s" % [before, scene.hud.map.size])


func _start_page_targets(page: Start) -> Array[Control]:
	var out: Array[Control] = []
	for node_name: String in ["Pick_speed", "Pick_rally", "Pick_join", "Pick_shape", "Pick_race", "Motion",
			"Upscale", "LastResults"]:
		var node := page.find_child(node_name, false, false) as Button
		if node == null or not node.visible:
			check(false, "%s not shown" % node_name)
			continue
		check(node.size.y >= 48.0, "%s %.1f px high" % [node_name, node.size.y])
		out.append(node)
	return out


func test_the_start_page_fits_with_rally_both_toggles_and_last_results() -> void:
	for size in PAGE_SIZES:
		var page := await _start(size, 1)
		var r: Dictionary = Readability.check(page, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		var shown := _start_page_targets(page)
		for extra: String in ["Title", "Hint"]:
			shown.append(page.find_child(extra, false, false) as Control)
		for i in shown.size():
			check(Rect2(Vector2.ZERO, size).encloses(shown[i].get_global_rect()), "%s cut off" % shown[i].name)
			for j in range(i + 1, shown.size()):
				check(not shown[i].get_global_rect().intersects(shown[j].get_global_rect()),
					"%s runs into %s at %s" % [shown[i].name, shown[j].name, size])
		unmount()


func test_closing_leaves_nothing_behind() -> void:
	var page := await _start()
	await settle()
	var viewport := page.get_viewport()
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var pads := Input.joy_connection_changed.get_connections().size()
	var sized := viewport.size_changed.get_connections().size()
	var msaa := viewport.msaa_3d
	var scene := await _race(page)
	if scene == null:
		return
	scene.start_card.start_pressed.emit()
	scene.advance(0.1)
	# Out of the tree and not yet freed: the engine drops a freed node's connections itself, so only here does it show
	# what the scene closed.
	page.remove_child(scene)
	eq(Input.joy_connection_changed.get_connections().size(), pads, "pad signal")
	eq(viewport.size_changed.get_connections().size(), sized, "resize signal")
	eq(viewport.msaa_3d, msaa, "smoothing put back")
	scene.free()
	page.current = null
	await settle()
	eq(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), orphans, "orphan nodes")
	eq(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), nodes, "nodes")
