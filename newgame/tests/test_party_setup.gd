## Setup, "How many games?": three lengths with as many dots, Start, More and Back; read at four screens, worked with a
## remote, a finger or a mouse; written only where something changed and left alone while hidden. In the shell it stands
## between the lobby's Start and the party.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Setup := preload("res://scripts/party/screens/setup_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const CARDS: Array[String] = ["Short", "Medium", "Long"]

var host: HostPage
var setup: Setup
## What the page asked for, in order.
var _starts: Array[int] = []
var _lengths: Array[int] = []
var _backs := 0
var _mores := 0


func unmount() -> void:
	for client in clients:
		client.socket.close(-1)
	clients.clear()
	if host != null:
		host.get_parent().remove_child(host)
		host.free()
		host = null
	server = null
	super()


## The page alone, with a host whose party has one phone's player and only steps when a test says so.
func _setup(screen: Array = SCREENS[1], length := 5) -> Setup:
	host = HostPage.new()
	host.port = 0
	host.save_path = run_path("party_setup_party.json")
	host.rng.seed = 1
	tree.root.add_child(host)
	check(host.start(), "hosting")
	host.open_party()
	host.set_process(false)
	host.party_host.party.join(1, 1)
	host.party_host.party.set_length(length)
	var page := Control.new()
	var paper := Parts.paper()
	paper.size = Vector2(screen[0])
	page.add_child(paper)
	setup = Setup.new()
	page.add_child(setup)
	_starts.clear()
	_lengths.clear()
	_backs = 0
	_mores = 0
	setup.start_chosen.connect(func(turn: int) -> void: _starts.append(turn))
	setup.length_chosen.connect(func(games: int) -> void: _lengths.append(games))
	setup.back_chosen.connect(func() -> void: _backs += 1)
	setup.more_chosen.connect(func() -> void: _mores += 1)
	await mount(page, screen[0])
	setup.lay_out(screen[1])
	setup.show_host(host)
	await settle()
	return setup


func _part(path: String) -> Control:
	var found := setup.get_node_or_null(path) as Control
	return found if found != null and found.is_visible_in_tree() else null


func _texts() -> Array[String]:
	var out: Array[String] = []
	for node: Node in setup.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
			out.append(str(node.get("text")))
	out.sort()
	return out


func _focused(page: Control) -> String:
	var held := page.get_viewport().gui_get_focus_owner()
	return str(held.name) if held != null else "(none)"


func _key(page: Control, code: Key, downs: Array = [true, false]) -> void:
	if downs[0]:
		past_fresh(page)
	for down: bool in downs:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _click(page: Control, at: Vector2, downs: Array = [true, false]) -> void:
	if downs[0]:
		past_fresh(page)
	for down: bool in downs:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


## The card that is marked as chosen, by its thicker edge; "" for none or more than one.
func _marked() -> String:
	var out: Array[String] = []
	for name: String in CARDS:
		var card := _part(name) as Button
		if card == null:
			return "(no card)"
		var box := card.get_theme_stylebox("normal") as StyleBoxFlat
		if box.border_width_left > 2:
			out.append(name)
	return out[0] if out.size() == 1 else ""


func test_the_page_shows_the_approved_words_and_as_many_dots_as_games() -> void:
	await _setup()
	var want: Array[String] = ["Back", "How many games?", "Long 7", "Medium 5", "More", "Short 3", "Start"]
	eq(_texts(), want, "words")
	for spec: Array in [["Short", 3], ["Medium", 5], ["Long", 7]]:
		var card := _part(spec[0])
		if card == null:
			check(false, "no card %s" % spec[0])
			continue
		eq(card.find_children("Dot*", "Panel", false, false).size(), spec[1], "dots on %s" % spec[0])


func test_the_partys_length_is_marked_and_has_the_focus() -> void:
	for spec: Array in [[3, "Short"], [5, "Medium"], [7, "Long"]]:
		await _setup(SCREENS[1], spec[0])
		eq(_marked(), spec[1], "marked for %d" % spec[0])
		eq(_focused(setup), spec[1], "focus for %d" % spec[0])
		unmount()


func test_a_press_on_a_card_asks_for_its_length_and_the_mark_follows_the_party() -> void:
	await _setup()
	var long := _part("Long")
	if long == null:
		check(false, "no card")
		return
	await _click(setup, long.get_global_rect().get_center())
	eq(_lengths, [7] as Array[int], "asked")
	eq(_marked(), "Medium", "the page changes nothing itself")
	host.party_host.party.set_length(7)
	setup.refresh()
	eq(_marked(), "Long", "marked once the party has it")


func test_moving_the_focus_chooses_nothing() -> void:
	await _setup()
	await _key(setup, KEY_LEFT)
	eq(_focused(setup), "Short", "left")
	host.picture(PICTURE_MS)
	eq(_focused(setup), "Short", "stays over a picture")
	eq(_lengths, [] as Array[int], "nothing chosen")
	eq(_marked(), "Medium", "mark stays")


func test_a_remote_reaches_every_button() -> void:
	await _setup()
	for step: Array in [[KEY_LEFT, "Short"], [KEY_LEFT, "Short"], [KEY_UP, "Back"], [KEY_RIGHT, "More"],
			[KEY_DOWN, "Long"], [KEY_RIGHT, "Long"], [KEY_LEFT, "Medium"], [KEY_DOWN, "Start"],
			[KEY_UP, "Medium"], [KEY_DOWN, "Start"], [KEY_LEFT, "Start"]]:
		await _key(setup, step[0])
		eq(_focused(setup), step[1], "after key %d" % step[0])


func test_start_asks_in_the_turn_shown_and_back_and_more_tell() -> void:
	await _setup()
	host.party_host.party.turn = 7
	setup.refresh()
	for name: String in ["Start", "Back", "More"]:
		var b := _part(name)
		if b == null:
			check(false, "no " + name)
			return
		await _click(setup, b.get_global_rect().get_center())
	eq(_starts, [7] as Array[int], "Start")
	eq(_backs, 1, "Back")
	eq(_mores, 1, "More")


func test_start_is_greyed_with_nobody_here() -> void:
	await _setup()
	var start := _part("Start") as Button
	if start == null:
		check(false, "no Start")
		return
	check(not start.disabled, "somebody here")
	host.party_host.party.set_here(1, false)
	setup.refresh()
	check(start.disabled, "nobody here")


func test_the_same_again_writes_nothing() -> void:
	await _setup()
	var written := setup.writes
	check(written > 0, "the first values are written")
	setup.refresh()
	host.picture(PICTURE_MS)
	eq(setup.writes, written, "nothing changed")
	host.party_host.party.set_length(3)
	setup.refresh()
	check(setup.writes > written, "a new length is written")


func test_a_hidden_page_is_not_refreshed() -> void:
	await _setup()
	var before := setup.refreshes
	host.picture(PICTURE_MS)
	eq(setup.refreshes, before + 1, "shown: refreshed")
	setup.visible = false
	host.picture(PICTURE_MS)
	setup.refresh()
	eq(setup.refreshes, before + 1, "hidden: left alone")
	setup.visible = true
	eq(setup.refreshes, before + 2, "refreshed when shown again")


func test_the_page_reads_and_fits_at_four_screens() -> void:
	for screen: Array in SCREENS:
		await _setup(screen, 7)
		var size: Vector2i = screen[0]
		var r: Dictionary = Readability.check(setup.get_parent(), Vector2(size))
		eq(r.faults, [] as Array[String], "readability at %s" % size)
		# The title and six buttons.
		eq(r.seen, 7, "texts seen at %s" % size)
		_check_boxes(screen[1], "at %s" % size)
		unmount()


## Everything inside the safe area and apart; dots inside their card, apart, and clear of the words.
func _check_boxes(safe: Rect2, at: String) -> void:
	var boxes: Array[Rect2] = []
	for path: String in ["Title", "Back", "More", "Start", "Short", "Medium", "Long"]:
		var c := _part(path)
		if c == null:
			check(false, "no %s %s" % [path, at])
			return
		var box := c.get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s %s outside the safe area %s" % [path, box, at])
		for other in boxes:
			check(not box.intersects(other), "%s overlaps %s" % [path, at])
		boxes.append(box)
	check(boxes[3].is_equal_approx(Parts.main_rect(safe)), "Start at the main button's place " + at)
	check(boxes[2].is_equal_approx(Parts.corner_rect(safe)), "More in the corner " + at)
	check(boxes[1].end.x < safe.get_center().x, "Back at the left " + at)
	for path: String in CARDS:
		var card := _part(path) as Button
		var font := card.get_theme_font("font")
		var high := font.get_height(card.get_theme_font_size("font_size"))
		var words := Rect2(card.get_global_rect().position.x, card.get_global_rect().get_center().y - high / 2.0,
				card.size.x, high)
		var dots: Array[Rect2] = []
		for dot: Node in card.find_children("Dot*", "Panel", false, false):
			var box := (dot as Control).get_global_rect()
			check(card.get_global_rect().encloses(box), "a dot leaves %s %s" % [path, at])
			check(not box.intersects(words), "a dot on the words of %s %s" % [path, at])
			for other in dots:
				check(not box.intersects(other), "dots touch on %s %s" % [path, at])
			dots.append(box)


## The shell on a big screen with one player in, on the lobby.
func _shell() -> Page:
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	await mount(page, Vector2i(844, 390))
	page.title.main.pressed.emit()
	await settle()
	page.host.set_process(false)
	page.host.party_host.party.join(1, 1)
	page.lobby.refresh()
	return page


func _named(page: Page, name: String) -> Button:
	var on: Control = page.setup if page.setup != null else page.lobby
	return on.find_child(name, true, false) as Button


func test_the_lobbys_start_opens_setup_and_setups_start_starts_the_party() -> void:
	var page := await _shell()
	_named(page, "Start").pressed.emit()
	await settle()
	var party: Party = page.host.party_host.party
	eq(party.phase, Party.Phase.LOBBY, "no party yet")
	if page.setup == null:
		check(false, "no setup")
		return
	check(not page.lobby.is_visible_in_tree(), "lobby hidden")
	var before := page.lobby.refreshes
	page.host.picture(PICTURE_MS)
	eq(page.lobby.refreshes, before, "the hidden lobby is left alone")
	_named(page, "Long").pressed.emit()
	eq(party.length, 7, "chosen")
	_named(page, "Start").pressed.emit()
	await settle()
	eq(party.phase, Party.Phase.GOAL, "started")
	eq(party.length, 7, "with the length")
	eq(page.setup, null, "setup closed")


func test_back_from_setup_is_one_step_to_the_lobby() -> void:
	var page := await _shell()
	for way: String in ["button", "remote"]:
		_named(page, "Start").pressed.emit()
		await settle()
		if page.setup == null:
			check(false, "no setup")
			return
		if way == "button":
			_named(page, "Back").pressed.emit()
		else:
			check(page.go_back(), "a step to go back")
		await settle()
		eq(page.setup, null, "setup closed by " + way)
		check(page.lobby != null and page.lobby.is_visible_in_tree(), "lobby shown after " + way)
		eq(_focused(page), "Start", "focus after " + way)


func test_a_start_by_a_phone_closes_setup() -> void:
	var page := await _shell()
	_named(page, "Start").pressed.emit()
	await settle()
	if page.setup == null:
		check(false, "no setup")
		return
	page.host.party_host.party.start()
	past_goal(page.host.party_host.party)
	page.host.picture(PICTURE_MS)
	await settle()
	eq(page.setup, null, "setup closed")
	check(page.card != null and page.card.is_visible_in_tree(), "the card of the first game")
	check(not page.lobby.is_visible_in_tree(), "no lobby under it")


func test_one_press_never_works_two_pages() -> void:
	for way: String in ["key", "mouse"]:
		var page := await _shell()
		var party: Party = page.host.party_host.party
		var at := _named(page, "Start").get_global_rect().get_center()
		if way == "key":
			_named(page, "Start").grab_focus()
			await _key(page, KEY_ENTER)
		else:
			await _click(page, at)
		check(page.setup != null, "setup after one press by " + way)
		eq(party.phase, Party.Phase.LOBBY, "its Start not pressed by " + way)
		eq(party.length, 5, "no card pressed by " + way)
		if page.setup == null:
			unmount()
			continue
		at = _named(page, "Back").get_global_rect().get_center()
		if way == "key":
			_named(page, "Back").grab_focus()
			await _key(page, KEY_ENTER)
		else:
			await _click(page, at)
		eq(page.setup, null, "lobby after one press by " + way)
		check(page.lobby != null, "still on the lobby after " + way)
		unmount()


func test_the_last_choice_is_the_length_of_the_next_party_and_of_a_start_by_a_phone() -> void:
	await _setup()
	check(host.party_host.set_length(3), "chosen")
	unmount()
	host = HostPage.new()
	host.port = 0
	host.save_path = run_path("party_setup_party.json")
	tree.root.add_child(host)
	server = host.server
	check(host.start(), "hosting")
	host.open_party()
	host.set_process(false)
	eq(host.party_host.party.length, 3, "the new party")
	var client := connect_client()
	client.socket.send_text(join_text())
	check(got(client, 1), "join answered")
	var party: Party = host.party_host.party
	party.set_ready(party.players[0].number, true)
	# A phone's Start, as the server hands it on.
	server.player_asked.emit(party.players[0].number, "start", party.turn)
	eq(party.phase, Party.Phase.GOAL, "started by the phone")
	eq(party.length, 3, "with the last choice")


func test_after_new_party_the_lobby_has_the_last_choice() -> void:
	await _setup()
	var party: Party = host.party_host.party
	check(host.party_host.set_length(7), "chosen")
	# As a party gone on with from its own file: another length than the last choice.
	party.set_length(3)
	party.start()
	# The host follows the party into its game, and closes joining.
	host.picture(PICTURE_MS)
	party.end_party()
	check(host.party_host.ask(Asks.What.FRESH, party.turn), "new party")
	eq(party.length, 7, "length")


func test_no_length_is_set_or_kept_outside_the_lobby() -> void:
	await _setup()
	check(host.party_host.set_length(3), "in the lobby")
	host.party_host.party.start()
	check(not host.party_host.set_length(7), "under way")
	eq(host.party_host.setup.length(), 3, "kept")


# How many of the host's picture signals call this page: a page that is gone must not be called from them.
func _hears(page: Object) -> int:
	return host.stepped.get_connections().filter(
		func(one: Dictionary) -> bool:
			var callable: Callable = one["callable"]
			return callable.get_object() == page).size()


func test_a_setup_out_of_the_tree_stops_hearing_the_host() -> void:
	var page_setup := await _setup()
	eq(_hears(page_setup), 1, "heard while shown")
	page_setup.get_parent().remove_child(page_setup)
	eq(_hears(page_setup), 0, "not heard once out of the tree")
	page_setup.free()
