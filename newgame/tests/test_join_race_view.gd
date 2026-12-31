## The phone's page during a party race, against a real host server on loopback: when it shows, what each half sends,
## how often, the seat's color, the chips, and that a 6-year-old can read it.
extends "res://tests/join_player_case.gd"

const RaceView := preload("res://scripts/join/phone_race_view.gd")

## The big screen's car colors by seat color index (player_colors.gd).
const SEAT_COLORS: Array[Color] = [Color("#3494f3"), Color("#f58703"), Color("#8124bd"), Color("#1acfbe")]
const PHONE_SIZES: Array[Vector2i] = [
	Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(956, 440),
]
## Pictures of 16, 17 and 17 ms: three make 50 ms, so 60 of them make 1 s.
const PICTURES: Array[int] = [16, 17, 17]

var _xs: Array[float] = []


func _race(phase := Message.PHASE_RACE, color := 0) -> Message:
	var message := Message.new()
	message.type = Message.RACE
	message.phase = phase
	message.place = 2
	message.of = 3
	message.lap = 2
	message.laps = 3
	message.bolts = 7
	message.color = color
	return message


func _seated(size := Vector2i(956, 440)) -> void:
	start()
	server.player_input.connect(func(_seat: int, message: Message) -> void: _xs.append(message.x))
	await open_join(server.port(), size)
	seat_me()


func _sends(message: Message, shown_after: bool) -> void:
	check(server.send_race(1, message), "sent")
	check(until(func() -> bool: return joiner.race.visible == shown_after and _has_arrived(message)),
		"page shown %s for %s" % [shown_after, message.phase])


func _has_arrived(message: Message) -> bool:
	return not joiner.race.visible or joiner.race.color_shown() == SEAT_COLORS[message.color]


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	scene.get_viewport().push_input(event)


## Points in the left and right halves of the 956x440 screen, clear of Back.
func _left() -> Vector2:
	return Vector2(100, 250)


func _right() -> Vector2:
	return Vector2(850, 250)


## The x of every input that reached the host during 1 s of pictures.
func _one_second() -> Array[float]:
	for i in 20:
		server.step(0)
		OS.delay_msec(1)
	_xs.clear()
	for i in 60:
		joiner.picture(PICTURES[i % 3])
		server.step(0)
	for i in 30:
		server.step(0)
		OS.delay_msec(1)
	return _xs.duplicate()


## 100 ms of pictures, in which a new side is said again at once; _one_second() then counts a held one.
func _past_the_repeats() -> void:
	for i in 6:
		joiner.picture(PICTURES[i % 3])
		server.step(0)


func _all(value: float, count: int) -> Array[float]:
	var out: Array[float] = []
	out.resize(count)
	out.fill(value)
	return out


## A change of the color set asks every page to paint itself anew, also one that was never told of a race.
func test_a_repaint_before_any_race_message_does_nothing() -> void:
	var view := RaceView.new()
	view.repaint()
	eq([view.card_text(), view.driving()], ["", false], "no card and no halves")
	view.free()


func test_count_and_race_show_the_page_and_the_others_the_play_view() -> void:
	await _seated()
	check(not joiner.race.visible, "not before a race")
	for phase: String in [Message.PHASE_COUNT, Message.PHASE_RACE]:
		await _sends(_race(phase), true)
		check(not joiner.play.visible, "play view hidden in %s" % phase)
	# Done shows the place on its card (test_join_race_states.gd).
	check(server.send_race(1, _race(Message.PHASE_DONE)), "sent")
	check(until(func() -> bool: return joiner.race.card_text() == "2nd"), "done: '%s'" % joiner.race.card_text())
	check(not joiner.play.visible, "play view hidden in done")
	# With no race on, the host counts 1 car.
	var lobby := _race(Message.PHASE_WAIT)
	lobby.place = 1
	lobby.of = 1
	await _sends(_race(Message.PHASE_RACE), true)
	await _sends(lobby, false)
	check(joiner.play.visible, "play view back in the lobby's wait")


func test_a_lost_link_takes_the_page_away_until_the_host_speaks_again() -> void:
	await _seated()
	await _sends(_race(), true)
	_touch(0, _left(), true)
	joiner.picture(4001)
	check(not joiner.race.visible, "page gone")
	check(joiner.play.visible, "play view back")
	eq(shown("Status"), "Reconnecting...", "status")
	eq(joiner.race.x(), 0.0, "no finger held over")
	check(until(func() -> bool: return joiner.client.state() == JoinClient.State.PLAYING), "back")
	check(not joiner.race.visible, "no old race page")


func test_each_half_and_both() -> void:
	await _seated()
	await _sends(_race(), true)
	eq(joiner.race.x(), 0.0, "none")
	_touch(0, _left(), true)
	eq(joiner.race.x(), -1.0, "left")
	_touch(1, _right(), true)
	eq(joiner.race.x(), 0.0, "both")
	_touch(0, _left(), false)
	eq(joiner.race.x(), 1.0, "right")
	_touch(1, _right(), false)
	eq(joiner.race.x(), 0.0, "released")
	# Either side of the middle, 478 px.
	_touch(2, Vector2(477, 250), true)
	eq(joiner.race.x(), -1.0, "just left of the middle")
	_touch(2, Vector2(477, 250), false)
	_touch(2, Vector2(479, 250), true)
	eq(joiner.race.x(), 1.0, "just right of the middle")


func test_a_finger_on_back_or_off_the_page_does_not_steer() -> void:
	await _seated()
	_touch(0, _left(), true)
	eq(joiner.race.x(), 0.0, "no race page, no steering")
	await _sends(_race(), true)
	_touch(1, scene.back_button.get_global_rect().get_center(), true)
	eq(joiner.race.x(), 0.0, "on Back")


func test_the_way_held_is_sent_every_100_ms() -> void:
	await _seated()
	await _sends(_race(), true)
	# 1000 ms / 100 ms = 10 sends while the way held does not change.
	eq(_one_second(), _all(0.0, 10), "nothing held")
	_touch(0, _left(), true)
	_past_the_repeats()
	eq(_one_second(), _all(-1.0, 10), "left held")
	_touch(0, _left(), false)
	_touch(1, _right(), true)
	_past_the_repeats()
	eq(_one_second(), _all(1.0, 10), "right held")


func test_the_count_sends_too() -> void:
	await _seated()
	await _sends(_race(Message.PHASE_COUNT), true)
	_touch(0, _right(), true)
	_past_the_repeats()
	# 1000 ms / 100 ms = 10 sends.
	eq(_one_second(), _all(1.0, 10), "during the count")


func test_the_page_wears_the_seats_color() -> void:
	await _seated()
	for color in 4:
		await _sends(_race(Message.PHASE_RACE, color), true)
		eq(joiner.race.color_shown(), SEAT_COLORS[color], "color %d" % color)


func test_chips_say_what_the_host_said() -> void:
	await _seated()
	await _sends(_race(), true)
	eq(joiner.race.chip_texts(), ["2nd", "2 of 3", "7"] as Array[String], "chips")


## Chips are at least 5% of the screen height; 4.5:1, 2 lines and clipping are the readability walk's.
func test_readable_at_every_size_and_color() -> void:
	for size: Vector2i in PHONE_SIZES:
		await _seated(size)
		for color in 4:
			await _sends(_race(Message.PHASE_RACE, color), true)
			await settle()
			_check_readable(size, "%s color %d" % [size, color])
		unmount()
		joiner = null
		server = null


func _check_readable(size: Vector2i, where: String) -> void:
	var found := Readability.check(joiner.race, Vector2(size))
	eq(found.faults, [] as Array[String], "readable %s" % where)
	eq(found.seen, 5, "the place's number and suffix, the lap's number and \"of 3\", the bolts %s" % where)
	var back := scene.back_button.get_global_rect()
	var chips := joiner.race.chip_rects()
	for i in chips.size():
		check(chips[i].size.y >= size.y * 0.05, "chip %d height %s %s" % [i, chips[i].size.y, where])
		check(i == 0 or chips[i].position.x > chips[i - 1].end.x, "chips apart %s" % where)
	for arrow: Rect2 in joiner.race.arrow_rects():
		check(arrow.size.y >= size.y * 0.2, "arrow size %s %s" % [arrow.size.y, where])
		check(not arrow.intersects(back), "arrow clear of Back %s" % where)
		check(Rect2(Vector2.ZERO, Vector2(size)).encloses(arrow), "arrow on screen %s" % where)
		for chip: Rect2 in chips:
			check(not arrow.intersects(chip), "arrow clear of chips %s" % where)
	eq(joiner.race.arrow_rects().size(), 2, "an arrow each half %s" % where)
