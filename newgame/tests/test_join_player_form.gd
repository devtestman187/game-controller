## The Join page's form: what is typed, what is refused before anything is sent, the remote and touch, the host's
## answers, and the layout.
extends "res://tests/join_player_case.gd"


func _key(code: Key, unicode := 0) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = unicode
		e.pressed = down
		scene.get_viewport().push_input(e)
	await settle()


func _tap(on: Control) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = on.get_global_rect().get_center()
		e.global_position = e.position
		e.pressed = down
		on.get_viewport().push_input(e)
	await settle()


func test_fields_ask_for_number_keyboards_and_a_four_digit_code() -> void:
	await open_join(1)
	var form := joiner.form
	eq(form.address.virtual_keyboard_type, LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL, "address keyboard: digits and dot")
	eq(form.code.virtual_keyboard_type, LineEdit.KEYBOARD_TYPE_NUMBER, "code keyboard")
	eq(form.code.max_length, 4, "code length")


func test_bad_input_is_said_and_nothing_is_sent() -> void:
	var listener := TCPServer.new()
	eq(listener.listen(0, LOOPBACK), OK, "listening")
	await open_join(listener.get_local_port())
	var cases := [["", "1234", "Check the address."], ["abc", "1234", "Check the address."],
		["127.0.0", "1234", "Check the address."], [LOOPBACK, "", "Type the 4 numbers."],
		[LOOPBACK, "123", "Type the 4 numbers."], [LOOPBACK, "12a4", "Type the 4 numbers."],
		[LOOPBACK, "-123", "Type the 4 numbers."]]
	for row: Array in cases:
		type_in(row[0], row[1])
		eq(says(), row[2], "message for '%s' '%s'" % [row[0], row[1]])
		eq(joiner.client.state(), JoinClient.State.IDLE, "not started for '%s' '%s'" % [row[0], row[1]])
	for i in 50:
		tick(TICK_MS)
	check(not listener.is_connection_available(), "nothing connected")
	listener.stop()


func test_spaces_around_the_address_are_dropped() -> void:
	start()
	await open_join(server.port())
	type_in(" %s " % LOOPBACK, server.code())
	check(is_state(JoinClient.State.PLAYING), "seated")


func test_remote_types_both_fields_and_reaches_join_and_back() -> void:
	start()
	await open_join(server.port())
	var form := joiner.form
	check(form.address.has_focus(), "address first")
	# A focused field takes typing at once; OK is "done" and goes on to the next one.
	for c: String in LOOPBACK:
		await _key(KEY_NONE, c.unicode_at(0))
	eq(form.address.text, LOOPBACK, "address typed")
	await _key(KEY_ENTER)
	check(form.code.has_focus(), "OK: code")
	await _key(KEY_UP)
	check(form.address.has_focus(), "up: address")
	await _key(KEY_DOWN)
	check(form.code.has_focus(), "down: code")
	for c: String in server.code():
		await _key(KEY_NONE, c.unicode_at(0))
	eq(form.code.text, server.code(), "code typed")
	await _key(KEY_DOWN)
	check(form.button.has_focus(), "down: Join")
	await _key(KEY_DOWN)
	check(scene.back_button.has_focus(), "down: Back")
	await _key(KEY_UP)
	check(form.button.has_focus(), "up: Join")
	await _key(KEY_ENTER)
	check(is_state(JoinClient.State.PLAYING), "OK on Join joins")


func test_touch_reaches_the_fields_and_the_button() -> void:
	start()
	await open_join(server.port())
	await _tap(joiner.form.code)
	check(joiner.form.code.has_focus(), "tap on the code field")
	await _tap(joiner.form.address)
	check(joiner.form.address.has_focus(), "tap on the address field")
	joiner.form.address.text = LOOPBACK
	joiner.form.code.text = server.code()
	await _tap(joiner.form.button)
	check(is_state(JoinClient.State.PLAYING), "tap on Join joins")


func test_a_wrong_code_asks_again() -> void:
	start()
	await open_join(server.port())
	type_in(LOOPBACK, wrong_code())
	check(is_state(JoinClient.State.NEEDS_CODE), "asks for a code")
	eq(says(), "Wrong code. Try again.", "message")
	eq(joiner.form.code.text, "", "the code box is empty for the next try")
	eq(joiner.form.address.text, LOOPBACK, "the address stays")
	check(joiner.form.is_visible_in_tree(), "form still there")
	seat_me()
	check(not joiner.form.is_visible_in_tree(), "form gone once seated")


func test_five_wrong_codes_ask_for_the_new_one() -> void:
	start()
	await open_join(server.port())
	var typed := ""
	for i in 5:
		typed = wrong_code()
		type_in(LOOPBACK, typed)
		check(is_state(JoinClient.State.NEEDS_CODE), "asks again")
		# After 3 wrong codes this device waits 5 s before the host looks at another.
		if i == 2:
			server.step(5000)
	eq(says(), "Too many tries. Get the new code.", "message")
	eq(joiner.form.code.text, "", "the code box is empty for the new code")
	eq(joiner.found_view.code.text, "", "and the found list's")
	eq(joiner.form.address.text, LOOPBACK, "the address stays")


func test_a_full_game_is_said() -> void:
	start()
	for i in 8:
		player()
	await open_join(server.port())
	type_in(LOOPBACK, server.code())
	check(is_state(JoinClient.State.FAILED), "refused")
	eq(says(), "The game is full.", "message")


func test_no_host_is_said_while_trying_and_when_given_up() -> void:
	var holder := TCPServer.new()
	eq(holder.listen(0, LOOPBACK), OK, "a free port")
	var port := holder.get_local_port()
	holder.stop()
	await open_join(port)
	type_in(LOOPBACK, "1234")
	# Past the 4000 ms one try may take.
	joiner.picture(4001)
	eq(joiner.client.state(), JoinClient.State.RECONNECTING, "trying again")
	eq(says(), "Can't find the game. Trying again.", "while trying")
	for i in 40:
		joiner.picture(4001)
	eq(joiner.client.state(), JoinClient.State.FAILED, "given up")
	eq(says(), "Lost the game.", "given up message")
	check(joiner.form.is_visible_in_tree(), "form to try again")


func test_form_sits_in_the_upper_part_at_four_sizes() -> void:
	for size: Vector2i in SIZES + [Vector2i(956, 440)]:
		await open_join(1, size)
		for control: Control in [joiner.form.address, joiner.form.code, joiner.form.button]:
			var box := control.get_global_rect()
			check(box.end.y <= size.y * 0.5, "%s ends in the upper half at %s: %s" % [control.name, size, box])
			check(box.size.y >= 48.0, "%s is tall enough to touch at %s: %s" % [control.name, size, box])


## A caption that runs into its field reads as part of it: at least half a letter's height stays between them.
func test_a_caption_keeps_a_gap_to_its_field_at_four_sizes() -> void:
	for size: Vector2i in SIZES + [Vector2i(956, 440)]:
		await open_join(1, size)
		for part: Array in [["AddressCaption", joiner.form.address], ["CodeCaption", joiner.form.code]]:
			var caption := joiner.form.find_child(str(part[0]), true, false) as Label
			var field: LineEdit = part[1]
			var px := caption.get_theme_font_size("font_size")
			# The text, not its box: the caption starts at the box's left edge.
			var ink := caption.get_theme_font("font").get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
			var gap := field.get_global_rect().position.x - caption.get_global_rect().position.x - ink.x
			check(gap >= px * 0.5, "%s gap at %s: %.1f" % [part[0], size, gap])


## The readability walk measures labels and buttons, so the fields are measured here: the floor for text is 14 px on
## a phone and 2.5% of the height elsewhere; ink on a white card.
func test_field_text_is_readable_at_four_sizes() -> void:
	var sizes: Array = SIZES + [Vector2i(956, 440)]
	var floors: Array[float] = [14.0, 20.0, 27.0, 14.0]
	for i in sizes.size():
		await open_join(1, sizes[i])
		for field: LineEdit in [joiner.form.address, joiner.form.code]:
			field.text = "192.168.200.200" if field == joiner.form.address else "8888"
			await settle()
			check(field.get_theme_font_size("font_size") >= floors[i], "%s font at %s" % [field.name, sizes[i]])
			eq(field.get_theme_color("font_color"), Color("241c3a"), "%s ink" % field.name)
			var box := field.get_theme_stylebox("normal") as StyleBoxFlat
			eq(box.bg_color, Color("ffffff"), "%s card" % field.name)
			var need := field.get_theme_font("font").get_string_size(field.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				field.get_theme_font_size("font_size"))
			check(need.x + box.get_minimum_size().x <= field.size.x, "%s text fits at %s" % [field.name, sizes[i]])


func test_form_is_readable_with_the_longest_message() -> void:
	for size: Vector2i in SIZES + [Vector2i(956, 440)]:
		await open_join(1, size)
		joiner.form.message.text = "Can't find the game. Trying again."
		await settle()
		var r: Dictionary = Readability.check(scene, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		eq(r.seen, 5, "two captions, Join, message and Back")
		_no_overlap(size, 7)


## Every visible text box, fields too: inside the safe area and none over another.
func _no_overlap(size: Vector2i, count: int, safe := Rect2()) -> void:
	var texts: Array[Control] = []
	for node in scene.find_children("*", "Control", true, false):
		var c := node as Control
		if (c is Label and (c as Label).text != "" or c is Button or c is LineEdit) and c.is_visible_in_tree():
			texts.append(c)
	eq(texts.size(), count, "text boxes at %s" % size)
	var inside := safe if safe.has_area() else Rect2(Vector2.ZERO, size)
	for i in texts.size():
		check(inside.grow(0.5).encloses(texts[i].get_global_rect()),
			"%s inside at %s: %s" % [texts[i].name, size, texts[i].get_global_rect()])
		for j in range(i + 1, texts.size()):
			check(not texts[i].get_global_rect().intersects(texts[j].get_global_rect()),
				"%s covers %s at %s" % [texts[i].name, texts[j].name, size])


func test_form_and_play_page_keep_to_the_safe_area() -> void:
	var safe := Rect2(50, 10, 744, 350)
	start()
	await open_join(server.port(), Vector2i(844, 390), safe)
	joiner.form.message.text = "Can't find the game. Trying again."
	await settle()
	_no_overlap(Vector2i(844, 390), 7, safe)
	seat_me()
	await settle()
	_no_overlap(Vector2i(844, 390), 9, safe)


func test_play_page_is_readable_at_three_sizes() -> void:
	start()
	for size: Vector2i in SIZES:
		await open_join(server.port(), size)
		seat_me()
		# Long numbers, as after a long run.
		joiner.states_received = 1000000
		joiner.stats.run.sent = 1000000
		joiner.stats.run.lost = 1000000
		joiner.stats.run.add_round_trip(5000)
		joiner.picture(0)
		await settle()
		var r: Dictionary = Readability.check(scene, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		eq(r.seen, 9, "seat, status, six numbers and Back")
		_no_overlap(size, 9)
		scene.get_parent().remove_child(scene)
		scene.queue_free()
