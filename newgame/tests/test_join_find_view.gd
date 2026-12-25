## The view of the Join page while it finds hosts: what each state shows, what it signals, keys, remote and touch,
## updates that must leave the player alone, and readability. It is mounted on the real Join scene, over its Back
## button.
extends "res://tests/join_page_case.gd"

const FindView := preload("res://scripts/join/find_view.gd")
const FoundHost := preload("res://scripts/join/found_host.gd")
const HostChoice := preload("res://scripts/join/host_choice.gd")

const FOUR_SIZES: Array[Vector2i] = [Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800), Vector2i(1920, 1080)]

var view: FindView
## What the view signaled, one short line each.
var said: Array[String] = []


func _open(size := Vector2i(1280, 800), area := Rect2()) -> void:
	await open_page(size)
	page.join_button.pressed.emit()
	await tree.process_frame
	page.player.visible = false
	view = FindView.new()
	page.add_child(view)
	page.move_child(page.back_button, -1)
	view.below = page.back_button
	view.lay_out(area if area.has_area() else Rect2(Vector2.ZERO, Vector2(size)))
	view.join_pressed.connect(func(host: FoundHost, code: String) -> void: said.append("join %s %s" % [host.address, code]))
	view.type_pressed.connect(func() -> void: said.append("type"))
	view.again_pressed.connect(func() -> void: said.append("again"))
	view.host_picked.connect(func(host: FoundHost) -> void: said.append("picked %s" % host.address))
	view.show_searching()
	view.focus_first()
	await tree.process_frame


func _host(address: String, name: String) -> FoundHost:
	return FoundHost.read({"address": address, "port": 47810, "name": name})


## Hosts 10.1.2.11, .12 and on, all phones.
func _phones(count: int) -> Array[FoundHost]:
	var out: Array[FoundHost] = []
	for i in count:
		out.append(_host("10.1.2.%d" % (11 + i), "Phone"))
	return out


func _show(hosts: Array[FoundHost], overflowed := false) -> void:
	view.show_choice(HostChoice.of(hosts, overflowed))
	await tree.process_frame


func _two() -> Array[FoundHost]:
	return [_host("10.1.2.37", "TV"), _host("10.1.2.12", "Phone")]


func _key(code: Key, unicode := 0) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = unicode
		e.pressed = down
		page.get_viewport().push_input(e)
	await tree.process_frame


func _type(text: String) -> void:
	for c: String in text:
		await _key(c.unicode_at(0) as Key, c.unicode_at(0))


func _tap(on: Control) -> void:
	await _finger(on, true)
	await _finger(on, false)


func _finger(on: Control, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = on.get_global_rect().get_center()
	e.global_position = e.position
	e.pressed = down
	page.get_viewport().push_input(e)
	await tree.process_frame


func _pad_a() -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_A
		e.pressed = down
		page.get_viewport().push_input(e)
	await tree.process_frame


## The words of what is on screen, in the order line, message, hosts, field, buttons.
func _shown() -> Array[String]:
	var out: Array[String] = []
	for node: Control in _controls():
		if node is LineEdit:
			out.append("code field")
		elif str(node.get("text")) != "":
			out.append(str(node.get("text")))
	return out


func _controls() -> Array[Control]:
	var all: Array[Control] = [view.line, view.message]
	all.append_array(view.host_buttons)
	all.append_array([view.code_caption, view.code, view.join_button, view.again_button, view.type_button])
	var out: Array[Control] = []
	for node in all:
		if node.is_visible_in_tree():
			out.append(node)
	return out


func _focus() -> String:
	var owner := page.get_viewport().gui_get_focus_owner()
	if owner == null:
		return "nothing"
	if owner == view.code:
		return "code field"
	return str(owner.get("text"))


func test_searching_says_looking_and_offers_typing() -> void:
	await _open()
	eq(_shown(), ["Looking...", "Type it"] as Array[String], "shown")
	eq(_focus(), "Type it", "focus")
	await _key(KEY_ENTER)
	await _tap(view.type_button)
	eq(said, ["type", "type"] as Array[String], "OK and tap")


func test_one_host_shows_kind_and_join_number_with_the_code_field_focused() -> void:
	await _open()
	await _show([_host("10.1.2.37", "TV")])
	eq(_shown(), ["Found TV 37", "Code", "code field", "Join", "Type it"] as Array[String], "shown")
	eq(_focus(), "code field", "focus")
	eq(view.code.virtual_keyboard_type, LineEdit.KEYBOARD_TYPE_NUMBER, "number keyboard")


func test_a_kind_the_view_does_not_know_is_called_a_game() -> void:
	await _open()
	await _show([_host("10.1.2.12", "Sam's thing with a long name")])
	eq(view.line.text, "Found Game 12", "a stranger's text is not shown")


func test_typed_code_is_sent_by_enter_and_by_tap() -> void:
	await _open()
	await _show([_host("10.1.2.37", "TV")])
	await _type("0427")
	await _key(KEY_ENTER)
	eq(said, ["join 10.1.2.37 0427"] as Array[String], "Enter")
	await _tap(view.join_button)
	eq(said.size(), 2, "tap on Join")


func test_a_short_or_lettered_code_is_not_sent() -> void:
	await _open()
	await _show([_host("10.1.2.37", "TV")])
	for bad: String in ["", "123", "12a4"]:
		view.code.text = bad
		await _tap(view.join_button)
		eq(view.message.text, "Type the 4 numbers.", "words for '%s'" % bad)
	eq(said, [] as Array[String], "nothing sent")


func test_several_hosts_are_listed_and_a_pick_leads_to_that_host() -> void:
	await _open()
	await _show(_two())
	eq(_shown(), ["Pick one", "TV 37", "Phone 12", "Type it"] as Array[String], "shown")
	eq(_focus(), "TV 37", "first host has focus")
	view.pass_list_time(0.5)
	await _tap(view.host_buttons[1])
	eq(_shown(), ["Found Phone 12", "Code", "code field", "Join", "Type it"] as Array[String], "after the pick")
	eq(_focus(), "code field", "focus after the pick")
	eq(said, ["picked 10.1.2.12"] as Array[String], "picked")


func test_a_list_that_just_appeared_takes_no_tap_for_half_a_second() -> void:
	await _open()
	await _show(_two())
	await _tap(view.host_buttons[0])
	view.pass_list_time(0.49)
	await _tap(view.host_buttons[1])
	eq(said, [] as Array[String], "tapped at once and 0.49 s later")
	# 0.5 s after the list came, and 0.3 s after the last tap that did nothing.
	view.pass_list_time(0.31)
	await _tap(view.host_buttons[1])
	eq(said, ["picked 10.1.2.12"] as Array[String], "after the wait")


func test_a_just_appeared_list_takes_no_ok_key_and_no_pad_button() -> void:
	await _open()
	await _show(_two())
	await _key(KEY_ENTER)
	await _pad_a()
	eq(said, [] as Array[String], "at once")
	view.pass_list_time(0.5)
	await _key(KEY_ENTER)
	eq(said, ["picked 10.1.2.37"] as Array[String], "OK after the wait")


func test_an_entry_that_became_another_game_takes_no_tap_and_the_others_do() -> void:
	await _open()
	await _show(_two())
	view.pass_list_time(0.5)
	await _show([_two()[0], _host("10.1.2.50", "Computer")] as Array[FoundHost])
	await _tap(view.host_buttons[1])
	eq(said, [] as Array[String], "the entry that changed")
	await _tap(view.host_buttons[0])
	eq(said, ["picked 10.1.2.37"] as Array[String], "the entry that stayed")


func test_a_game_that_joins_the_list_takes_no_tap_at_once() -> void:
	await _open()
	await _show(_two())
	view.pass_list_time(0.5)
	await _show([_two()[0], _two()[1], _host("10.1.2.50", "Computer")] as Array[FoundHost])
	await _tap(view.host_buttons[2])
	eq(said, [] as Array[String], "the new entry")
	view.pass_list_time(0.5)
	await _tap(view.host_buttons[2])
	eq(said, ["picked 10.1.2.50"] as Array[String], "after the wait")


func test_ok_does_nothing_when_the_focus_jumped_because_its_game_left() -> void:
	await _open()
	await _show(_two())
	view.pass_list_time(0.5)
	view.host_buttons[1].grab_focus()
	await _show([_two()[0], _host("10.1.2.50", "Computer")] as Array[FoundHost])
	view.pass_list_time(0.5)
	view.host_buttons[1].grab_focus()
	# The focused game leaves and the focus goes to the first entry, which itself is the same as before.
	await _show([_two()[0], _host("10.1.2.60", "Computer")] as Array[FoundHost])
	await _key(KEY_ENTER)
	eq(said, [] as Array[String], "OK after the jump")


func test_a_finger_held_down_while_its_entry_changes_picks_nothing() -> void:
	await _open()
	await _show(_two())
	view.pass_list_time(0.5)
	# The first entry: its button keeps the focus when its game is replaced, so nothing else cancels the press.
	await _finger(view.host_buttons[0], true)
	await _show([_host("10.1.2.50", "Computer"), _two()[1]] as Array[FoundHost])
	view.pass_list_time(1.0)
	await _finger(view.host_buttons[0], false)
	eq(said, [] as Array[String], "lifted a second after the change")
	await _tap(view.host_buttons[0])
	eq(said, ["picked 10.1.2.50"] as Array[String], "a new tap")


## The screen has room for four; the others are reached by "Type it". 9 is one more than the finder keeps.
func test_more_games_than_fit_show_the_first_four() -> void:
	await _open()
	var four := ["Pick one", "Phone 11", "Phone 12", "Phone 13", "Phone 14", "Type it"] as Array[String]
	for found: Array in [[4, false], [5, false], [8, false], [8, true]]:
		view.show_searching()
		await _show(_phones(found[0]), found[1])
		eq(_shown(), four, "%d listed, more unlisted %s" % [found[0], found[1]])
		eq(_focus(), "Phone 11", "focus, %d listed" % found[0])


func test_a_game_from_a_longer_list_can_be_picked_and_stays() -> void:
	await _open()
	await _show(_phones(8), true)
	view.pass_list_time(0.5)
	await _tap(view.host_buttons[3])
	eq(said, ["picked 10.1.2.14"] as Array[String], "picked")
	await _show(_phones(8), true)
	eq(view.line.text, "Found Phone 14", "stays while more games are about than are listed")


func test_the_next_game_moves_up_when_one_of_the_four_leaves() -> void:
	await _open()
	await _show(_phones(5))
	view.pass_list_time(0.5)
	await _show(_phones(5).slice(1))
	eq(_shown(), ["Pick one", "Phone 12", "Phone 13", "Phone 14", "Phone 15", "Type it"] as Array[String], "moved up")
	await _tap(view.host_buttons[3])
	eq(said, [] as Array[String], "the game that just came under the finger")


func test_one_listed_game_of_a_longer_list_is_offered_as_a_list() -> void:
	await _open()
	await _show(_phones(1), true)
	eq(_shown(), ["Pick one", "Phone 11", "Type it"] as Array[String], "shown")


func test_no_listed_game_says_no_game_found() -> void:
	await _open()
	for overflowed: bool in [false, true]:
		view.show_searching()
		await _show([] as Array[FoundHost], overflowed)
		eq(_shown(), ["No game found", "Try again", "Type it"] as Array[String], "overflowed %s" % overflowed)
		eq(_focus(), "Try again", "focus, overflowed %s" % overflowed)
	await _key(KEY_ENTER)
	await _tap(view.type_button)
	eq(said, ["again", "type"] as Array[String], "signals")


func test_the_remote_leaves_the_code_field_and_reaches_every_control() -> void:
	await _open()
	await _show([_host("10.1.2.37", "TV")])
	var seen: Array[String] = []
	for step: Key in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_DOWN, KEY_UP, KEY_UP]:
		await _key(step)
		seen.append(_focus())
	eq(seen, ["code field", "Join", "Type it", "Join", "Back", "Join", "code field"] as Array[String], "one host")


func test_the_remote_walks_the_list_of_hosts() -> void:
	await _open()
	await _show(_phones(3))
	var seen: Array[String] = []
	# Two to a row: 11 12, then 13 alone.
	for step: Key in [KEY_RIGHT, KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_UP, KEY_UP, KEY_UP, KEY_LEFT]:
		await _key(step)
		seen.append(_focus())
	eq(seen, ["Phone 12", "Phone 13", "Type it", "Back", "Type it", "Phone 13", "Phone 11", "Phone 11"]
			as Array[String], "three hosts")


func test_the_remote_walks_the_no_game_page() -> void:
	await _open()
	await _show([] as Array[FoundHost])
	var seen: Array[String] = []
	for step: Key in [KEY_UP, KEY_DOWN, KEY_DOWN, KEY_UP, KEY_UP]:
		await _key(step)
		seen.append(_focus())
	eq(seen, ["Try again", "Type it", "Back", "Type it", "Try again"] as Array[String], "none")


func test_the_same_host_again_keeps_the_focus_and_half_a_code() -> void:
	await _open()
	await _show([_host("10.1.2.37", "TV")])
	await _type("04")
	await _show([_host("10.1.2.37", "TV")])
	eq(view.code.text, "04", "code kept")
	eq(_focus(), "code field", "focus kept")
	view.join_button.grab_focus()
	await _show([_host("10.1.2.37", "TV")])
	eq(_focus(), "Join", "focus not pulled back")


func test_the_same_list_again_keeps_the_focus() -> void:
	await _open()
	await _show(_two())
	view.host_buttons[1].grab_focus()
	await _show(_two())
	eq(_focus(), "Phone 12", "focus kept")
	await _show([_two()[0], _two()[1], _host("10.1.2.50", "Computer")])
	eq(_focus(), "Phone 12", "focus kept when a third comes")


func test_a_picked_host_stays_while_it_is_listed() -> void:
	await _open()
	await _show(_two())
	view.host_buttons[1].pressed.emit()
	await tree.process_frame
	await _type("04")
	await _show(_two())
	eq(view.line.text, "Found Phone 12", "still the picked one")
	eq(view.code.text, "04", "code kept")
	await _show([_host("10.1.2.37", "TV"), _host("10.1.2.50", "Computer")])
	eq(_shown(), ["Pick one", "TV 37", "Computer 50", "Type it"] as Array[String], "picked one gone")


func test_a_second_host_does_not_take_a_half_typed_code_away() -> void:
	await _open()
	await _show([_host("10.1.2.37", "TV")])
	await _type("04")
	await _show(_two())
	eq(view.line.text, "Found TV 37", "stays")
	eq(view.code.text, "04", "code kept")


func test_another_host_starts_with_an_empty_code() -> void:
	await _open()
	await _show([_host("10.1.2.37", "TV")])
	await _type("0427")
	await _show([_host("10.1.2.12", "Phone")])
	eq(view.line.text, "Found Phone 12", "the new one")
	eq(view.code.text, "", "the old host's code is gone")


func test_every_state_is_readable_and_big_enough_at_four_sizes() -> void:
	for size: Vector2i in FOUR_SIZES:
		await _open(size)
		_look(size, "searching", 3)
		await _show([_host("10.1.2.254", "Computer")])
		_look(size, "one", 5)
		view.join_button.pressed.emit()
		await tree.process_frame
		_look(size, "one with words", 6)
		await _show([] as Array[FoundHost])
		_look(size, "none", 4)
		await _show(_two())
		_look(size, "two", 5)
		var four: Array[FoundHost] = []
		for i in 4:
			four.append(_host("10.1.2.%d" % (251 + i), "Computer"))
		await _show(four)
		_look(size, "four", 7)


## texts: what the walk must see, Back included.
func _look(size: Vector2i, state: String, texts: int) -> void:
	var at := "%s at %s" % [state, size]
	var got: Dictionary = Readability.check(page, Vector2(size))
	eq(got.faults, [] as Array[String], "faults, %s" % at)
	eq(got.seen, texts, "texts, %s" % at)
	for node in _controls():
		if node is Button or node is LineEdit:
			check(node.size.y >= 48.0, "%s is %s px high, %s" % [node.name, node.size.y, at])
			check(not node.get_global_rect().intersects(page.back_button.get_global_rect()), "%s on Back, %s" % [node.name, at])
	if view.code.is_visible_in_tree():
		check(view.code.get_global_rect().end.y <= size.y * 0.5, "code field over the keyboard's half, %s" % at)


## The code page's block, from the word "Code" to the right end of Join.
func _block() -> Rect2:
	var block := view.code_caption.get_global_rect()
	for node: Control in [view.code, view.join_button, view.type_button]:
		block = block.merge(node.get_global_rect())
	return block


func test_the_code_block_stands_in_the_middle_of_the_screen() -> void:
	for size: Vector2i in FOUR_SIZES + [Vector2i(2560, 1600)]:
		await _open(size)
		await _show([_host("10.1.2.37", "TV")])
		var middle := _block().get_center().x
		check(absf(middle - size.x / 2.0) <= 1.0, "block's middle at %s of %s wide" % [middle, size.x])
		# A tablet's keyboard starts at y 765 of 1600.
		var low := view.code.get_global_rect().end.y
		check(low <= size.y * 765.0 / 1600.0, "field down to %s at %s" % [low, size])
		unmount()


func test_the_code_block_is_in_the_middle_between_equal_side_insets() -> void:
	# A 956x440 phone with 62 pt at both sides: the safe area's middle is the screen's, 478.
	await _open(Vector2i(956, 440), Rect2(62, 0, 832, 419))
	await _show([_host("10.1.2.37", "TV")])
	var middle := _block().get_center().x
	check(absf(middle - 478.0) <= 1.0, "block's middle at %s" % middle)


func test_everything_stays_inside_a_safe_area() -> void:
	var area := Rect2(60, 20, 724, 350)
	await _open(Vector2i(844, 390), area)
	for hosts: Array[FoundHost] in [[] as Array[FoundHost], [_host("10.1.2.37", "TV")] as Array[FoundHost], _phones(4)]:
		await _show(hosts)
		check(not _controls().is_empty(), "something shown for %d hosts" % hosts.size())
		for node in _controls():
			check(area.encloses(node.get_global_rect()), "%s at %s outside %s" % [node.name, node.get_global_rect(), area])
