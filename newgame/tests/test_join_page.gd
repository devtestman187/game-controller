## The Host and Join scene: its two buttons with a TV remote and by touch, the Join form, the way back through
## the start page, and readability.
extends "res://tests/join_page_case.gd"

const Start := preload("res://scripts/start.gd")


func _key(on: Control, code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		on.get_viewport().push_input(e)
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


func test_entry_offers_host_and_join_with_host_focused() -> void:
	await open_page()
	eq(page.host_button.text, "Host", "first button")
	eq(page.join_button.text, "Join", "second button")
	check(page.host_button.has_focus(), "Host has focus")
	eq(page.host, null, "no host before the button")


func test_remote_down_and_ok_opens_the_join_form() -> void:
	await open_page()
	await _key(page, KEY_DOWN)
	await _key(page, KEY_ENTER)
	# The find view comes first, with "Type it" focused.
	await _key(page, KEY_ENTER)
	check(page.player != null and page.player.form.is_visible_in_tree(), "form shown")
	check(not page.join_button.is_visible_in_tree(), "entry hidden")
	check(page.player.form.address.has_focus(), "the address has focus")
	eq(page.host, null, "Join starts no host")


func test_touch_reaches_both_buttons() -> void:
	await open_page()
	await _tap(page.join_button)
	check(page.player != null, "tap on Join")
	await open_page()
	await _tap(page.host_button)
	check(page.host != null, "tap on Host")


func test_back_button_asks_to_leave() -> void:
	await open_page()
	var asked := [0]
	page.back_requested.connect(func() -> void: asked[0] += 1)
	page.join_button.pressed.emit()
	await settle()
	await _tap(page.back_button)
	eq(asked[0], 1, "back_requested")


## The system Back (Escape, Android, a remote) does what the screen's Back does: from the typed form to the search,
## and only from the search does it leave the scene.
func test_system_back_on_the_form_goes_to_the_search_like_the_screen_back() -> void:
	await open_page()
	var asked := [0]
	page.back_requested.connect(func() -> void: asked[0] += 1)
	page.join_button.pressed.emit()
	await settle()
	page.player.found_view.type_button.pressed.emit()
	await settle()
	check(page.player.form.is_visible_in_tree(), "the form is shown")
	var used := page.has_method("go_back") and bool(page.call("go_back"))
	check(used, "the system Back used the press")
	await settle()
	check(not page.player.form.is_visible_in_tree(), "back on the search, not the form")
	eq(asked[0], 0, "the scene stays open")
	var again := page.has_method("go_back") and bool(page.call("go_back"))
	check(not again, "on the search there is no step left, so the scene may leave")


func test_back_through_the_start_page_frees_the_port() -> void:
	var start: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	start.args = PackedStringArray([])
	await mount(start, Vector2i(1280, 800))
	check(start.open("join"), "start page knows the scene")
	var scene: JoinPage = start.current
	scene.bind_address = LOOPBACK
	scene.port = 0
	scene.addresses = func() -> PackedStringArray: return PackedStringArray([MADE_UP])
	scene.host_button.pressed.emit()
	var port := scene.host.server.port()
	check(port > 0 and not port_is_free(port), "hosting")
	await _key(start, KEY_ESCAPE)
	eq(start.current, null, "scene closed")
	check(port_is_free(port), "port free after Back")


func test_entry_and_join_form_are_readable_at_four_sizes() -> void:
	for size: Vector2i in SIZES + [Vector2i(956, 440)]:
		await open_page(size)
		var entry: Dictionary = Readability.check(page, Vector2(size))
		eq(entry.faults, [] as Array[String], "entry faults at %s" % size)
		eq(entry.seen, 4, "entry texts: title, two buttons and Back")
		page.join_button.pressed.emit()
		await settle()
		page.player.found_view.type_button.pressed.emit()
		await settle()
		var form: Dictionary = Readability.check(page, Vector2(size))
		eq(form.faults, [] as Array[String], "form faults at %s" % size)
		eq(form.seen, 4, "form texts: two captions, Join and Back")
