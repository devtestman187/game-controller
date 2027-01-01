## The Rally's ending once the party is out of the game while it still ran: it is over at once, whoever did it. No view
## stays, no press is taken, the race's picture is as before and "Next game" answers.
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const PodiumView := preload("res://scripts/race/race_podium_view.gd")
const Device := preload("res://scripts/device.gd")

const SIZE := Vector2i(1280, 720)
const MOST_PICTURES := 1500
const FRAME_MS := 100

var page: Page
var _port := 0
var _save := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_port = _port
		HostPage.default_save_path = _save
		page = null
	server = null


func _party() -> Party:
	return page.host.party_host.party


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)
	await settle()


# The big screen's party of `count` players in a one-lap race, up to the moment the ending has begun `at_ms`.
func _to_ending(count: int, at_ms := 500) -> bool:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("podium_out.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, SIZE)
	page.title.main.pressed.emit()
	page.host.set_process(false)
	for seat in range(1, count + 1):
		_party().join(seat, seat)
	page.host.party_host.options.laps = 1
	page.host.party_host.options.car_speed = 5.0
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(_party())
	for i in MOST_PICTURES:
		var clock := page.host.party_host.podium
		if clock != null and clock.at_ms >= at_ms:
			await settle()
			return true
		page.host.picture(FRAME_MS)
	check(false, "no ending")
	return false


func _view() -> PodiumView:
	if page.rally == null:
		return null
	var found := page.rally.find_children("PodiumView", "", true, false)
	return null if found.is_empty() else found[0] as PodiumView


func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	page.get_viewport().push_input(event, true)


# A finger on the button, after the page's first moment, in which none counts.
func _click(button: Button) -> void:
	past_fresh(page)
	await settle()
	var at := button.get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)
	await _pictures(1)


# The race's page under the results: the ending's view is gone, and its light and camera with it.
func _as_always(what: String) -> void:
	var view := _view()
	check(view == null or not view.showing, what + ": no view")
	if page.rally == null or page.rally.view == null:
		return
	var eye := page.get_viewport().get_camera_3d()
	var race_eye: Camera3D = page.rally.view.camera
	var scene := page.rally.view
	var eyes := scene.get_viewport().get_camera_3d()
	check(eyes == race_eye, what + ": the race's camera, not %s" % [eye])
	var houses := scene.find_child("Houses0", true, false) as MultiMeshInstance3D
	check(houses != null and houses.material_override == null, what + ": the houses in day paint")


# "Next game" at the results answers a finger.
func _next_answers(what: String) -> void:
	eq(_party().phase, Party.Phase.RESULTS, what + ": at the results")
	check(page.results_page != null, what + ": the results page")
	if page.results_page == null:
		return
	await _pictures(1)
	_as_always(what)
	await _click(page.results_page.next)
	check(_party().phase != Party.Phase.RESULTS, what + ": Next game answers, phase %d" % _party().phase)


func _skip_through_pause() -> void:
	check(page.go_back(), "Back asks for Pause")
	await _pictures(1)
	check(page.pause != null, "Pause is up")
	if page.pause != null:
		await _click(page.pause.skip)


func test_skip_this_game_within_1200_ms_leaves_next_game_alive() -> void:
	if not await _to_ending(2):
		return
	await _skip_through_pause()
	await _next_answers("Skip this game")


func test_everybody_leaving_ends_the_ending() -> void:
	if not await _to_ending(2):
		return
	_party().set_here(1, false)
	_party().set_here(2, false)
	await _pictures(1)
	await _next_answers("everybody left")


func test_a_lone_players_dropped_phone_ends_the_ending() -> void:
	if not await _to_ending(1):
		return
	_party().set_here(1, false)
	await _pictures(1)
	await _next_answers("the last phone dropped")


func test_end_party_leaves_no_view() -> void:
	if not await _to_ending(2):
		return
	check(page.go_back(), "Back asks for Pause")
	await _pictures(1)
	await _click(page.pause.end)
	await _click(page.pause.yes)
	eq(_party().phase, Party.Phase.END, "the end")
	check(_view() == null or not _view().showing, "no view")


# Between the ask and the next picture the view is still there: a press is the results' by then.
func test_a_press_before_the_next_picture_reaches_the_results() -> void:
	if not await _to_ending(2):
		return
	check(page.go_back(), "Back asks for Pause")
	await _pictures(1)
	past_fresh(page)
	page.pause.skip.pressed.emit()
	eq(_party().phase, Party.Phase.RESULTS, "skipped")
	if page.results_page == null:
		check(false, "no results")
		return
	past_fresh(page)
	await settle()
	var at := page.results_page.next.get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)
	check(_party().phase != Party.Phase.RESULTS, "Next game answers")


# The remote's OK, or a pad's A, on whatever has the focus.
func _push(event: InputEvent) -> void:
	past_fresh(page)
	event.set("pressed", true)
	page.get_viewport().push_input(event, true)
	var up := event.duplicate() as InputEvent
	up.set("pressed", false)
	page.get_viewport().push_input(up, true)


func _by_buttons(event: InputEvent, what: String) -> void:
	if not await _to_ending(2):
		return
	check(page.go_back(), "Back asks for Pause")
	await _pictures(1)
	if page.pause == null:
		check(false, "no Pause")
		return
	past_fresh(page)
	page.pause.skip.grab_focus()
	_push(event.duplicate() as InputEvent)
	await _pictures(2)
	eq(_party().phase, Party.Phase.RESULTS, what + ": skipped")
	if page.results_page == null:
		check(false, "no results")
		return
	page.results_page.next.grab_focus()
	_push(event.duplicate() as InputEvent)
	await _pictures(1)
	check(_party().phase != Party.Phase.RESULTS, what + ": Next game answers")


func test_the_remotes_ok_skips_and_goes_on() -> void:
	var ok := InputEventKey.new()
	ok.keycode = KEY_ENTER
	await _by_buttons(ok, "remote")


func test_a_pads_a_skips_and_goes_on() -> void:
	# The game's start makes a pad's A the remote's OK.
	Device.add_remote_ok()
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	await _by_buttons(a, "gamepad")


# The finger that skips: down in the ending, up on the results that have come in the meantime.
func test_the_press_that_skips_is_not_carried_into_the_results() -> void:
	if not await _to_ending(2, 1500):
		return
	past_fresh(page)
	var next_at := Vector2(SIZE) * Vector2(0.5, 0.9)
	_mouse(next_at, true)
	check(page.host.party_host.podium.over(), "skipped")
	await _pictures(1)
	eq(_party().phase, Party.Phase.RESULTS, "the results")
	if page.results_page == null:
		return
	# Where "Next game" stands.
	_mouse(page.results_page.next.get_global_rect().get_center(), false)
	await _pictures(2)
	eq(_party().phase, Party.Phase.RESULTS, "the release did not press Next game")
