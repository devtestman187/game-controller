## The big screen's lobby: the row, the join card with the code, Start and Back. Read at four screens, worked with a
## remote, a finger or a mouse, written only where something changed and left alone while hidden.
extends "res://tests/party_lobby_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")

const CANT := "Can't host now.\nClose the other game."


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


func _result() -> Result:
	var result := Result.new()
	result.places.append(1)
	return result


func test_a_lobby_asks_for_the_addresses_every_5_s() -> void:
	await _lobby()
	host.picture(PICTURE_MS)
	# The first picture of a lobby asks at once; then 4017 ms (17 + 4000) stay quiet, 5017 ms ask, 4999 ms stay
	# quiet and 5000 ms ask again.
	var at_once := _asked
	host.picture(4000)
	eq(_asked, at_once, "4 s into the lobby: not yet")
	host.picture(1000)
	eq(_asked, at_once + 1, "5 s into the lobby: asked")
	host.picture(4999)
	eq(_asked, at_once + 1, "just under 5 s since: not yet")
	host.picture(1)
	eq(_asked, at_once + 2, "5 s since: asked again")


func test_no_address_is_asked_from_the_card_through_a_game_and_its_results() -> void:
	await _lobby()
	_seat(1, "Leo", true)
	host.picture(PICTURE_MS)
	var party: Party = host.party_host.party
	party.start()
	var before := _asked
	host.picture(Party.CARD_MS - 1)
	eq(party.phase, Party.Phase.CARD, "still the card")
	host.picture(1)
	eq(party.phase, Party.Phase.GAME, "the game after the card's time")
	for _i in 10:
		host.picture(1000)
	eq(party.phase, Party.Phase.GAME, "10 s of game")
	check(party.game_done(_result()), "the game is handed in")
	for _i in 30:
		host.picture(1000)
	eq(party.phase, Party.Phase.RESULTS, "30 s of results")
	eq(_asked, before, "no address asked from the card through the results")


func test_the_first_picture_back_in_a_new_lobby_asks_at_once() -> void:
	await _lobby()
	_seat(1, "Leo", true)
	host.picture(PICTURE_MS)
	host.party_host.party.start()
	host.picture(Party.CARD_MS)
	check(host.party_host.party.game_done(_result()), "a game is handed in")
	host.open_party()
	host.set_process(false)
	var party: Party = host.party_host.party
	eq(party.phase, Party.Phase.LOBBY, "a new lobby")
	var before := _asked
	host.picture(PICTURE_MS)
	eq(_asked, before + 1, "the first picture of the new lobby asks at once")
	host.picture(PICTURE_MS)
	eq(_asked, before + 1, "the next picture does not")


# How many of the host's picture signals call this page: a page that is gone must not be called from them.
func _hears(page: Object) -> int:
	return host.stepped.get_connections().filter(
		func(one: Dictionary) -> bool:
			var callable: Callable = one["callable"]
			return callable.get_object() == page).size()


func test_a_lobby_out_of_the_tree_stops_hearing_the_host() -> void:
	var shown := await _lobby()
	eq(_hears(shown), 1, "heard while shown")
	shown.get_parent().remove_child(shown)
	eq(_hears(shown), 0, "not heard once out of the tree")
	shown.free()
