## The phone's line lost during a party, against a real party host over loopback and a really dropped connection: "Finding
## the screen…" with the player's face, back to the party's page with nothing held, and the title after half a minute.
extends "res://tests/party_phone_case.gd"

const Heads := preload("res://scripts/party/screens/player_heads.gd")
const SecretFile := preload("res://scripts/join/secret_file.gd")

const FINDING := "Finding the screen…"
const SAFE := "Your place is safe."
## Half a minute, in pictures of 100 ms, is 300; 250 is short of it and 80 more is past it.
const BEFORE_GIVING_UP := 250
const PAST_GIVING_UP := 80


## The host's end of this phone's line closes without a word, as when a phone walks out of the network's reach.
func _drop_line() -> void:
	var seat := _phone().player.client.seat()
	server._links[server.connection_of(seat)].socket.close(-1)
	var client := _phone().player.client
	for i in MOST_PICTURES:
		if client.state() != JoinClient.State.PLAYING:
			break
		_phone().player.picture(5)
		OS.delay_msec(1)
	await _frames()


## The line comes back by itself; then the party's page.
func _come_back() -> void:
	var client := _phone().player.client
	check(until(func() -> bool: return client.state() == JoinClient.State.PLAYING and client.party() != null),
		"back in")
	await _heard()


func _press(node_name: String) -> void:
	var button := _seen(node_name)
	check(button != null, node_name + " can be seen")
	if button == null:
		return
	var at := button.get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)
	await _frames()


func _on_title() -> bool:
	return shell.joining.phone == null and _seen("Join") != null


## Only the phone runs: the host says nothing, so the phone's tries go unanswered.
func _run_alone(pictures: int) -> void:
	for i in pictures:
		if shell.joining.phone == null or _phone().player.client.state() == JoinClient.State.FAILED:
			break
		_phone().player.picture(100)
		OS.delay_msec(1)
	await _frames()


func _check_lost_page(what: String) -> void:
	eq([_words("LostFinding"), _words("LostSafe")], [FINDING, SAFE], what + ": words")
	check(_seen("LostBack") != null and _seen("LeaveJoin") == null, what + ": the small Back and no other")
	check(not _phone().player.is_visible_in_tree(), what + ": today's page is away")
	check(not _phone().pages.is_visible_in_tree(), what + ": the party's pages are away")


func test_a_lost_line_shows_finding_the_screen_with_the_players_face_until_the_page_is_back() -> void:
	await _in_lobby()
	var seat := _phone().player.client.seat()
	await _drop_line()
	_check_lost_page("dropped")
	var face := _seen("LostFace") as TextureRect
	check(face != null and face.texture == Heads.of(seat), "the face in the seat's color, not gray")
	var seen_states: Array = []
	_phone().player.client.state_changed.connect(func(state: JoinClient.State) -> void:
		seen_states.append([state, _seen("LostFinding") != null, _phone().player.is_visible_in_tree()]))
	await _come_back()
	eq(seen_states, [[JoinClient.State.CONNECTING, true, false], [JoinClient.State.JOINING, true, false],
		[JoinClient.State.PLAYING, true, false]], "the lost page through the whole way back")
	check(_seen("LostFinding") == null, "gone once the party is told")
	check(_phone().lobby.is_visible_in_tree(), "the lobby again")
	eq(_phone().player.client.seat(), seat, "the same seat")


func test_a_held_steer_is_gone_after_the_line_comes_back() -> void:
	await _to_game()
	var race := _phone().player.race
	var held := Vector2(850, 250)
	_touch(0, held, true)
	eq(race.x(), 1.0, "held")
	await _drop_line()
	eq(race.x(), 0.0, "let go when the line is lost")
	await _come_back()
	check(until(func() -> bool: return race.driving()), "the race is told again")
	var steered: Array[float] = []
	server.player_input.connect(func(seat: int, message: Message) -> void:
		if seat == _phone().player.client.seat():
			steered.append(message.x))
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = held
	shell.get_viewport().push_input(drag)
	settle(10)
	check(_seen("PausePhone") != null, "the game again")
	check(not steered.is_empty(), "inputs arrive")
	eq(steered.filter(func(x: float) -> bool: return x != 0.0), [] as Array[float], "all straight")
	_touch(0, held, false)


func test_a_button_held_when_the_line_is_lost_does_nothing_after() -> void:
	await _to_game()
	var at := (_seen("PausePhone") as Button).get_global_rect().get_center()
	_mouse(at, true)
	await _drop_line()
	await _come_back()
	_mouse(at, false)
	await _heard()
	eq(hosting.party.paused, false, "not paused")


func test_the_app_in_the_background_and_back_keeps_the_page_and_holds_nothing() -> void:
	await _to_game()
	var race := _phone().player.race
	_touch(0, Vector2(850, 250), true)
	shell.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	eq(race.x(), 0.0, "let go on leaving")
	shell.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _frames()
	_check_lost_page("coming back")
	await _come_back()
	check(_seen("PausePhone") != null, "the same page")
	eq(race.x(), 0.0, "nothing held")
	_touch(0, Vector2(850, 250), false)


func test_half_a_minute_without_the_host_goes_to_the_title_and_the_secret_gets_back_in() -> void:
	var before := JoinClient.default_secret_file
	var kept: SecretFile = FakeSecretFile.new()
	JoinClient.default_secret_file = func() -> SecretFile: return kept
	await _to_game()
	var seat := _phone().player.client.seat()
	await _drop_line()
	await _run_alone(BEFORE_GIVING_UP)
	_check_lost_page("still looking")
	await _run_alone(PAST_GIVING_UP)
	check(_on_title(), "the title")
	settle()
	await _press("Join")
	var player := _phone().player
	player.set_process(false)
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": server.port(), "name": "Den"})
	await _heard()
	# Today's page asks for 4 numbers; wrong ones show that the kept secret is what lets this phone in.
	player.found_view.code.text = "0000" if server.code() != "0000" else "1111"
	await _press("JoinNow")
	await _come_back()
	eq(_phone().player.client.seat(), seat, "the same seat, by the secret")
	JoinClient.default_secret_file = before


func test_the_lost_pages_back_leaves_to_the_title() -> void:
	await _to_game()
	await _drop_line()
	await _press("LostBack")
	check(_on_title(), "the title")


func test_the_phones_back_on_the_lost_page_leaves_to_the_title() -> void:
	await _to_game()
	await _drop_line()
	check(shell.go_back(), "Back is used")
	await _frames()
	check(_on_title(), "the title")


func test_a_big_screen_that_says_goodbye_keeps_its_words_and_back_goes_to_the_title() -> void:
	await _to_game()
	server.close(Message.BYE_ENDED)
	check(until(func() -> bool: return _phone().turned_away()), "told")
	await _frames()
	eq(_words("Words"), "The big screen went away", "the words")
	check(_seen("LostFinding") == null and _seen("LeaveJoin") == null, "no other page, one Back")
	await _press("Back")
	check(_on_title(), "the title")


func test_the_lost_page_is_readable() -> void:
	var long_name := "W".repeat(10)
	for screen: Array in SCREENS:
		for count: int in [1, 4]:
			await _in_lobby(screen)
			if count == 1:
				other.close()
			else:
				join_phone(long_name)
				join_phone(long_name)
			await _heard()
			await _drop_line()
			var what := "%s, %d players" % [screen[0], count]
			var size_px: Vector2i = screen[0]
			var found: Dictionary = Readability.check(shell, Vector2(size_px))
			eq(found.faults, [] as Array[String], what)
			eq(found.seen, 3, what + ": two lines and Back")
			_check_places(screen[1], what)
			unmount()


## Everything inside the safe area, and nothing over another thing.
func _check_places(safe: Rect2, what: String) -> void:
	var boxes: Array[Rect2] = []
	for node_name: String in ["LostBack", "LostFinding", "LostFace", "LostSafe"]:
		var node := _seen(node_name)
		if node == null:
			check(false, "%s: no %s" % [what, node_name])
			return
		var box := node.get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s: %s outside the safe area %s" % [what, node_name, box])
		for earlier in boxes:
			check(not earlier.intersects(box), "%s: %s over another" % [what, node_name])
		boxes.append(box)
