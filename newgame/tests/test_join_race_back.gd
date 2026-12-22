## The phone's Back while a race runs: a small button in the top right corner, out from between the thumbs, that
## covers no chip or arrow and does not steer. The waiting and done pages keep the wide one.
extends "res://tests/join_player_case.gd"

const PHONE_SIZES: Array[Vector2i] = [
	Vector2i(956, 440), Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1280, 800),
]
## The least a finger hits.
const TOUCH_MIN_PX := 48.0
## A corner button is at most a quarter of the safe width, and this near the two edges, as a share of its height.
const SMALL_WIDE := 0.25
const CORNER_GAP := 0.05


## The longest texts the chips show.
func _race(phase: String) -> Message:
	var message := Message.new()
	message.type = Message.RACE
	message.phase = phase
	message.place = 4
	message.of = 4
	message.lap = 99
	message.laps = 99
	message.bolts = 594
	message.color = 1
	return message


func _seated(size: Vector2i, safe: Variant = null) -> void:
	start()
	await open_join(server.port(), size, safe)
	seat_me()


## Sends the phase and waits for the page to show it: the card for done and wait, none for count and race.
func _send(phase: String) -> void:
	var card := "" if phase in [Message.PHASE_COUNT, Message.PHASE_RACE] else \
		("4th" if phase == Message.PHASE_DONE else "Next race!")
	check(server.send_race(1, _race(phase)), "sent")
	check(until(func() -> bool: return joiner.race.visible and joiner.race.card_text() == card), "%s heard" % phase)
	await settle()


func _back() -> Rect2:
	return scene.back_button.get_global_rect()


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	scene.get_viewport().push_input(event)


func _check_corner(area: Rect2, at: String) -> void:
	var back := _back()
	check(back.size.y >= TOUCH_MIN_PX and back.size.x >= TOUCH_MIN_PX, "big enough to hit, %s %s" % [back, at])
	check(back.size.x <= area.size.x * SMALL_WIDE, "small, %s wide %s" % [back.size.x, at])
	check(area.encloses(back), "inside the safe area, %s %s" % [back, at])
	check(area.end.x - back.end.x <= area.size.y * CORNER_GAP, "at the right, %s %s" % [back, at])
	check(back.position.y - area.position.y <= area.size.y * CORNER_GAP, "at the top, %s %s" % [back, at])
	for chip in joiner.race.chip_rects():
		check(not chip.intersects(back), "Back clear of chip %s %s" % [chip, at])
		check(area.encloses(chip), "chip %s inside the safe area %s" % [chip, at])
	for arrow in joiner.race.arrow_rects():
		check(not arrow.intersects(back), "Back clear of arrow %s" % at)
	eq(Readability.check(joiner.race, Vector2(scene.get_viewport_rect().size)).faults, [] as Array[String],
		"the chips still read %s" % at)


func test_in_count_and_race_back_is_small_in_the_top_right_clear_of_the_chips() -> void:
	for size: Vector2i in PHONE_SIZES:
		var inset := Rect2(60, 24, size.x - 120, size.y - 48)
		for safe: Variant in [null, inset]:
			await _seated(size, safe)
			var area: Rect2 = Rect2(Vector2.ZERO, Vector2(size)) if safe == null else inset
			for phase: String in [Message.PHASE_COUNT, Message.PHASE_RACE]:
				await _send(phase)
				_check_corner(area, "%s safe %s in %s" % [size, area, phase])
			unmount()
			joiner = null
			server = null


func test_the_wait_and_done_pages_and_the_play_view_keep_the_wide_back() -> void:
	await _seated(Vector2i(956, 440))
	var wide := _back()
	# Half of the 956 px screen.
	eq(wide.size.x, 478.0, "wide before the race")
	await _send(Message.PHASE_RACE)
	await _send(Message.PHASE_DONE)
	check(_back().is_equal_approx(wide), "wide on the done page, %s" % _back())
	await _send(Message.PHASE_RACE)
	await _send(Message.PHASE_WAIT)
	check(_back().is_equal_approx(wide), "wide on the wait page, %s" % _back())
	await _send(Message.PHASE_RACE)
	var lobby := _race(Message.PHASE_WAIT)
	lobby.of = 1
	check(server.send_race(1, lobby), "sent")
	check(until(func() -> bool: return not joiner.race.visible), "lobby heard")
	await settle()
	check(_back().is_equal_approx(wide), "wide in the lobby, %s" % _back())


func test_a_touch_on_the_corner_back_does_not_steer() -> void:
	await _seated(Vector2i(956, 440))
	await _send(Message.PHASE_RACE)
	# 956 px: the right half starts at 478, so a corner button's middle is on it.
	check(_back().get_center().x > 700.0, "Back is in the corner, at %s" % _back())
	_touch(0, _back().get_center(), true)
	eq(joiner.race.x(), 0.0, "on Back")
	_touch(0, _back().get_center(), false)
	# Where the wide Back stood, between the thumbs, is the track again.
	_touch(1, Vector2(600, 390), true)
	eq(joiner.race.x(), 1.0, "low in the middle steers")


func test_the_corner_back_leaves_the_race_and_holds_the_remotes_focus() -> void:
	await _seated(Vector2i(956, 440))
	var left: Array[bool] = []
	scene.back_requested.connect(func() -> void: left.append(true))
	await _send(Message.PHASE_RACE)
	check(_back().get_center().x > 700.0, "Back is in the corner, at %s" % _back())
	eq(scene.get_viewport().gui_get_focus_owner(), scene.back_button as Control, "focus on Back")
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = _back().get_center()
		event.global_position = event.position
		scene.get_viewport().push_input(event)
	eq(left.size(), 1, "left once")
