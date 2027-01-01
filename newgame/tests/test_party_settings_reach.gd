## Settings on a TV, worked with the arrow keys and OK alone, and the choice made there in the party's next race.
extends "res://tests/party_whole_case.gd"

const FakeGpu := preload("res://tests/fake_gpu.gd")
const Gate := preload("res://scripts/party/screens/settings_gate.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")

## Presses of the four arrows, round and round, before a button counts as out of reach.
const ARROW_PRESSES := 24
const ARROWS: Array[Key] = [KEY_DOWN, KEY_RIGHT, KEY_UP, KEY_LEFT]

var _drawing := FakeGraphicsFile.new("")


## A screen faster than 60 Hz, so that "Extra smooth" is on offer, with its picture choices kept in one file.
func _page(kind: Page.Kind, size: Vector2i) -> Page:
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = Rect2(Vector2.ZERO, size)
	page.graphics = Graphics.new(_drawing, func() -> float: return 120.0, Graphics.Kind.MOBILE, FakeGpu.new())
	page.has_touch = func() -> bool: return kind != Page.Kind.TV
	await mount(page, size)
	return page


func _key(code: Key) -> void:
	past_fresh(big)
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		big.get_viewport().push_input(event)
	await settle()


## Arrow keys until the button has the focus, then OK. False when the arrows never get there.
func _remote_presses(node_name: String) -> bool:
	for i in ARROW_PRESSES:
		var at := big.get_viewport().gui_get_focus_owner()
		if at != null and at.name == node_name:
			await _key(KEY_ENTER)
			return true
		await _key(ARROWS[(i / 2) % ARROWS.size()])
	check(false, "the arrows reach " + node_name)
	return false


## Up arrows only, until the button has the focus, then OK. Back is the top line, so up always reaches it.
func _up_presses(node_name: String) -> bool:
	for i in ARROW_PRESSES:
		var at := big.get_viewport().gui_get_focus_owner()
		if at != null and at.name == node_name:
			await _key(KEY_ENTER)
			return true
		await _key(KEY_UP)
	check(false, "the up arrow reaches " + node_name)
	return false


func _motion_words() -> String:
	var button := seen(big, "Motion") as Button
	return "" if button == null else button.text


func test_a_tvs_remote_turns_extra_smooth_on_and_the_partys_next_race_runs_with_it() -> void:
	await open_big(Page.Kind.TV)
	check(big.go_back(), "from the lobby to the title")
	await settle()
	if not await _remote_presses("Settings"):
		return
	eq(_motion_words(), "Extra smooth: Off", "off at first")
	if not await _remote_presses("Motion"):
		return
	eq(_motion_words(), "Extra smooth: On", "turned on")
	if not await _up_presses("Back"):
		return
	if not await _remote_presses("Host"):
		return
	check(big.host != null, "a lobby again")
	big.host.set_process(false)
	big.host.party_host.options.laps = 1
	var mia := await add_phone("Mia")
	await press(mia, "ImReady")
	# A cap the race has to replace: no cap with the choice on, 60 with it off.
	var before := Engine.max_fps
	Engine.max_fps = 30
	await start_three_games()
	await to_phase(Party.Phase.GAME)
	await settle()
	eq(Engine.max_fps, 0, "the race's frame cap")
	Engine.max_fps = before


## A tablet with a finger is BIG, but its title walks by arrows and OK like a TV's. The camera and stick rows are
## the finger's: the picture switches alone would also give a Settings button, so the walk has to reach these.
func test_a_tablet_with_a_finger_keyboard_walks_settings_camera_back_and_the_main_way() -> void:
	await open_big(Page.Kind.BIG)
	check(big.go_back(), "from the lobby to the title")
	await settle()
	if not await _remote_presses("Settings"):
		return
	if not await _remote_presses("camera_view_2"):
		return
	eq(Sliders.load_from(big.race_file).camera_view, CameraAbove.View.BEHIND, "the third choice is Behind")
	if not await _up_presses("Back"):
		return
	if not await _remote_presses("Host"):
		return
	check(big.host != null, "the main way opens a lobby again")


func test_a_tablet_with_a_finger_keyboard_walks_settings_stick_back_and_play() -> void:
	await open_big(Page.Kind.BIG)
	check(big.go_back(), "from the lobby to the title")
	await settle()
	if not await _remote_presses("Settings"):
		return
	# Plus is right of the row's first button, which the round-and-round walk steps past: down, then right.
	await _key(KEY_DOWN)
	await _key(KEY_RIGHT)
	if not await _remote_presses("stick_size_plus"):
		return
	# A new player's stick is 200%, a step is 10 points.
	var size := Tuning.from_text(GraphicsFile.new(Gate.default_tuning_path).read()).stick_size
	check(is_equal_approx(size, 2.1), "one step up from 200%%: %s" % size)
	if not await _up_presses("Back"):
		return
	# Play is right of the row's first button, which the round-and-round walk steps past: down, then right.
	await _key(KEY_DOWN)
	await _key(KEY_RIGHT)
	if not await _remote_presses("Play"):
		return
	if not await _remote_presses("Done"):
		return
	check(seen(big, "Start") != null and seen(big, "MyHead") != null, "Play here opens its lobby with Start")
