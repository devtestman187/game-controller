## The lobby's "Settings" button at the top left: its look at every screen, pressed by touch, mouse, remote and
## keyboard, and where a remote finds it when nothing has the focus.
extends "res://tests/party_lobby_case.gd"

## Big screens beyond SCREENS, with safe areas that lose an edge: 720p, and two TVs that crop 5% at every side.
const BIG_SCREENS: Array = [
	[Vector2i(1280, 720), Rect2(0, 0, 1280, 720)],
	[Vector2i(1280, 800), Rect2(48, 0, 1184, 776)],
	[Vector2i(1920, 1080), Rect2(96, 54, 1728, 972)],
]
const ARROWS: Array[Key] = [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]

var _opens := 0


## A lobby whose presses of "Settings" are counted.
func _open(screen: Array = SCREENS[1], port := 0, tv := false) -> void:
	await _lobby(screen, port, tv)
	_opens = 0
	lobby.settings_chosen.connect(func() -> void: _opens += 1)


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		lobby.get_viewport().push_input(e)
	await settle()


## A finger: the touch and the mouse event the engine makes of it.
func _touch(at: Vector2) -> void:
	for down: bool in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.device = InputEvent.DEVICE_ID_EMULATION
		mouse.position = at
		mouse.global_position = at
		mouse.pressed = down
		lobby.get_viewport().push_input(mouse)
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = down
		lobby.get_viewport().push_input(touch)
	await settle()


func test_settings_looks_like_back_and_its_word_is_whole_at_every_big_screen() -> void:
	for screen: Array in BIG_SCREENS:
		for count: int in [0, 4]:
			await _open(screen)
			for i in count:
				_seat(i + 1, LONG_NAME, true)
			await settle()
			var safe: Rect2 = screen[1]
			var at := "%d players at %s" % [count, safe]
			_check_boxes(safe, at)
			var size: Vector2i = screen[0]
			var r: Dictionary = Readability.check(lobby.get_parent(), Vector2(size))
			eq(r.faults, [] as Array[String], "readability " + at)
			var settings := _part("Settings") as Button
			var back := _part("Back") as Button
			if settings == null or back == null:
				check(false, "no corner buttons " + at)
				unmount()
				continue
			eq(settings.text, "Settings", "the word " + at)
			var px := settings.get_theme_font_size("font_size")
			# The corner text is 4.5% of the safe height on every page.
			eq(px, int(safe.size.y * 0.045), "text size " + at)
			eq(px, back.get_theme_font_size("font_size"), "as large as Back's " + at)
			var wide := settings.get_theme_font("font").get_string_size("Settings", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var frame := settings.get_theme_stylebox("normal") as StyleBoxFlat
			var inner := settings.size.x - frame.border_width_left * 2.0
			check(wide < inner, "the word, %d px wide, inside its button %d px %s" % [wide, inner, at])
			for state: String in ["normal", "focus"]:
				eq(str(settings.get_theme_stylebox(state).get("bg_color")),
					str(back.get_theme_stylebox(state).get("bg_color")), "%s fill as Back's %s" % [state, at])
			unmount()


func test_a_finger_and_a_mouse_press_settings() -> void:
	await _open()
	var button := _part("Settings")
	if button == null:
		check(false, "no Settings")
		return
	await _touch(button.get_global_rect().get_center())
	eq(_opens, 1, "a finger")
	await _click(button.get_global_rect().get_center())
	eq(_opens, 2, "a mouse")
	eq([_starts.size(), _backs], [0, 0], "nothing else")


func test_ok_presses_settings_from_a_remote_and_from_a_keyboard() -> void:
	# The app's start (start.gd) makes the pad's A an OK; the lobby alone does not.
	var ok := InputEventJoypadButton.new()
	ok.button_index = JOY_BUTTON_A
	if not InputMap.action_has_event("ui_accept", ok):
		InputMap.action_add_event("ui_accept", ok)
	await _open()
	await _pad(JOY_BUTTON_DPAD_UP)
	eq(_focused(), "Settings", "the pad goes up from Start")
	await _pad(JOY_BUTTON_A)
	eq(_opens, 1, "the remote's OK")
	await _key(KEY_ENTER)
	eq(_opens, 2, "Enter")
	await _key(KEY_SPACE)
	eq(_opens, 3, "Space")


func test_a_tv_with_nobody_has_nothing_focused_and_ok_does_nothing() -> void:
	await _open(SCREENS[3], 0, true)
	eq(_focused(), "(none)", "focus")
	await _key(KEY_ENTER)
	await _pad(JOY_BUTTON_A)
	eq([_opens, _starts.size(), _backs], [0, 0, 0], "nothing pressed")


func test_the_first_arrow_puts_the_focus_on_settings() -> void:
	for arrow: Key in ARROWS:
		await _open(SCREENS[3], 0, true)
		await _key(arrow)
		eq(_focused(), "Settings", "after key %d" % arrow)
		unmount()
	for way: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		await _open(SCREENS[3], 0, true)
		await _pad(way)
		eq(_focused(), "Settings", "after pad button %d" % way)
		unmount()


func test_with_no_start_the_arrows_go_between_settings_and_back() -> void:
	await _open(SCREENS[3], 0, true)
	await _key(KEY_DOWN)
	for step: Array in [[KEY_DOWN, "Settings"], [KEY_UP, "Settings"], [KEY_LEFT, "Settings"], [KEY_RIGHT, "Back"],
			[KEY_DOWN, "Back"], [KEY_LEFT, "Settings"]]:
		await _key(step[0])
		eq(_focused(), step[1], "after key %d" % step[0])
	_seat(1, "Leo")
	await settle()
	eq(_focused(), "Settings", "a phone coming in leaves the focus")
	await _key(KEY_DOWN)
	eq(_focused(), "Start", "down to Start once it is there")


func test_a_device_that_cannot_host_has_settings_and_a_remote_reaches_it() -> void:
	var holder := TCPServer.new()
	eq(holder.listen(0, LOOPBACK), OK, "port held")
	await _open(SCREENS[3], holder.get_local_port())
	eq(_focused(), "(none)", "nothing focused by itself")
	await _key(KEY_ENTER)
	eq([_opens, _backs], [0, 0], "OK does nothing")
	await _key(KEY_RIGHT)
	eq(_focused(), "Settings", "the first arrow")
	await _key(KEY_ENTER)
	eq(_opens, 1, "OK on Settings")
	await _key(KEY_RIGHT)
	eq(_focused(), "Back", "across")
	holder.stop()


func test_the_focus_can_be_put_back_on_settings() -> void:
	await _open()
	lobby.focus_settings()
	eq(_focused(), "Settings", "for coming back from the Settings page")


func test_arrows_do_nothing_to_a_hidden_lobby() -> void:
	await _open(SCREENS[3], 0, true)
	lobby.visible = false
	await _key(KEY_DOWN)
	eq(_focused(), "(none)", "a page over the lobby has its own focus")
