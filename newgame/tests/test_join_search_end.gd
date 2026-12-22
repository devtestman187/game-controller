## When the Join page's search ends or is dropped: no send ever works, "Type it" is opened, and both ways Back. The
## sweep runs over a socket with no network; the device is 192.168.1.20.
extends "res://tests/join_player_case.gd"

const SweepFinder := preload("res://scripts/join/sweep_finder.gd")
const FakeSocket := preload("res://tests/fake_udp_socket.gd")

var socket := FakeSocket.new()


func _interfaces() -> Array:
	return [{"name": "wlan0", "friendly": "wlan0", "addresses": ["192.168.1.20"]}]


func _open_sweeping() -> void:
	await open_finding(1, Vector2i(1280, 800), null, func(page_: JoinPage) -> void:
		page_.make_finder = func(_own: Callable) -> SweepFinder:
			return SweepFinder.new(socket, _interfaces, 47810))


func _line() -> String:
	return joiner.found_view.line.text


## Pictures of 100 ms.
func _pictures(count: int) -> void:
	for i in count:
		joiner.picture(100)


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
