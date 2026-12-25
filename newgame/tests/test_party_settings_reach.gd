## Settings on a TV, worked with the arrow keys and OK alone, and the choice made there in the party's next race.
extends "res://tests/party_whole_case.gd"

const FakeGpu := preload("res://tests/fake_gpu.gd")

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
	if not await _remote_presses("Back"):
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
