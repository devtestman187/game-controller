## Joining a party from the title: the name before a device's first join, then the phone's lobby, over loopback.
extends "res://tests/party_link_case.gd"

const Shell := preload("res://scripts/party/screens/party_page.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Readability := preload("res://tests/readability.gd")
const Style := preload("res://scripts/style.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const WIDEST := "WWWWWWWWWW"

var shell: Shell


func tick(delta_ms: int) -> void:
	super(delta_ms)
	if shell != null and joining(shell).phone != null:
		joining(shell).phone.player.picture(delta_ms)


func unmount() -> void:
	super()
	shell = null
	SavedJson.remove(NameFile.default_path)


func _frames() -> void:
	for i in 3:
		await tree.process_frame


## What was said crosses the line and the pages are laid out.
func _heard() -> void:
	settle()
	await _frames()


func _title(screen: Array = SCREENS[1], kept := "Mia") -> void:
	if kept != "":
		NameFile.new().keep(kept)
	open_room(0)
	shell = Shell.new()
	shell.kind = Shell.Kind.PHONE
	shell.safe = screen[1]
	await mount(shell, screen[0])
	await _frames()


## The node of this name that can be seen, or null.
func _seen(node_name: String) -> Control:
	for node: Node in shell.find_children(node_name, "", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and not control.is_queued_for_deletion():
			return control
	return null


func _press(node_name: String) -> void:
	var b := _seen(node_name) as Button
	check(b != null and not b.disabled, node_name + " can be pressed")
	if b != null and not b.disabled:
		b.pressed.emit()
	await _frames()


func _words(node_name: String) -> String:
	var node := _seen(node_name)
	return "" if node == null else str(node.get("text"))


## The title's button: the join page, whose pictures the test drives from here on.
func _to_join_page() -> void:
	await _press("Join")
	var phone := joining(shell).phone
	check(phone != null, "the join page")
	if phone != null:
		phone.player.set_process(false)


## A found host, its code typed and Join, as a child does it.
func _join_the_host() -> void:
	var phone := joining(shell).phone
	if phone == null:
		return
	(phone.player.finder as Object).call("say", {"address": LOOPBACK, "port": server.port(), "name": "Den"})
	await _heard()
	phone.player.found_view.code.text = server.code()
	phone.player.found_view.join_button.pressed.emit()
	check(until(func() -> bool: return phone.player.client.party() != null), "the party is told")
	await _heard()


func _in_lobby(screen: Array = SCREENS[1], kept := "Mia") -> void:
	await _title(screen, kept)
	await _to_join_page()
	await _join_the_host()
	# The picking page stands before the lobby.
	await _press("Done")


func test_join_a_party_leads_from_the_title_to_the_lobby() -> void:
	await _in_lobby()
	eq(_words("YoureIn"), "You're in!", "the lobby's words")
	eq(_words("MyName"), "Mia", "the kept name")
	eq(hosting.party.players.size(), 1, "one player")
	eq(hosting.party.players[0].name, "Mia", "the host has the name")
	var head := _seen("Head") as TextureRect
	check(head != null and head.texture == Heads.of(1), "the head of seat 1")
	check(not shell.title.is_visible_in_tree(), "the title is away")


func test_the_first_join_asks_for_a_name_and_the_second_does_not() -> void:
	await _title(SCREENS[1], "")
	await _press("Join")
	check(joining(shell).namer != null, "the name page first")
	check(joining(shell).phone == null, "nothing is searched yet")
	_type_name("Fox")
	await _press("Done")
	eq(NameFile.new().saved(), "Fox", "kept")
	check(joining(shell).namer == null, "the name page is gone")
	check(joining(shell).phone != null, "the join page")
	shell.go_back()
	await _frames()
	await _press("Join")
	check(joining(shell).namer == null, "no name page the second time")
	check(joining(shell).phone != null, "straight to the join page")


func _type_name(text: String) -> void:
	var field := _seen("NameField") as LineEdit
	check(field != null, "the name field")
	if field != null:
		field.text = text


## Done with nothing typed goes on without a name, and the page does not open by itself again.
func test_done_with_nothing_typed_is_remembered() -> void:
	await _title(SCREENS[1], "")
	await _press("Join")
	await _press("Done")
	check(joining(shell).namer == null, "the name page is gone")
	check(joining(shell).phone != null, "the join page")
	eq(NameFile.new().saved(), "", "no name kept")
	shell.go_back()
	await _frames()
	await _press("Join")
	check(joining(shell).namer == null, "no name page the second time")
	check(joining(shell).phone != null, "straight to the join page")


## Back goes where the page was opened from, typed or not, and the next Join asks again.
func test_back_from_the_name_page_is_the_title() -> void:
	for words: String in ["", "Fox"]:
		await _title(SCREENS[1], "")
		await _press("Join")
		_type_name(words)
		check(shell.go_back(), "Back is used")
		await _frames()
		check(shell.title.is_visible_in_tree(), "title")
		check(not shell.go_back(), "the title has no step back")
		await _press("Join")
		check(joining(shell).namer != null, "asked again after Back with '%s'" % words)
		eq(NameFile.new().saved(), "", "nothing kept")
		unmount()


## The seat is 1, so the phone and the big screen both say "Player 1".
func test_a_phone_without_a_name_is_player_1_on_both_screens() -> void:
	await _title(SCREENS[1], "")
	await _press("Join")
	await _press("Done")
	joining(shell).phone.player.set_process(false)
	await _join_the_host()
	await _press("Done")
	eq(_words("MyName"), "Player 1", "in the lobby")
	eq(hosting.party.players[0].name, "Player 1", "on the big screen")
	eq(Names.from_wire(joining(shell).phone.player.client.wire_name()), "Player 1", "on the phone's lot and score")


func test_a_name_cleared_in_the_lobby_becomes_the_number_name() -> void:
	await _in_lobby(SCREENS[1], "Dino")
	await _press("MyName")
	_type_name("")
	await _press("Done")
	await _heard()
	eq(_words("MyName"), "Player 1", "in the lobby")
	eq(NameFile.new().saved(), "", "the kept name is gone")
	eq(hosting.party.players[0].name, "Player 1", "the host has it")


func test_back_from_the_join_page_is_the_title() -> void:
	await _title()
	await _to_join_page()
	await _press("LeaveJoin")
	check(shell.title.is_visible_in_tree(), "title")
	check(joining(shell).phone == null, "the join page is gone")


func test_back_from_the_lobby_leaves_the_party() -> void:
	await _in_lobby()
	var client := joining(shell).phone.player.client
	# Asked at once: the page and its client are freed with the next frame.
	(_seen("LeaveJoin") as Button).pressed.emit()
	eq(client.state(), JoinClient.State.IDLE, "the line is closed")
	check(shell.title.is_visible_in_tree(), "title")


func test_ready_and_taking_it_back() -> void:
	await _in_lobby()
	eq(_words("ImReady"), "I'm ready", "before")
	await _press("ImReady")
	await _heard()
	eq(hosting.party.players[0].ready, true, "the host knows")
	eq(_words("ImReady"), "Ready", "told back")
	check(_seen("Tick") != null, "a tick by the face")
	await _press("ImReady")
	await _heard()
	eq(hosting.party.players[0].ready, false, "taken back")
	eq(_words("ImReady"), "I'm ready", "again")
	check(_seen("Tick") == null, "no tick")


func test_the_leaders_start_is_grey_until_all_are_ready() -> void:
	await _in_lobby()
	var other := join_phone("Leo")
	await _heard()
	var start := _seen("Start") as Button
	check(start != null and start.disabled, "greyed")
	await _press("ImReady")
	tap(other, "ready")
	await _heard()
	check(start != null and not start.disabled, "live")
	await _press("Start")
	await _heard()
	check(hosting.party.phase != Party.Phase.LOBBY, "the party started")


func test_a_phone_that_does_not_lead_has_no_start() -> void:
	await _title()
	join_phone("Leo")
	await _to_join_page()
	await _join_the_host()
	await _press("Done")
	check(_seen("ImReady") != null, "the lobby")
	check(_seen("Start") == null, "no Start")


func test_the_picking_page_in_the_lobby_shows_the_name_and_follows_a_change() -> void:
	await _title()
	await _to_join_page()
	await _join_the_host()
	eq(_words("ToyName"), "Mia", "the kept name")
	await _press("ChangeName")
	_type_name("")
	await _press("Done")
	await _heard()
	eq(_words("ToyName"), "Player 1", "the number name after clearing")


func test_tapping_the_name_changes_it() -> void:
	await _in_lobby(SCREENS[1], "Dino")
	await _press("MyName")
	check(joining(shell).namer != null, "the name page")
	_type_name("Star")
	await _press("Done")
	await _heard()
	eq(_words("MyName"), "Star", "in the lobby")
	eq(NameFile.new().saved(), "Star", "kept")
	eq(hosting.party.players[0].name, "Star", "the host has it")


func test_back_on_the_name_page_from_the_lobby_returns_to_the_lobby() -> void:
	await _in_lobby(SCREENS[1], "Dino")
	await _press("MyName")
	check(shell.go_back(), "Back is used")
	await _frames()
	check(joining(shell).namer == null, "the name page is gone")
	eq(_words("YoureIn"), "You're in!", "the lobby again")
	eq(NameFile.new().saved(), "Dino", "unchanged")


func test_the_name_page_closes_when_the_party_leaves_the_lobby() -> void:
	await _in_lobby()
	await _press("MyName")
	check(joining(shell).namer != null, "the name page")
	hosting.ask(Asks.What.START, hosting.party.turn)
	await _heard()
	check(joining(shell).namer == null, "names change in the lobby only")


## The party can move from the lobby to the game while the name page covers the phone's page. The message is handed to
## the client's own signal, so that nothing follows it that would set the page right by chance.
func test_a_game_that_starts_under_the_name_page_shows_its_race_controls_at_once() -> void:
	await _in_lobby()
	past_fresh(shell)
	var at := (_seen("MyName") as Button).get_global_rect().get_center()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = down
		shell.get_viewport().push_input(click)
	await _frames()
	check(joining(shell).namer != null, "the name page")
	var told := Message.party()
	told.phase = "game"
	told.games = 5
	told.game = 1
	var phone := joining(shell).phone
	phone.player.client.party_received.emit(told)
	await _frames()
	check(joining(shell).namer == null, "the name page is gone")
	check(phone.racing(), "the game's page")
	check(phone.player.is_visible_in_tree(), "the race controls under it")


func test_the_lobby_writes_only_what_changed_and_nothing_while_hidden() -> void:
	await _in_lobby()
	var lobby := joining(shell).phone.lobby
	check(lobby.writes > 0, "written once")
	var written := lobby.writes
	lobby.refresh()
	eq(lobby.writes, written, "nothing new")
	await _press("MyName")
	var refreshes := lobby.refreshes
	join_phone("Leo")
	await _heard()
	eq(lobby.refreshes, refreshes, "hidden")


func test_the_lobby_is_readable_with_the_longest_name() -> void:
	for screen: Array in SCREENS:
		await _in_lobby(screen, WIDEST)
		var size_px: Vector2i = screen[0]
		var safe: Rect2 = screen[1]
		for round_two: bool in [false, true]:
			var what := "%s ready=%s" % [size_px, round_two]
			if round_two:
				await _press("ImReady")
				await _heard()
			var found: Dictionary = Readability.check(shell, Vector2(size_px))
			eq(found.faults, [] as Array[String], what)
			# The words, the name, ready, the leader's Start and Back.
			eq(found.seen, 5, what + ": texts")
			var ready_button := _seen("ImReady")
			check(ready_button != null and ready_button.get_global_rect().is_equal_approx(Parts.main_rect(safe)),
				what + ": ready is in the main place")
			_stands_apart(safe, what)
		unmount()


## [screen, safe area, thin frame, corner, focus frame] in px: the party's shares 0.005, 0.03 and 0.021 of the safe
## height, rounded. 1600: 8, 48, 33.6. 419: 2.1, 12.57, 8.8.
const CODE_SCREENS: Array = [
	[Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600), 8, 48, 34],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419), 2, 13, 9],
]


## The page with a found screen on it, before the code is sent.
func _to_code_page(screen: Array) -> void:
	await _title(screen)
	await _to_join_page()
	(joining(shell).phone.player.finder as Object).call("say",
		{"address": LOOPBACK, "port": server.port(), "name": "Den"})
	await _heard()


func _normal(control: Control) -> StyleBoxFlat:
	return control.get_theme_stylebox("normal") as StyleBoxFlat


func _frame_is(control: Control, edge: int, radius: int, what: String) -> void:
	var box := _normal(control)
	eq([box.border_width_left, box.border_width_bottom, box.corner_radius_top_left], [edge, edge, radius],
		"%s: frame and corner, %s" % [control.name, what])
	var focus := control.get_theme_stylebox("focus") as StyleBoxFlat
	eq(focus.corner_radius_top_left, radius, "%s: focus corner, %s" % [control.name, what])


func test_the_code_page_wears_the_partys_buttons_with_join_as_the_main_one() -> void:
	for screen: Array in CODE_SCREENS:
		await _to_code_page(screen)
		var what := str(screen[0])
		var view := joining(shell).phone.player.found_view
		for control: Control in [view.join_button, view.type_button, view.code]:
			_frame_is(control, screen[2], screen[3], what)
			var focus := control.get_theme_stylebox("focus") as StyleBoxFlat
			eq(focus.border_width_left, screen[4], "%s: focus frame, %s" % [control.name, what])
		eq(_normal(view.join_button).bg_color, Style.INK, "Join is filled, " + what)
		eq(view.join_button.get_theme_color("font_color"), Style.CARD, "Join's words are white, " + what)
		eq(_normal(view.type_button).bg_color, Style.CARD, "Type it stays white, " + what)
		# The typed numbers stand clear of the frame and its round corner.
		eq(int(_normal(view.code).get_margin(SIDE_LEFT)), screen[3], "room left of the numbers, " + what)
		unmount()


func test_the_code_page_is_readable_in_the_middle_and_clear_of_the_keyboard() -> void:
	for screen: Array in CODE_SCREENS:
		await _to_code_page(screen)
		var size_px: Vector2i = screen[0]
		var safe: Rect2 = screen[1]
		var view := joining(shell).phone.player.found_view
		var found: Dictionary = Readability.check(shell, Vector2(size_px))
		eq(found.faults, [] as Array[String], "faults at %s" % size_px)
		# The words, Code, Join, Type it and Back.
		eq(found.seen, 5, "texts at %s" % size_px)
		var block := view.code_caption.get_global_rect()
		for node: Control in [view.code, view.join_button, view.type_button]:
			block = block.merge(node.get_global_rect())
			check(node.size.y >= 48.0, "%s is %s px high at %s" % [node.name, node.size.y, size_px])
			check(safe.encloses(node.get_global_rect()), "%s outside the safe area at %s" % [node.name, size_px])
		check(absf(block.get_center().x - size_px.x / 2.0) <= 1.0, "middle %s at %s" % [block.get_center().x, size_px])
		check(view.code.get_global_rect().end.y <= size_px.y * 765.0 / 1600.0, "field clear at %s" % size_px)
		unmount()


## The page behind "Type it": the number or whole address, the code and Join.
func _to_typing_page(screen: Array) -> void:
	await _title(screen)
	await _to_join_page()
	await _press("TypeIt")


func test_the_typing_page_wears_the_partys_frames_with_join_as_the_main_one() -> void:
	for screen: Array in CODE_SCREENS:
		await _to_typing_page(screen)
		var what := str(screen[0])
		var form := joining(shell).phone.player.form
		for control: Control in [form.address, form.code, form.button]:
			_frame_is(control, screen[2], screen[3], what)
			var focus := control.get_theme_stylebox("focus") as StyleBoxFlat
			eq(focus.border_width_left, screen[4], "%s: focus frame, %s" % [control.name, what])
		_frame_is(form.again, screen[2], screen[3], what)
		eq(_normal(form.button).bg_color, Style.INK, "Join is filled, " + what)
		eq(form.button.get_theme_color("font_color"), Style.CARD, "Join's words are white, " + what)
		for field: LineEdit in [form.address, form.code]:
			eq(int(_normal(field).get_margin(SIDE_LEFT)), screen[3], "%s: room left of the text, %s" % [field.name, what])
		unmount()


func test_the_typing_page_is_readable_in_the_middle_and_clear_of_the_keyboard() -> void:
	for screen: Array in CODE_SCREENS:
		await _to_typing_page(screen)
		var size_px: Vector2i = screen[0]
		var safe: Rect2 = screen[1]
		var form := joining(shell).phone.player.form
		var found: Dictionary = Readability.check(shell, Vector2(size_px))
		eq(found.faults, [] as Array[String], "faults at %s" % size_px)
		# "Number or IP", "Code", Join and Back.
		eq(found.seen, 4, "texts at %s" % size_px)
		var caption := _seen("AddressCaption")
		var block := caption.get_global_rect()
		for node: Control in [form.address, form.code, form.button]:
			block = block.merge(node.get_global_rect())
			check(node.size.y >= 48.0, "%s is %s px high at %s" % [node.name, node.size.y, size_px])
			check(safe.encloses(node.get_global_rect()), "%s outside the safe area at %s" % [node.name, size_px])
		check(absf(block.get_center().x - size_px.x / 2.0) <= 1.0, "middle %s at %s" % [block.get_center().x, size_px])
		check(form.button.get_global_rect().end.y <= size_px.y * 765.0 / 1600.0, "Join clear at %s" % size_px)
		unmount()


## Every part of the lobby is inside the safe area and none lies on another.
func _stands_apart(safe: Rect2, what: String) -> void:
	var boxes: Array[Rect2] = []
	for node_name: String in ["Head", "MyName", "ImReady", "Start", "LeaveJoin", "Tick"]:
		var node := _seen(node_name)
		if node == null:
			continue
		var box := node.get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s: %s outside the safe area %s" % [what, node_name, box])
		for other in boxes:
			check(not box.intersects(other), "%s: %s lies on another part" % [what, node_name])
		boxes.append(box)
