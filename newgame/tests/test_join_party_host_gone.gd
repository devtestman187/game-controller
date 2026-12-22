## The phone's side when the host vanishes in the middle of a race (its Wi-Fi drops or the device sleeps: no goodbye,
## nothing answers). What a child sees and what the client says, in order, how long until it gives up, and Back.
## Measured, host silent: 52700 ms of the game. The client says "Can't find the game. Trying again." and "Looking for
## the game..." in turn, 8 times each, then "Lost the game."; the screen shows only "Reconnecting..." meanwhile.
## Measured once by hand on a PC, the host closing with a goodbye and game time run at real time: 48700 ms, the same
## words and screens (no refusal came back before a try's 4 s were up).
extends "res://tests/join_player_case.gd"

const FakeFinder := preload("res://scripts/join/fake_finder.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const Options := preload("res://scripts/race/race_options.gd")

const SEED := 7
const PICTURE_MS_GAME := 100
## By hand, in pictures of 100 ms. The host is silent: more than 4000 ms is 4100. Then 8 tries: the waits 250, 500,
## 1000, 2000 and 3000 x 4 end on whole pictures as 300 + 500 + 1000 + 2000 + 12000 = 15800, and each unanswered try
## lasts 4100. 4100 + 15800 + 8 x 4100 = 52700 ms.
const LOST_AFTER_MS := 52700
const TRYING := "Can't find the game. Trying again."
const LOOKING := "Looking for the game..."

var party: HostRace
var heard := 0
var left := 0
## What the client says, each change once.
var said: Array[String] = []
## What is on screen, each change once.
var seen: Array[String] = []
## Pictures on which Back was hidden, dead or kept inside the page.
var back_broken := 0


func _start_race() -> void:
	party = HostRace.new(server.send_race)
	party.joined(1, server.player_of(1))
	var options := Options.new()
	options.laps = 3
	check(party.start(options, SEED), "race started")
	joiner.client.race_received.connect(func(_message: Message) -> void: heard += 1)


func _screen() -> String:
	var out: Array[String] = []
	if joiner.race.visible:
		out.append("race")
	for control: Array in [[joiner.play, "Status"]]:
		if joiner.play.is_visible_in_tree():
			out.append(shown(control[1]))
	if joiner.form.is_visible_in_tree():
		out.append(joiner.form.message.text)
		if joiner.form.again.is_visible_in_tree():
			out.append(joiner.form.again.text)
	if joiner.found_view.is_visible_in_tree():
		out.append(joiner.found_view.line.text)
		if joiner.found_view.message.is_visible_in_tree():
			out.append(joiner.found_view.message.text)
		if joiner.found_view.again_button.is_visible_in_tree():
			out.append(joiner.found_view.again_button.text)
	return " | ".join(out)


func _note() -> void:
	if said.is_empty() or said.back() != says():
		said.append(says())
	var screen := _screen()
	if seen.is_empty() or seen.back() != screen:
		seen.append(screen)
	var back := scene.back_button
	# While the client still tries, Back must leave: the typed address form (where it goes to the search) is away.
	var trying := joiner.client.state() != JoinClient.State.FAILED
	if not back.is_visible_in_tree() or back.disabled or (trying and joiner.form.visible):
		back_broken += 1


## Races for a while, then the host is stepped no more, right after a word from it. Returns the game's milliseconds
## from then until the client gives up.
func _host_vanishes() -> int:
	_start_race()
	for i in 40:
		server.step(PICTURE_MS_GAME)
		party.step(PICTURE_MS_GAME)
		joiner.picture(PICTURE_MS_GAME)
		OS.delay_msec(1)
	var before := heard
	for i in 200:
		server.step(PICTURE_MS_GAME)
		party.step(PICTURE_MS_GAME)
		OS.delay_msec(1)
		joiner.picture(PICTURE_MS_GAME)
		if heard > before:
			break
	check(heard > before, "a word just arrived")
	for i in 20:
		OS.delay_msec(1)
		joiner.picture(0)
	_note()
	var passed := 0
	while joiner.client.state() != JoinClient.State.FAILED and passed < 2 * LOST_AFTER_MS:
		joiner.picture(PICTURE_MS_GAME)
		passed += PICTURE_MS_GAME
		OS.delay_msec(1)
		_note()
	return passed


func _retries() -> Array[String]:
	var out: Array[String] = [""]
	for i in 8:
		out.append_array([TRYING, LOOKING])
	out.append("Lost the game.")
	return out


func test_a_typed_join_shows_reconnecting_and_then_lost_the_game_after_52_7_s() -> void:
	start()
	await open_join(server.port(), Vector2i(956, 440))
	seat_me()
	var passed := _host_vanishes()
	eq(passed, LOST_AFTER_MS, "game ms until given up")
	eq(said, _retries(), "the client's words, in order")
	eq(seen, ["race", "Reconnecting...", "Lost the game. | Try again"] as Array[String], "on screen")
	eq(back_broken, 0, "Back shows and leaves all along")


# The words are set the same way, but the found view shows its message only beside a found host, so a player who
# joined from the list never reads "Lost the game.".
func test_a_join_from_the_list_ends_on_the_search_not_on_lost_the_game() -> void:
	start()
	await open_finding(server.port(), Vector2i(956, 440))
	var finder := joiner.finder as FakeFinder
	finder.say({"address": LOOPBACK, "port": server.port(), "name": "TV"})
	joiner.picture(100)
	joiner.found_view.code.text = server.code()
	joiner.found_view.join_button.pressed.emit()
	check(is_state(JoinClient.State.PLAYING), "seated")
	var passed := _host_vanishes()
	eq(passed, LOST_AFTER_MS, "game ms until given up")
	eq(seen, ["race", "Reconnecting...", "Looking..."] as Array[String], "on screen")
	finder.over = true
	joiner.picture(100)
	_note()
	eq(seen.back(), "No game found | Try again", "when the search is over")
	eq(back_broken, 0, "Back shows and leaves all along")


func test_a_tap_on_back_while_reconnecting_leaves_the_page() -> void:
	start()
	await open_join(server.port(), Vector2i(956, 440))
	seat_me()
	_start_race()
	for i in 40:
		server.step(PICTURE_MS_GAME)
		party.step(PICTURE_MS_GAME)
		joiner.picture(PICTURE_MS_GAME)
		OS.delay_msec(1)
	check(joiner.race.visible, "racing")
	var left_count: Array[int] = [0]
	scene.back_requested.connect(func() -> void: left_count[0] += 1)
	for i in 100:
		joiner.picture(PICTURE_MS_GAME)
	await settle()
	eq(joiner.client.state() in [JoinClient.State.RECONNECTING, JoinClient.State.CONNECTING], true, "trying")
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = scene.back_button.get_global_rect().get_center()
		event.global_position = event.position
		scene.get_viewport().push_input(event)
	await settle()
	eq(left_count[0], 1, "left")
