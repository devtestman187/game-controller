## A page that has just come up on a phone takes no press for half a second, and neither does the system's Back: real
## presses, by finger and by the OK key, through the shell's viewport, against a real party host over loopback.
extends "res://tests/party_phone_case.gd"

const StartPage := preload("res://scripts/start.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")

## Past a page's half second.
const CALM_S := 0.6
## A child's second press.
const SOON_S := 0.1


func _wait(seconds: float) -> void:
	# The first call sees the page in front.
	shell.pass_time(0.0)
	shell.pass_time(seconds)


func _centre(node_name: String) -> Vector2:
	return (_seen(node_name) as Control).get_global_rect().get_center()


## A finger as the engine reports it: the mouse it makes of the finger, then the touch.
func _finger(at: Vector2) -> void:
	for down: bool in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.device = InputEvent.DEVICE_ID_EMULATION
		mouse.position = at
		mouse.global_position = at
		mouse.pressed = down
		shell.get_viewport().push_input(mouse)
		_touch(0, at, down)
	await _heard()


func _ok() -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.physical_keycode = KEY_ENTER
		key.pressed = down
		shell.get_viewport().push_input(key)
	await _heard()


## This phone leads and has won the first game of `games`.
func _to_results(games: int) -> void:
	await _to_game(SCREENS[0], games)
	var result := Result.new()
	var places: Array[int] = [1, 2]
	result.places = places
	check(hosting.party.game_done(result), "the game is done")
	await _heard()


## The moment after the game, as the leader: past its first deaf time, a finger on "Go on". Returns where that was.
func _go_on_after() -> Vector2:
	# 16 pictures of 100 ms, past the party's 1.5 s; the page's own wait is passed too.
	settle(16)
	await _heard()
	_wait(1.6)
	var go_on := _seen("GoOn")
	check(go_on != null, "Go on is there")
	if go_on == null:
		return Vector2.ZERO
	var at := _centre("GoOn")
	await _finger(at)
	await _heard()
	return at


func _last_next_twice(by_key: bool) -> void:
	await _to_results(1)
	_wait(CALM_S)
	var at := _centre("Next")
	var points := hosting.party.player(1).points
	check(points > 0, "the winner has points")
	for i in 2:
		if by_key:
			await _ok()
		else:
			await _finger(at)
		_wait(SOON_S)
	eq(hosting.party.phase, Party.Phase.REWARD, "the second press: the moment stays")
	var go_on_at: Vector2 = await _go_on_after()
	await _finger(go_on_at)
	eq(hosting.party.phase, Party.Phase.END, "the end stays")
	eq(hosting.party.player(1).points, points, "the points")
	check(_seen("Again") != null, "the champion page is there")


func test_the_last_next_game_twice_by_ok_leaves_the_champion() -> void:
	await _last_next_twice(true)


func test_the_last_next_game_twice_by_finger_leaves_the_champion() -> void:
	await _last_next_twice(false)


func test_results_then_board_a_second_press_stays_on_the_board() -> void:
	await _to_results(5)
	_wait(CALM_S)
	var at := _centre("Next")
	await _finger(at)
	_wait(SOON_S)
	await _finger(at)
	eq(hosting.party.phase, Party.Phase.REWARD, "the second press: the moment stays")
	var go_on_at: Vector2 = await _go_on_after()
	eq(hosting.party.phase, Party.Phase.BOARD, "Go on")
	_wait(SOON_S)
	await _finger(go_on_at)
	eq(hosting.party.phase, Party.Phase.BOARD, "a press right after Go on")
	_wait(CALM_S)
	await _finger(at)
	check(hosting.party.phase != Party.Phase.BOARD, "one calm press works")


func test_keep_playing_twice_over_the_results_does_not_press_next_game() -> void:
	await _to_results(5)
	hosting.ask(Asks.What.PAUSE, hosting.party.turn)
	await _heard()
	_wait(CALM_S)
	var at := _centre("Keep")
	await _finger(at)
	eq(hosting.party.paused, false, "keeps playing")
	_wait(SOON_S)
	await _finger(at)
	eq(hosting.party.phase, Party.Phase.RESULTS, "Next game was not pressed")


## The host's end of this phone's line closes without a word.
func _drop_line() -> void:
	var client := _phone().player.client
	server._links[server.connection_of(client.seat())].socket.close(-1)
	for i in MOST_PICTURES:
		if client.state() != JoinClient.State.PLAYING:
			break
		_phone().player.picture(5)
		OS.delay_msec(1)
	await _frames()


func test_presses_on_the_lost_page_that_just_came_up_do_not_leave_the_party() -> void:
	await _in_lobby()
	_wait(CALM_S)
	await _drop_line()
	var at := _centre("LostBack")
	for i in 2:
		await _finger(at)
		_wait(SOON_S)
	check(joining(shell).phone != null, "still in the party")
	_wait(CALM_S)
	await _finger(at)
	check(joining(shell).phone == null, "one calm press leaves")


func test_the_name_page_that_just_came_up_takes_no_press() -> void:
	# The base's settle() steps a room.
	open_room(0)
	shell = Shell.new()
	shell.kind = Shell.Kind.PHONE
	shell.safe = SCREENS[0][1]
	await mount(shell, SCREENS[0][0])
	await _frames()
	_wait(CALM_S)
	await _finger(_centre("Join"))
	check(joining(shell).namer != null, "the name page")
	_wait(SOON_S)
	await _finger(_centre("Done"))
	check(joining(shell).namer != null, "Done was swallowed")


func test_the_systems_back_is_swallowed_on_a_phones_page_that_just_came_up() -> void:
	await _to_results(5)
	check(shell.swallows_back(), "just come up")
	_wait(CALM_S)
	check(not shell.swallows_back(), "one calm Back works")


## This phone on the join page, searching, with no big screen yet.
func _join_page() -> void:
	NameFile.new().keep("Mia")
	# The base's settle() steps a room.
	open_room(0)
	shell = Shell.new()
	shell.kind = Shell.Kind.PHONE
	shell.safe = SCREENS[0][1]
	await mount(shell, SCREENS[0][0])
	await _frames()
	(_seen("Join") as Button).pressed.emit()
	await _frames()
	_phone().player.set_process(false)
	_wait(CALM_S)


## The system's Back, as start.gd hands it to the shell.
func _system_back() -> void:
	if not shell.swallows_back():
		shell.go_back()
	await _frames()


func test_a_second_quick_back_from_the_typing_page_does_not_leave_joining() -> void:
	await _join_page()
	_phone().player.found_view.type_button.pressed.emit()
	await _frames()
	_wait(CALM_S)
	await _system_back()
	check(joining(shell).phone != null and not _phone().player.form.visible, "the first Back goes to the search")
	_wait(SOON_S)
	await _system_back()
	check(joining(shell).phone != null, "the second did not leave joining")
	_wait(CALM_S)
	await _system_back()
	check(joining(shell).phone == null, "one calm Back does")


func test_the_code_page_that_just_came_up_takes_no_back() -> void:
	await _join_page()
	var player := _phone().player
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": 1, "name": "Den"})
	player.picture(PICTURE_MS)
	await _frames()
	check(player.found_view.code.is_visible_in_tree(), "the code page")
	await _system_back()
	check(joining(shell).phone != null, "swallowed")
	_wait(CALM_S)
	await _system_back()
	check(joining(shell).phone == null, "one calm Back leaves")


func test_the_systems_back_is_never_swallowed_on_the_steering_page() -> void:
	await _to_game()
	check(not shell.swallows_back(), "Back pauses the race at once")


func test_a_finger_held_from_before_the_race_steers() -> void:
	await _to_card()
	_touch(0, Vector2(100, 250), true)
	settle(CARD_PICTURES)
	await _heard()
	check(until(func() -> bool: return _phone().player.race.driving()), "the race is told")
	await _frames()
	_touch(0, Vector2(120, 250), true)
	eq(_phone().player.race.x(), -1.0, "steers left")
	_touch(0, Vector2(120, 250), false)


func test_a_finger_put_down_in_the_first_half_second_steers() -> void:
	await _to_game()
	shell.pass_time(SOON_S)
	_touch(0, Vector2(100, 250), true)
	eq(_phone().player.race.x(), -1.0, "steers left")
	_touch(0, Vector2(100, 250), false)


## Setup over the lobby: two Backs from the title.
func test_the_back_notification_twice_does_not_skip_two_pages() -> void:
	open_room(0)
	var start := (load("res://scenes/start.tscn") as PackedScene).instantiate() as StartPage
	start.args = PackedStringArray()
	start.results = SpeedResults.new(FakeResults.new())
	# A Back that runs out of pages would quit the test run.
	start.quit_app = func() -> void: pass
	await mount(start, Vector2i(1280, 800))
	# The start page looks for its title a frame later, so it must still be in the tree then.
	await _frames()
	start.open("party")
	var page := start.current as Shell
	await settle()
	page.title.main.pressed.emit()
	await settle()
	page.host.set_process(false)
	(page.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	check(page.setup != null, "setup is open")
	page.pass_time(0.0)
	page.pass_time(CALM_S)
	start.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	page.pass_time(SOON_S)
	start.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await settle()
	check(page.setup == null, "the first Back closed setup")
	check(page.host != null and not page.title.visible, "the second did not leave the lobby")
	page.pass_time(CALM_S)
	start.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await settle()
	check(page.host == null and page.title.visible, "one calm Back works")
