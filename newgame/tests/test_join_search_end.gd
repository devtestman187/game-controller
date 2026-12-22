## When the Join page's search ends or is dropped: no send ever works, "Type it" is opened, and both ways Back. The
## sweep runs over a socket with no network; the device is 192.168.1.20.
extends "res://tests/join_player_case.gd"

const SweepFinder := preload("res://scripts/join/sweep_finder.gd")
const FakeSocket := preload("res://tests/fake_udp_socket.gd")
const Start := preload("res://scripts/start.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")

var socket := FakeSocket.new()


func _interfaces() -> Array:
	return [{"name": "wlan0", "friendly": "wlan0", "addresses": ["192.168.1.20"]}]


## `port` is where a typed address is joined.
func _open_sweeping(port := 1) -> void:
	await open_finding(port,Vector2i(1280, 800), null, func(page_: JoinPage) -> void:
		page_.make_finder = func(_own: Callable) -> SweepFinder:
			return SweepFinder.new(socket, _interfaces, 47810))


func _line() -> String:
	return joiner.found_view.line.text


## Pictures of 100 ms.
func _pictures(count: int) -> void:
	for i in count:
		joiner.picture(100)


func _type_it() -> void:
	joiner.found_view.type_button.pressed.emit()
	await settle()


func test_type_it_stops_the_search_and_back_starts_a_new_one() -> void:
	await _open_sweeping()
	_pictures(1)
	await _type_it()
	eq([socket.closed, joiner.finder.running()], [1, false], "closed under the form")
	var sent := socket.sent.size()
	_pictures(30)
	eq([socket.sent.size(), socket.opened], [sent, 1], "silent under the form")
	scene.back_button.pressed.emit()
	await settle()
	_pictures(1)
	eq([socket.opened, joiner.finder.running(), _line()], [2, true, "Looking..."], "a new search")
	check(socket.sent.size() > sent, "asking again")


func test_a_refused_code_on_the_form_starts_no_search() -> void:
	start()
	await _open_sweeping(server.port())
	_pictures(1)
	await _type_it()
	type_in(LOOPBACK, wrong_code())
	check(is_state(JoinClient.State.NEEDS_CODE), "asks for a code")
	_pictures(1)
	eq([joiner.finder.running(), socket.opened], [false, 1], "no search under the form")


## The start page with its Join scene's search running over the fake socket.
func _from_start() -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	page.results = SpeedResults.new(FakeResults.new())
	await mount(page, Vector2i(956, 440))
	page.open("join")
	scene = page.current
	scene.make_finder = func(_own: Callable) -> SweepFinder:
		return SweepFinder.new(socket, _interfaces, 47810)
	scene.join_button.pressed.emit()
	await settle()
	return page


func test_the_pages_back_and_the_system_back_close_the_socket() -> void:
	var ways: Array[Callable] = [
		func(_page: Start) -> void: scene.back_button.pressed.emit(),
		func(page: Start) -> void: page.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST),
	]
	for i in ways.size():
		var page := await _from_start()
		eq([socket.opened, socket.closed], [i + 1, i], "searching, way %d" % i)
		ways[i].call(page)
		eq([socket.closed, page.current], [i + 1, null], "closed, way %d" % i)
		scene = null
		unmount()


func test_a_phone_that_cannot_send_is_told_no_game_was_found() -> void:
	socket.send_result = FAILED
	await _open_sweeping()
	_pictures(90)
	eq(_line(), "Looking...", "at 9 s")
	_pictures(11)
	eq(_line(), "No game found", "after 10 s")
	var view := joiner.found_view
	eq([view.again_button.is_visible_in_tree(), view.type_button.is_visible_in_tree(),
		scene.back_button.is_visible_in_tree()], [true, true, true], "Try again, Type it and Back")
	view.again_button.pressed.emit()
	joiner.picture(100)
	eq(_line(), "Looking...", "a new search")
