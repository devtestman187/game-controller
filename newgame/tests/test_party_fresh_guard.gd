## The rule of when a press counts on a page of the party, stepped by hand. A page's wait is 0.5 s (the end 1.5 s),
## and a press also has to be 0.3 s after the last one that was swallowed.
extends "res://tests/case.gd"

const Fresh := preload("res://scripts/party/screens/fresh_guard.gd")


func _fresh_on(front: Object, wait_s := Fresh.FRESH_S) -> Fresh:
	var fresh := Fresh.new()
	fresh.see(front, wait_s)
	return fresh


## Pictures of 100 ms, as the pages get them.
func _wait(fresh: Fresh, pictures: int) -> void:
	for i in pictures:
		fresh.step(0.1)


func test_a_page_takes_no_press_for_half_a_second() -> void:
	var page := RefCounted.new()
	var fresh := _fresh_on(page)
	check(fresh.press(), "swallowed at once")
	_wait(fresh, 4)
	check(fresh.press(), "swallowed at 0.4 s")
	# 0.6 s after it came up, and 0.2 s after the press above: still too soon after that one.
	_wait(fresh, 2)
	check(fresh.press(), "swallowed 0.2 s after a swallowed press")
	_wait(fresh, 3)
	check(not fresh.press(), "taken 0.3 s after it")


func test_one_calm_press_counts_at_exactly_half_a_second() -> void:
	var fresh := _fresh_on(RefCounted.new())
	_wait(fresh, 5)
	check(not fresh.press(), "taken at 0.5 s")


func test_the_end_waits_one_and_a_half_seconds() -> void:
	var fresh := _fresh_on(RefCounted.new(), Fresh.END_FRESH_S)
	_wait(fresh, 14)
	check(fresh.press(), "swallowed at 1.4 s")
	_wait(fresh, 3)
	check(not fresh.press(), "taken 0.3 s later")


func test_only_a_change_of_page_starts_the_wait_again() -> void:
	var first := RefCounted.new()
	var second := RefCounted.new()
	var fresh := _fresh_on(first)
	_wait(fresh, 5)
	fresh.see(first)
	check(not fresh.press(), "the same page is not new")
	fresh.see(second)
	check(fresh.press(), "another page is")
	_wait(fresh, 5)
	fresh.see(first)
	check(fresh.press(), "and so is one that is uncovered again")


func test_where_nothing_is_guarded_every_press_counts() -> void:
	var fresh := _fresh_on(RefCounted.new())
	fresh.press()
	fresh.see(null)
	check(not fresh.press(), "no page in front")


func test_what_is_a_press() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = true
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	var echo := key.duplicate() as InputEventKey
	echo.echo = true
	var arrow := InputEventKey.new()
	arrow.keycode = KEY_LEFT
	arrow.pressed = true
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	var wheel := mouse.duplicate() as InputEventMouseButton
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	var finger := InputEventScreenTouch.new()
	finger.pressed = true
	var lifted := InputEventScreenTouch.new()
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_X
	pad.pressed = true
	var dpad := pad.duplicate() as InputEventJoypadButton
	dpad.button_index = JOY_BUTTON_DPAD_LEFT
	var cases: Dictionary[String, Array] = {"OK": [key, true], "Escape": [escape, true], "a held key": [echo, false],
			"an arrow": [arrow, false], "mouse": [mouse, true], "wheel": [wheel, false], "finger": [finger, true],
			"a lifted finger": [lifted, false], "pad": [pad, true], "d-pad": [dpad, false]}
	for what: String in cases:
		var event: InputEvent = cases[what][0]
		eq(Fresh.is_press(event), cases[what][1], what)


func test_a_release_is_never_swallowed() -> void:
	var fresh := _fresh_on(RefCounted.new())
	var up := InputEventScreenTouch.new()
	check(not fresh.swallows(up), "a finger lifted")
	var down := InputEventScreenTouch.new()
	down.pressed = true
	check(fresh.swallows(down), "a finger down")
