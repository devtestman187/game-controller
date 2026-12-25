## The phone's waiting and done pages and its fingers, against a real host server on loopback: the host's own race
## logic says when a phone waits, so each way into and out of the pages is the one a player meets.
extends "res://tests/join_player_case.gd"

const HostRace := preload("res://scripts/join/host_race.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Words := preload("res://scripts/race/race_words.gd")
const Style := preload("res://scripts/style.gd")

## The big screen's car colors by seat color index (player_colors.gd).
const SEAT_COLORS: Array[Color] = [Color("#3096f9"), Color("#e78e1f"), Color("#8034a4"), Color("#1d8675")]
const PHONE_SIZES: Array[Vector2i] = [
	Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(956, 440),
]
## The readability standard's floor: 5% of the height.
const TEXT_SHARE := 0.05
const SEED := 7

var party: HostRace
var _xs: Array[float] = []
## Off when a test sends the race messages itself.
var _party_speaks := true


func tick(delta_ms: int) -> void:
	super(delta_ms)
	if party != null and _party_speaks:
		party.step(delta_ms)


## A host that runs the race for whoever joins, and a phone on the Join page that has not joined yet.
func _hosted(size := Vector2i(956, 440)) -> void:
	start()
	party = HostRace.new(server.send_race)
	server.player_joined.connect(func(seat: int) -> void: party.joined(seat, server.player_of(seat)))
	server.player_gone.connect(party.gone)
	server.player_input.connect(func(seat: int, message: Message) -> void:
		_xs.append(message.x)
		party.input(seat, message.x))
	await open_join(server.port(), size)


func _start_race() -> void:
	var options := Options.new()
	options.laps = 1
	options.car_speed = 5.0
	check(party.start(options, SEED), "race started")


func _finish_race() -> void:
	for i in 20000:
		if party.session.race_over():
			break
		party.session.run_for(0.25)
	check(party.session.race_over(), "race over")


## Long enough for the host to repeat its word to a phone (once a second) and for it to arrive.
func _hear() -> void:
	for i in 80:
		tick(20)


func _shows_play(when: String) -> void:
	check(not joiner.race.visible, "no race page %s" % when)
	check(joiner.play.visible, "play view %s" % when)


func _shows_card(text: String, when: String) -> void:
	check(until(func() -> bool: return joiner.race.card_text() == text), "%s %s, got '%s'" % [
		text, when, joiner.race.card_text()])
	check(joiner.race.visible and not joiner.play.visible, "over the play view %s" % when)


func _shows_driving(when: String) -> void:
	check(until(func() -> bool: return joiner.race.visible and joiner.race.card_text() == ""),
		"halves %s" % when)


func test_in_the_lobby_before_the_first_race_the_phone_looks_as_before() -> void:
	await _hosted()
	seat_me()
	_hear()
	_shows_play("in the lobby")


func test_a_phone_that_joins_during_a_race_sees_next_race_until_again() -> void:
	await _hosted()
	player()
	_start_race()
	seat_me()
	_shows_card("Next race!", "for the late joiner")
	# Changed Dec 22 (D2): a waiting phone has no car, so it shows the plain paper, not seat 2's color.
	eq(joiner.race.color_shown(), Style.PAPER, "plain paper, not seat 2's color")
	_finish_race()
	_hear()
	_shows_card("Next race!", "while the places show")
	_start_race()
	_shows_driving("in the next race")


func test_back_in_the_middle_of_a_race_takes_every_phone_to_the_lobby() -> void:
	await _hosted()
	seat_me()
	_start_race()
	_shows_driving("in the race")
	party.stop()
	_hear()
	_shows_play("after Back")


func test_back_takes_next_race_away_too() -> void:
	await _hosted()
	player()
	_start_race()
	seat_me()
	_shows_card("Next race!", "for the late joiner")
	party.stop()
	_hear()
	_shows_play("after Back")


func test_done_shows_the_own_place_and_again_brings_the_halves_back() -> void:
	await _hosted()
	seat_me()
	_start_race()
	_shows_driving("in the race")
	_touch(0, Vector2(100, 250), true)
	_finish_race()
	var place := Words.ordinal(party.session.place_of("s1"))
	_shows_card(place, "when done")
	eq(joiner.race.x(), 0.0, "the finger steers no more")
	eq(joiner.race.color_shown(), SEAT_COLORS[0], "own color")
	_start_race()
	_shows_driving("after Again")
	eq(joiner.race.x(), 0.0, "no finger held over")


func test_a_phone_that_reconnects_is_shown_its_state_again() -> void:
	await _hosted()
	seat_me()
	_start_race()
	_finish_race()
	var place := Words.ordinal(party.session.place_of("s1"))
	_shows_card(place, "when done")
	joiner.picture(4001)
	check(not joiner.race.visible, "gone with the link")
	check(until(func() -> bool: return joiner.client.state() == JoinClient.State.PLAYING), "back")
	_shows_card(place, "again")


func _message(phase: String, color: int, of: int) -> Message:
	var message := Message.new()
	message.type = Message.RACE
	message.phase = phase
	message.place = of
	message.of = of
	message.laps = 3
	message.color = color
	return message


# 4th of 4 and "Next race!" are the two cards; 5% of 440 px is 22 px.
func test_the_cards_are_readable_at_every_size_and_color() -> void:
	for size: Vector2i in PHONE_SIZES:
		await _hosted(size)
		_party_speaks = false
		seat_me()
		for color in 4:
			for phase: String in [Message.PHASE_DONE, Message.PHASE_WAIT]:
				var text := "4th" if phase == Message.PHASE_DONE else "Next race!"
				# A waiting phone has no car: the plain paper whatever color the message carries (D2).
				var paper: Color = Style.PAPER if phase == Message.PHASE_WAIT else SEAT_COLORS[color]
				check(server.send_race(1, _message(phase, color, 4)), "sent")
				check(until(func() -> bool: return joiner.race.card_text() == text \
					and joiner.race.color_shown() == paper), "%s shown" % text)
				await settle()
				_check_card(size, "%s %s color %d" % [size, text, color])
		unmount()
		joiner = null
		server = null


func _check_card(size: Vector2i, where: String) -> void:
	var found := Readability.check(joiner.race, Vector2(size))
	eq(found.faults, [] as Array[String], "readable %s" % where)
	eq(found.seen, 1, "one text %s" % where)
	check(joiner.race.card_font_px() >= size.y * TEXT_SHARE, "text height %d %s" % [joiner.race.card_font_px(), where])
	var card := joiner.race.card_rect()
	# A card for one line of text: the line and its padding are under 2 font sizes high.
	check(card.size.y <= joiner.race.card_font_px() * 2.0, "card hugs its text, %s high %s" % [card.size.y, where])
	check(Rect2(Vector2.ZERO, Vector2(size)).encloses(card), "card on screen %s" % where)
	check(not card.intersects(scene.back_button.get_global_rect()), "card clear of Back %s" % where)


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	scene.get_viewport().push_input(event)


func _drag(finger: int, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = to
	scene.get_viewport().push_input(event)


func _driving() -> void:
	await _hosted()
	seat_me()
	_start_race()
	_shows_driving("in the race")


# The middle of the 956 px screen is at 478.
func test_a_finger_that_slides_to_the_other_half_switches_the_way() -> void:
	await _driving()
	_touch(0, Vector2(100, 250), true)
	_drag(0, Vector2(477, 250))
	eq(joiner.race.x(), -1.0, "still left")
	_drag(0, Vector2(479, 250))
	eq(joiner.race.x(), 1.0, "over to the right")
	_drag(0, Vector2(100, 250))
	eq(joiner.race.x(), -1.0, "and back")
	_touch(0, Vector2(100, 250), false)
	eq(joiner.race.x(), 0.0, "lifted")


func test_a_finger_that_did_not_come_down_on_a_half_does_not_steer_by_sliding() -> void:
	await _driving()
	_touch(0, scene.back_button.get_global_rect().get_center(), true)
	_drag(0, Vector2(100, 250))
	eq(joiner.race.x(), 0.0, "from Back")
	_drag(5, Vector2(850, 250))
	eq(joiner.race.x(), 0.0, "never down")


## The x of the inputs that reach the host with no picture of the phone's in between.
func _sent_by_now() -> Array[float]:
	for i in 30:
		server.step(0)
		OS.delay_msec(1)
	return _xs.duplicate()


func _leaving_the_app(what: int, name: String) -> void:
	await _driving()
	_touch(0, Vector2(100, 250), true)
	_sent_by_now()
	_xs.clear()
	joiner.notification(what)
	eq(_sent_by_now(), [0.0] as Array[float], "straight, at once, on %s" % name)
	eq(joiner.race.x(), 0.0, "released on %s" % name)
	_drag(0, Vector2(850, 250))
	eq(joiner.race.x(), 0.0, "the old finger is forgotten on %s" % name)


func test_going_to_the_background_releases_all_and_sends_straight() -> void:
	await _leaving_the_app(Node.NOTIFICATION_APPLICATION_PAUSED, "paused")


func test_losing_the_focus_releases_all_and_sends_straight() -> void:
	await _leaving_the_app(Node.NOTIFICATION_APPLICATION_FOCUS_OUT, "focus out")


# The start page asks the Join page first; false means it leaves, as it does without a race.
func test_the_phones_own_back_still_leaves_the_game() -> void:
	await _driving()
	check(not scene.go_back(), "not kept on the race page")
	_finish_race()
	_shows_card(Words.ordinal(party.session.place_of("s1")), "when done")
	check(not scene.go_back(), "not kept on the done page")
