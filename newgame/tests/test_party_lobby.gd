## The big screen's lobby: the row, the join card with the code, Start and Back. Read at four screens, worked with a
## remote, a finger or a mouse, written only where something changed and left alone while hidden.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Lobby := preload("res://scripts/party/screens/lobby_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Party := preload("res://scripts/party/party.gd")

## Screens and their safe areas (956x440 loses 62 px at both sides and 21 at the bottom).
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const LONG_NAME := "WWWWWWWWWW"
const CANT := "Can't host now.\nClose the other game."

var host: HostPage
var lobby: Lobby
## What the lobby asked for, in order.
var _starts: Array[int] = []
var _backs := 0


func unmount() -> void:
	for client in clients:
		client.socket.close(-1)
	clients.clear()
	if host != null:
		host.get_parent().remove_child(host)
		host.free()
		host = null
	# The server here is the host's own, freed with it.
	server = null
	super()


func tick(delta_ms: int) -> void:
	host.picture(delta_ms)
	for client in clients:
		client.poll()
	OS.delay_msec(1)


## A lobby with its host and an open party that only steps when a test says so. A port of 0 is free; a held port makes a
## host that cannot start.
func _lobby(screen: Array = SCREENS[1], port := 0, tv := false) -> Lobby:
	host = HostPage.new()
	host.port = port
	host.save_path = "res://build/probe/party_lobby.json"
	host.rng.seed = 1
	tree.root.add_child(host)
	server = host.server
	if host.start():
		host.open_party()
	host.set_process(false)
	var page := Control.new()
	var paper := Parts.paper()
	paper.size = Vector2(screen[0])
	page.add_child(paper)
	lobby = Lobby.new()
	lobby.tv = tv
	page.add_child(lobby)
	_starts.clear()
	_backs = 0
	lobby.start_chosen.connect(func(turn: int) -> void: _starts.append(turn))
	lobby.back_chosen.connect(func() -> void: _backs += 1)
	await mount(page, screen[0])
	lobby.lay_out(screen[1])
	lobby.show_host(host)
	await settle()
	return lobby


func _seat(seat: int, called: String, ready := false) -> void:
	var p := host.party_host.party.join(seat, seat)
	p.name = called
	p.ready = ready
	lobby.refresh()


func _part(path: String) -> Control:
	var found := lobby.get_node_or_null(path) as Control
	return found if found != null and found.is_visible_in_tree() else null


func _text(path: String) -> String:
	var found := _part(path)
	return "(none)" if found == null else str(found.get("text"))


func _texts() -> Array[String]:
	var out: Array[String] = []
	for node: Node in lobby.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
			out.append(str(node.get("text")))
	out.sort()
	return out


func _disabled() -> String:
	var b := _part("Start") as Button
	return "(none)" if b == null else str(b.disabled)


func _focused() -> String:
	var held := lobby.get_viewport().gui_get_focus_owner()
	return str(held.name) if held != null else "(none)"


func _key(code: Key, downs: Array = [true, false]) -> void:
	for down: bool in downs:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		lobby.get_viewport().push_input(e)
	await settle()


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		lobby.get_viewport().push_input(e)
	await settle()


func test_an_empty_lobby_shows_the_join_words_the_code_free_places_and_a_greyed_start() -> void:
	await _lobby()
	var code := host.code()
	eq(code.length(), 4, "a code to join with")
	var want: Array[String] = [code, "Back", "Join on your phone", "Or type the code:", "Start"]
	want.sort()
	eq(_texts(), want, "words")
	eq(_text("JoinCard/Code"), code, "the code on the card")
	for i in 4:
		check(_part("Row/Place%d" % i) != null, "free place %d" % i)
	eq(_disabled(), "true", "Start greyed with nobody here")
	eq(_focused(), "Start", "focus")


func test_a_phone_that_joins_takes_a_place_and_start_lights_up() -> void:
	await _lobby()
	var client := connect_client()
	client.socket.send_text(join_text())
	check(got(client, 1), "join answered")
	host.picture(PICTURE_MS)
	eq(_disabled(), "false", "Start")
	check(_part("Row/Place0/Face") != null, "a face in place 0")
	eq(_focused(), "Start", "focus stays")


func test_start_is_greyed_again_when_the_only_player_is_away() -> void:
	await _lobby()
	_seat(1, "Leo")
	eq(_disabled(), "false", "here")
	host.party_host.party.set_here(1, false)
	lobby.refresh()
	eq(_disabled(), "true", "away")


func test_players_stand_in_seat_order_with_a_tick_when_ready() -> void:
	await _lobby()
	_seat(3, "Sam", true)
	_seat(1, "Leo")
	eq(_text("Row/Place0/Name"), "Leo", "seat 1 first")
	eq(_text("Row/Place1/Name"), "Sam", "seat 3 next")
	check(_part("Row/Place0/Mark") == null, "no tick for Leo")
	check(_part("Row/Place1/Mark") != null, "tick for Sam")


func test_an_away_player_is_grey() -> void:
	await _lobby()
	_seat(1, "Leo")
	host.party_host.party.set_here(1, false)
	lobby.refresh()
	var face := _part("Row/Place0/Face") as TextureRect
	if face == null:
		check(false, "no face")
		return
	var image := face.texture.get_image()
	# The ring at the head's left side, where no hat lies.
	eq(image.get_pixel(23, 76).to_html(false), "a6a6a6", "ring of the face")


func test_the_lobby_reads_and_fits_at_four_screens_with_none_one_and_four() -> void:
	for screen: Array in SCREENS:
		for count: int in [0, 1, 4]:
			await _lobby(screen)
			for i in count:
				_seat(i + 1, LONG_NAME, true)
			await settle()
			var size: Vector2i = screen[0]
			var at := "%d players at %s" % [count, size]
			var r: Dictionary = Readability.check(lobby.get_parent(), Vector2(size))
			eq(r.faults, [] as Array[String], "readability " + at)
			# Three texts on the card, two buttons and one name a player.
			eq(r.seen, 5 + count, "texts seen " + at)
			_check_boxes(screen[1], at)
			unmount()


## The card, the places, Start and Back are inside the safe area and apart; the card holds its texts apart; the digits
## are three times the words or more, to read from a sofa.
func _check_boxes(safe: Rect2, at: String) -> void:
	var boxes: Array[Rect2] = []
	for path: String in ["JoinCard", "Back", "Start", "Row/Place0", "Row/Place1", "Row/Place2", "Row/Place3"]:
		var c := _part(path)
		if c == null:
			check(false, "no %s %s" % [path, at])
			return
		var box := c.get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s %s outside the safe area %s" % [path, box, at])
		for other in boxes:
			check(not box.intersects(other), "%s overlaps %s" % [path, at])
		boxes.append(box)
	check(boxes[2].is_equal_approx(Parts.main_rect(safe)), "Start at the main button's place " + at)
	check(boxes[1].is_equal_approx(Parts.corner_rect(safe)), "Back in the corner " + at)
	var inside: Array[Rect2] = []
	for path: String in ["JoinCard/Join", "JoinCard/Type", "JoinCard/Code"]:
		var c := _part(path)
		if c == null:
			check(false, "no %s %s" % [path, at])
			return
		var box := c.get_global_rect()
		check(boxes[0].grow(0.5).encloses(box), "%s %s leaves the card %s %s" % [path, box, boxes[0], at])
		for other in inside:
			check(not box.intersects(other), "%s overlaps on the card %s" % [path, at])
		inside.append(box)
	var words := (_part("JoinCard/Join") as Label).get_theme_font_size("font_size")
	var digits := (_part("JoinCard/Code") as Label).get_theme_font_size("font_size")
	check(digits >= words * 3, "digits %d px beside words %d px %s" % [digits, words, at])


func test_ok_on_start_asks_in_the_turn_shown_and_a_greyed_start_asks_nothing() -> void:
	await _lobby()
	await _key(KEY_ENTER)
	eq(_starts, [] as Array[int], "greyed")
	_seat(1, "Leo")
	host.party_host.party.turn = 7
	lobby.refresh()
	await _key(KEY_ENTER)
	eq(_starts, [7] as Array[int], "asked")


func test_the_end_of_a_press_begun_elsewhere_presses_nothing() -> void:
	await _lobby()
	_seat(1, "Leo")
	await _key(KEY_ENTER, [false])
	eq(_starts, [] as Array[int], "a release alone")


func test_a_click_or_a_tap_presses_start_and_back() -> void:
	await _lobby()
	_seat(1, "Leo")
	var start := _part("Start")
	var back := _part("Back")
	if start == null or back == null:
		check(false, "no buttons")
		return
	await _click(start.get_global_rect().get_center())
	eq(_starts.size(), 1, "Start")
	await _click(back.get_global_rect().get_center())
	eq(_backs, 1, "Back")


func test_a_remote_goes_up_to_back_and_down_to_start() -> void:
	await _lobby()
	for step: Array in [[KEY_LEFT, "Start"], [KEY_RIGHT, "Start"], [KEY_DOWN, "Start"], [KEY_UP, "Back"],
			[KEY_UP, "Back"], [KEY_LEFT, "Back"], [KEY_RIGHT, "Back"], [KEY_DOWN, "Start"]]:
		await _key(step[0])
		eq(_focused(), step[1], "after key %d" % step[0])
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	eq(_backs, 1, "OK on Back")


func test_the_same_again_writes_nothing() -> void:
	await _lobby()
	_seat(1, "Leo")
	var written := lobby.writes
	check(written > 0, "the first values are written")
	lobby.refresh()
	host.picture(PICTURE_MS)
	eq(lobby.writes, written, "nothing changed")
	_seat(2, "Ava")
	check(lobby.writes > written, "a new player is written")


func test_a_hidden_lobby_is_not_refreshed() -> void:
	await _lobby()
	var before := lobby.refreshes
	host.picture(PICTURE_MS)
	eq(lobby.refreshes, before + 1, "shown: refreshed")
	lobby.visible = false
	host.picture(PICTURE_MS)
	host.picture(PICTURE_MS)
	lobby.refresh()
	eq(lobby.refreshes, before + 1, "hidden: left alone")
	lobby.visible = true
	eq(lobby.refreshes, before + 2, "refreshed when shown again")


func test_a_host_that_cannot_start_shows_only_the_words_and_back() -> void:
	var holder := TCPServer.new()
	eq(holder.listen(0, LOOPBACK), OK, "port held")
	for screen: Array in SCREENS:
		await _lobby(screen, holder.get_local_port())
		var size: Vector2i = screen[0]
		eq(_texts(), ["Back", CANT] as Array[String], "words at %s" % size)
		var r: Dictionary = Readability.check(lobby.get_parent(), Vector2(size))
		eq(r.faults, [] as Array[String], "readability at %s" % size)
		eq(_focused(), "(none)", "focus does not land on Back by itself")
		var back := _part("Back")
		if back == null:
			check(false, "no Back")
		else:
			await _click(back.get_global_rect().get_center())
			eq(_backs, 1, "Back")
		unmount()
	holder.stop()


## The shell on a big screen or a TV, with the lobby open.
func _shell(kind: Page.Kind) -> Page:
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	await mount(page, Vector2i(844, 390))
	if kind != Page.Kind.TV:
		page.title.main.pressed.emit()
		await settle()
	return page


func test_the_shell_opens_the_lobby_and_back_returns_to_the_title() -> void:
	var page := await _shell(Page.Kind.BIG)
	if page.lobby == null:
		check(false, "no lobby")
		return
	check(page.lobby.is_visible_in_tree(), "lobby shown")
	eq(page.lobby.find_child("Code", true, false).get("text"), page.host.code(), "the host's code")
	(page.lobby.find_child("Back", true, false) as Button).pressed.emit()
	await settle()
	eq(page.lobby, null, "lobby closed")
	eq(page.host, null, "host closed")
	check(page.title.visible, "title shown")


func test_start_in_the_shell_starts_the_party() -> void:
	var page := await _shell(Page.Kind.TV)
	if page.lobby == null:
		check(false, "no lobby")
		return
	var start := page.lobby.find_child("Start", true, false) as Button
	check(not start.visible, "a TV with no phone in shows no Start")
	var party: Party = page.host.party_host.party
	page.host.set_process(false)
	party.join(1, 1)
	page.lobby.refresh()
	start.pressed.emit()
	await settle()
	if page.setup == null:
		check(false, "no setup")
		return
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	eq(party.phase, Party.Phase.CARD, "phase")


func test_a_tv_lobby_shows_start_only_with_a_phone_in_and_focuses_it_then() -> void:
	await _lobby(SCREENS[1], 0, true)
	eq(_disabled(), "(none)", "no Start")
	eq(_focused(), "(none)", "nothing to press")
	_seat(1, "Leo")
	eq(_disabled(), "false", "Start with a phone in")
	eq(_focused(), "Start", "focus")
	await _key(KEY_UP)
	eq(_focused(), "Back", "up to Back")
	host.party_host.party.set_here(1, false)
	lobby.refresh()
	eq(_disabled(), "(none)", "hidden again")
	await _key(KEY_DOWN)
	eq(_focused(), "Back", "no way down to a hidden Start")
	host.party_host.party.set_here(1, true)
	lobby.refresh()
	eq(_focused(), "Back", "the focus does not move by itself")
	await _key(KEY_DOWN)
	eq(_focused(), "Start", "down to Start")
