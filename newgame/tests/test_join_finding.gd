## The Join page with its finder: what it shows while the finder searches, joining a found host, the join number,
## the host that worked last, and when the finder is stopped. Every finder here is a fake or has a fake socket.
extends "res://tests/join_player_case.gd"

const FakeFinder := preload("res://scripts/join/fake_finder.gd")
const SweepFinder := preload("res://scripts/join/sweep_finder.gd")
const LastHostFile := preload("res://scripts/join/last_host_file.gd")
const FakeSocket := preload("res://tests/fake_udp_socket.gd")


func _finder() -> FakeFinder:
	return joiner.finder as FakeFinder


func _say(address: String, port := 47810) -> void:
	_finder().say({"address": address, "port": port, "name": "TV"})


func _line() -> String:
	return joiner.found_view.line.text


## A device on one made-up network, or with `loopback_ok` one that is 127.0.0.2.
func _network(address: String) -> Callable:
	return func() -> Array: return [{"name": "wlan0", "friendly": "wlan0", "addresses": [address]}]


## Presses Join on the found host with the server's code.
func _join_found() -> void:
	joiner.found_view.code.text = server.code()
	joiner.found_view.join_button.pressed.emit()


func test_join_opens_searching_and_starts_the_finder() -> void:
	await open_finding(1)
	check(joiner.finder is FakeFinder, "the test base's finder, not one on the network")
	eq(_finder().begun if _finder() != null else 0, 1, "started")
	check(joiner.found_view.is_visible_in_tree(), "find view shown")
	check(not joiner.form.is_visible_in_tree(), "no form yet")
	eq(_line(), "Looking...", "searching")
	check(joiner.found_view.type_button.has_focus(), "Type it has focus")


func test_hosts_show_at_once_and_none_only_after_the_search() -> void:
	await open_finding(1)
	joiner.picture(100)
	eq(_line(), "Looking...", "nothing yet")
	_say("10.1.2.37")
	joiner.picture(100)
	eq(_line(), "Found TV 37", "one, while still searching")
	_finder().gone("10.1.2.37")
	joiner.picture(100)
	eq(_line(), "Looking...", "gone while searching")
	_finder().over = true
	joiner.picture(100)
	eq(_line(), "No game found", "none once the search is over")
	_say("10.1.2.37")
	_say("10.1.2.12")
	joiner.picture(100)
	eq(_line(), "Pick one", "several")
	for i in 9:
		_say("10.1.2.%d" % (40 + i))
	joiner.picture(100)
	eq(_line(), "Pick one", "too many")
	var offered: Array[String] = []
	for button: Button in joiner.found_view.host_buttons:
		offered.append(button.text if button.visible else "")
	eq(offered, ["TV 37", "TV 12", "TV 40", "TV 41"] as Array[String], "the first four heard of eleven")


## Presses OK on the first entry of the list, through the GUI.
func _ok_on_the_list() -> void:
	joiner.found_view.host_buttons[0].grab_focus()
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.physical_keycode = KEY_ENTER
		e.pressed = down
		joiner.get_viewport().push_input(e)


func test_the_pages_pictures_pass_the_lists_wait() -> void:
	await open_finding(1)
	_say("10.1.2.37")
	_say("10.1.2.12")
	joiner.picture(100)
	_ok_on_the_list()
	eq(_line(), "Pick one", "OK as the list came")
	# Five pictures of 100 ms: the list's half second.
	for i in 5:
		joiner.picture(100)
	_ok_on_the_list()
	check(_line().begins_with("Found "), "OK after the wait, line: %s" % _line())


func test_try_again_searches_again() -> void:
	await open_finding(1)
	_finder().over = true
	joiner.picture(100)
	joiner.found_view.again_button.pressed.emit()
	joiner.picture(100)
	eq(_line(), "Looking...", "searching")
	eq(_finder().searches, 1, "asked to search again")


func test_joining_a_found_host_stops_the_finder_and_saves_it() -> void:
	start()
	await open_finding(1)
	# The host's port comes from its answer, not from the page's.
	_say(LOOPBACK, server.port())
	joiner.picture(100)
	_join_found()
	check(not joiner.finder.running(), "stopped while connecting")
	eq(joiner.last_host.read(), "", "nothing saved before the welcome")
	check(is_state(JoinClient.State.PLAYING), "seated: state %d" % joiner.client.state())
	check(not joiner.finder.running(), "stopped while playing")
	eq(joiner.last_host.read(), LOOPBACK, "saved")
	eq(joiner.finder.last_good, LOOPBACK, "asked first next time")


func test_a_wrong_code_keeps_the_host_on_screen_and_searches_again() -> void:
	start()
	await open_finding(1)
	_say(LOOPBACK, server.port())
	joiner.picture(100)
	joiner.found_view.code.text = wrong_code()
	joiner.found_view.join_button.pressed.emit()
	check(is_state(JoinClient.State.NEEDS_CODE), "asks for a code")
	joiner.picture(100)
	check(joiner.finder.running(), "searching again")
	eq(_line(), "Found TV 1", "host still shown")
	eq(joiner.found_view.message.text, "Wrong code. Try again.", "said")
	eq(joiner.found_view.code.text, "", "the code box is empty for the next try")
	eq(joiner.last_host.read(), "", "a refused host is not saved")


func test_five_wrong_codes_empty_the_box_for_the_new_code() -> void:
	start()
	await open_finding(1)
	_say(LOOPBACK, server.port())
	joiner.picture(100)
	for i in 5:
		joiner.found_view.code.text = wrong_code()
		joiner.found_view.join_button.pressed.emit()
		check(is_state(JoinClient.State.NEEDS_CODE), "asks again")
		# After 3 wrong codes this device waits 5 s before the host looks at another.
		if i == 2:
			server.step(5000)
	eq(joiner.found_view.message.text, "Too many tries. Get the new code.", "said")
	eq(joiner.found_view.code.text, "", "the code box is empty for the new code")


## The emptied box keeps the player's claim on the host the code was typed for.
func test_the_only_host_stays_after_a_wrong_code_when_a_second_one_answers() -> void:
	start()
	await open_finding(1)
	_say(LOOPBACK, server.port())
	joiner.picture(100)
	joiner.found_view.code.text = wrong_code()
	joiner.found_view.join_button.pressed.emit()
	check(is_state(JoinClient.State.NEEDS_CODE), "asks for a code")
	_say("10.1.2.12")
	_say(LOOPBACK, server.port())
	joiner.picture(100)
	eq(_line(), "Found TV 1", "still the host the code was for")


func test_type_it_after_a_wrong_code_opens_the_form_with_no_message() -> void:
	start()
	await open_finding(1)
	_say(LOOPBACK, server.port())
	joiner.picture(100)
	joiner.found_view.code.text = wrong_code()
	joiner.found_view.join_button.pressed.emit()
	check(is_state(JoinClient.State.NEEDS_CODE), "asks for a code")
	joiner.found_view.type_button.pressed.emit()
	check(joiner.form.is_visible_in_tree(), "the address form opens")
	eq(joiner.form.message.text, "", "the form opens with no message")


## Given up after a game, the page offers "Try again" with the message. "Type it" clears the message, so the button goes too.
func test_try_again_is_hidden_when_type_it_clears_the_message() -> void:
	start()
	await open_finding(1)
	_say(LOOPBACK, server.port())
	joiner.picture(100)
	_join_found()
	check(is_state(JoinClient.State.PLAYING), "seated")
	for i in 40:
		joiner.picture(4001)
	check(is_state(JoinClient.State.FAILED), "given up")
	check(joiner.form.again.visible, "try again is up while the message says it")
	joiner.found_view.type_button.pressed.emit()
	eq(joiner.form.message.text, "", "the message is cleared")
	check(not joiner.form.again.visible, "try again is hidden with the cleared message")


## Two hosts are listed, the second (join number 1, where the server is) is picked and given a wrong code. The finder
## then starts again with an empty list.
func _pick_the_second_and_mistype() -> void:
	start()
	await open_finding(1)
	_say("10.1.2.12")
	_say(LOOPBACK, server.port())
	joiner.picture(100)
	joiner.found_view.host_buttons[1].pressed.emit()
	joiner.found_view.code.text = wrong_code()
	joiner.found_view.join_button.pressed.emit()
	check(is_state(JoinClient.State.NEEDS_CODE), "asks for a code")


func test_a_picked_host_stays_through_a_wrong_code_while_another_answers_first() -> void:
	await _pick_the_second_and_mistype()
	for address: String in ["10.1.2.12", LOOPBACK]:
		_say(address, server.port())
		joiner.picture(100)
		eq(_line(), "Found TV 1", "the picked host, after %s answered" % address)
		eq(joiner.found_view.message.text, "Wrong code. Try again.", "its message")
		eq(joiner.found_view.code.text, "", "emptied for the next try")
		check(joiner.found_view.code.is_visible_in_tree(), "the code field, to type again")


## A lost host's usual time is 5000 ms: 4000 is inside it, 4000 and 1000 are past it.
func test_a_picked_host_that_never_answers_again_gives_way_to_the_other() -> void:
	await _pick_the_second_and_mistype()
	_say("10.1.2.12")
	joiner.picture(4000)
	eq(_line(), "Found TV 1", "still waited for")
	_say("10.1.2.12")
	joiner.picture(1000)
	eq(_line(), "Found TV 12", "the other host")
	eq([joiner.found_view.code.text, joiner.found_view.message.text], ["", ""], "nothing carried over")


func test_a_picked_host_that_never_answers_again_and_is_alone_gives_way_to_looking() -> void:
	await _pick_the_second_and_mistype()
	joiner.picture(4000)
	eq(_line(), "Found TV 1", "still waited for")
	joiner.picture(1000)
	eq(_line(), "Looking...", "as for any lost host")


## The picked host went silent and the page moved to the other host. When the first answers again, nothing is held
## for it any more, so the list is offered; the other is not kept on the one-host page.
func test_the_picked_host_answering_again_after_the_other_is_shown_offers_the_list() -> void:
	await _pick_the_second_and_mistype()
	_say("10.1.2.12")
	joiner.picture(4000)
	_say("10.1.2.12")
	joiner.picture(1000)
	eq(_line(), "Found TV 12", "the other host is shown")
	_say(LOOPBACK, server.port())
	joiner.picture(100)
	eq(_line(), "Pick one", "the list is offered, not the other host kept")


func test_after_a_lost_game_the_find_view_searches_again() -> void:
	start()
	await open_finding(1)
	_say(LOOPBACK, server.port())
	joiner.picture(100)
	_join_found()
	check(is_state(JoinClient.State.PLAYING), "seated")
	for i in 40:
		joiner.picture(4001)
	eq(joiner.client.state(), JoinClient.State.FAILED, "given up")
	check(joiner.found_view.is_visible_in_tree(), "back on the find view")
	check(joiner.finder.running(), "searching again")
	eq(_line(), "Looking...", "the old host is not shown")


func test_back_on_the_form_returns_to_searching_and_then_leaves() -> void:
	await open_finding(1)
	var asked := [0]
	scene.back_requested.connect(func() -> void: asked[0] += 1)
	joiner.found_view.type_button.pressed.emit()
	await settle()
	check(joiner.form.address.has_focus(), "the form, address first")
	scene.back_button.pressed.emit()
	await settle()
	check(joiner.found_view.is_visible_in_tree() and not joiner.form.is_visible_in_tree(), "find view")
	eq(asked[0], 0, "did not leave")
	eq(_finder().searches, 1, "searches again")
	check(joiner.found_view.type_button.has_focus(), "Type it has focus")
	scene.back_button.pressed.emit()
	eq(asked[0], 1, "now it leaves")


## The device is 127.0.0.2, so join number 1 means 127.0.0.1, where the server listens.
func test_a_join_number_joins_that_host_on_this_network() -> void:
	start()
	await open_join(server.port(), Vector2i(1280, 800), null, func(page_: JoinPage) -> void:
		page_.interfaces = _network("127.0.0.2")
		page_.loopback_ok = true)
	type_in(" 1 ", server.code())
	eq(joiner.finder.join_number, 1, "given to the finder")
	check(is_state(JoinClient.State.PLAYING), "seated: '%s'" % says())


## Two adapters, both made of loopback addresses: number 1 means 127.0.1.1 on the first network, where nobody listens,
## and 127.0.0.1 on the second, where the server does.
func _open_two_networks() -> void:
	start()
	await open_join(server.port(), Vector2i(1280, 800), null, func(page_: JoinPage) -> void:
		page_.interfaces = func() -> Array:
			return [{"name": "eth0", "friendly": "eth0", "addresses": ["127.0.1.2"]},
				{"name": "wlan0", "friendly": "wlan0", "addresses": ["127.0.0.2"]}]
		page_.loopback_ok = true)


func test_a_join_number_tries_the_next_network_when_the_first_does_not_answer() -> void:
	await _open_two_networks()
	type_in("1", server.code())
	# Past the 4000 ms one try may take.
	joiner.picture(4001)
	check(is_state(JoinClient.State.PLAYING), "seated: state %d '%s'" % [joiner.client.state(), says()])
	eq(joiner.last_host.read(), LOOPBACK, "the address that answered is kept")


func test_the_host_that_asked_for_the_code_again_is_asked_again() -> void:
	await _open_two_networks()
	type_in("1", wrong_code())
	joiner.picture(4001)
	check(is_state(JoinClient.State.NEEDS_CODE), "the second network's host answered: '%s'" % says())
	type_in("1", server.code())
	# No first network's try in between: under its 4000 ms.
	check(is_state(JoinClient.State.PLAYING), "seated at once: state %d" % joiner.client.state())


## 8 tries and no more, however the addresses take turns.
func test_a_join_number_nobody_answers_is_given_up() -> void:
	await _open_two_networks()
	server.close()
	type_in("1", "1234")
	for i in 40:
		joiner.picture(4001)
	eq([joiner.client.state(), says()], [JoinClient.State.FAILED, "Lost the game."], "given up")


func test_back_while_the_networks_are_tried_stops_the_trying() -> void:
	await _open_two_networks()
	type_in("1", server.code())
	joiner.picture(4001)
	scene.back_button.pressed.emit()
	for i in 100:
		tick(TICK_MS)
	eq(joiner.client.state(), JoinClient.State.IDLE, "nothing is joined after Back")
	check(joiner.found_view.is_visible_in_tree(), "back on the search")


## Seated on the second network, then the link drops: the player comes back to that host and its seat with the secret.
## The typed number's other network is not tried, since the seat was won; a drop must not send it there.
func test_a_seated_player_whose_link_drops_comes_back_to_the_same_host_and_seat() -> void:
	await _open_two_networks()
	type_in("1", server.code())
	joiner.picture(4001)
	check(is_state(JoinClient.State.PLAYING), "seated on the second network: '%s'" % says())
	eq(joiner.client.seat(), 1, "seat 1")
	# Past the 4000 ms of silence, with the host not stepped.
	joiner.picture(4001)
	eq(joiner.client.state(), JoinClient.State.RECONNECTING, "the link dropped")
	check(until(func() -> bool: return joiner.client.state() == JoinClient.State.PLAYING), "back: '%s'" % says())
	eq(joiner.client.seat(), 1, "the same seat, by the secret")
	eq(joiner.last_host.read(), LOOPBACK, "the same host")


func test_a_number_without_a_network_or_out_of_range_is_said() -> void:
	await open_join(1)
	type_in("37", "1234")
	eq(says(), "No Wi-Fi.", "no network")
	joiner.interfaces = _network("192.168.1.20")
	# 20 is the device itself; 0, 255 and four digits are no join number.
	for row: Array in [["20", "Check the number."], ["0", "Check the address."], ["255", "Check the address."],
			["0037", "Check the address."]]:
		type_in(row[0], "1234")
		eq(says(), row[1], "message for '%s'" % row[0])
	eq(joiner.client.state(), JoinClient.State.IDLE, "nothing started")
	var caption := joiner.form.find_child("AddressCaption", true, false) as Label
	eq(caption.text, "Number or IP", "the caption")


func test_the_last_host_is_given_to_the_finder() -> void:
	await open_finding(1, Vector2i(1280, 800), null, func(page_: JoinPage) -> void:
		page_.last_host.write("192.168.1.9"))
	eq(joiner.finder.last_good, "192.168.1.9", "asked first")


func test_connecting_and_leaving_close_the_sweep_socket() -> void:
	start()
	var socket := FakeSocket.new()
	await open_finding(1, Vector2i(1280, 800), null, func(page_: JoinPage) -> void:
		page_.make_finder = func(_interfaces: Callable) -> SweepFinder:
			return SweepFinder.new(socket, _network("192.168.1.20"), 47810))
	joiner.picture(100)
	eq([socket.opened, socket.closed], [1, 0], "sweeping")
	check(not socket.sent.is_empty(), "asked")
	joiner.found_view.type_button.pressed.emit()
	type_in(LOOPBACK, server.code())
	eq(socket.closed, 1, "closed while connecting")
	joiner.client.close()
	scene.back_button.pressed.emit()
	joiner.picture(100)
	eq(socket.opened, 2, "searching again")
	scene.get_parent().remove_child(scene)
	eq(socket.closed, 2, "closed on leaving")
	joiner = null
	scene.free()


func test_the_real_finder_is_a_sweep() -> void:
	# Built, never started: nothing is sent.
	var real: Variant = JoinPage.real_finder(IP.get_local_interfaces)
	check(real is SweepFinder, "sweep finder")


func test_the_last_host_file_reads_back_only_a_private_address() -> void:
	# In the engine's ignored cache folder, not among the game's own files: the device's stay as they are.
	var file := LastHostFile.new("res://.godot/test-last-host.txt")
	DirAccess.remove_absolute(file.path)
	eq(file.read(), "", "no file yet")
	file.write("192.168.1.9")
	eq(file.read(), "192.168.1.9", "private")
	# Public, loopback and not an address.
	for text: String in ["8.8.8.8", "127.0.0.1", "example", "192.168.1.9:80"]:
		file.write(text)
		eq(file.read(), "", "refused '%s'" % text)
	DirAccess.remove_absolute(file.path)
	eq(LastHostFile.new().path, "user://last-host.txt", "where the game keeps it")


func test_the_find_view_with_the_longest_message_is_readable_at_three_sizes() -> void:
	for size: Vector2i in SIZES:
		await open_finding(1, size)
		_say("10.1.2.37")
		joiner.picture(100)
		joiner.found_view.message.text = "Can't find the game. Trying again."
		await settle()
		var r: Dictionary = Readability.check(scene, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		eq(r.seen, 6, "host, Code, Join, message, Type it and Back")
