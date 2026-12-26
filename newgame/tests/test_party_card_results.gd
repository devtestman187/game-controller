## The big screen's get-ready card and results page: what they say, that they stand in place of the pages under them,
## that no press carries over to them, and that a child can read them.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
	[Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)],
]
const FRAME_MS := 100
const NAMES: Array[String] = ["Abe", "Bo", "Cal", "Dee"]

var page: Page
var _pauses := 0
var _port := 0
var _save := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_port = _port
		HostPage.default_save_path = _save
		page = null
	server = null


## The shell with setup open and `players` in, under a host that only steps when a test says so.
func _setup_open(players := 1, screen: Array = SCREENS[1], kind := Page.Kind.BIG) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_card_results.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = screen[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	_pauses = 0
	await mount(page, screen[0])
	if kind != Page.Kind.TV:
		page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in players:
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = NAMES[i]
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()


## To the card. False, and a failed check, when there is no card page.
func _to_card(players := 1, screen: Array = SCREENS[1], kind := Page.Kind.BIG) -> bool:
	await _setup_open(players, screen, kind)
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(_party())
	_pictures(1)
	await settle()
	eq(_party().phase, Party.Phase.CARD, "phase")
	check(page.card != null, "a card page is there")
	if page.card == null:
		return false
	page.card.pause.connect(_count_pause)
	return true


func _to_game(players := 1, screen: Array = SCREENS[1]) -> void:
	await _setup_open(players, screen)
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(_party())
	# The card lasts 3 s: 31 pictures of 100 ms are past it.
	_pictures(31)
	await settle()
	eq(_party().phase, Party.Phase.GAME, "phase")


## Ends the running game with these places. False, and a failed check, when there is no results page.
func _finish(places: Array[int], away: Array[int] = []) -> bool:
	var result := Result.new()
	result.places = places
	result.away = away
	check(_party().game_done(result), "the game is done")
	_pictures(1)
	await settle()
	check(page.results_page != null, "a results page is there")
	if page.results_page == null:
		return false
	page.rally.pause.connect(_count_pause)
	return true


## The moment after the game, watched by somebody who presses nothing: the spec's 8 s.
func _let_moment_pass() -> void:
	eq(_party().phase, Party.Phase.REWARD, "the moment")
	_party().step(8000)
	_pictures(1)
	await settle()


func _count_pause() -> void:
	_pauses += 1


func _party() -> Party:
	return page.host.party_host.party


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)


func _click(at: Vector2, downs: Array = [true, false]) -> void:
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


func _ok(downs: Array = [true, false]) -> void:
	if downs[0]:
		past_fresh(page)
	for down: bool in downs:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.physical_keycode = KEY_ENTER
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


## The words a named node shows; "" when it is not shown.
func _words(on: Control, node_name: String) -> String:
	var node := on.find_child(node_name, true, false) as Control
	if node == null or not node.is_visible_in_tree():
		return ""
	return node.get("text")


func _rows(prefix: String) -> Array[String]:
	var out: Array[String] = []
	for i in 4:
		out.append(_words(page.results_page, prefix + str(i)))
	return out


func test_the_card_stands_in_place_of_lobby_and_setup_and_ok_opens_nothing() -> void:
	if not await _to_card():
		return
	check(page.card.is_visible_in_tree(), "card shown")
	check(not page.lobby.is_visible_in_tree(), "lobby hidden")
	eq(page.setup, null, "setup closed")
	check((page.get_node("Paper") as Control).visible, "paper under the card")
	check(page.get_viewport().gui_get_focus_owner() == null, "nothing holds the focus")
	await _ok()
	eq(page.setup, null, "OK opens no setup")
	var before := page.lobby.refreshes
	_pictures(10)
	eq(page.lobby.refreshes, before, "hidden lobby refreshes")
	_pictures(21)
	await settle()
	eq(page.card, null, "card gone after 3 s")
	check(page.rally != null, "the race")


func test_the_card_says_which_game_it_is() -> void:
	if not await _to_card():
		return
	# A party is 5 games unless chosen otherwise (party.gd START_LENGTH).
	eq(_words(page.card, "Game"), "Game 1 of 5", "first")
	eq(_words(page.card, "Kind"), "Rally", "the game")
	eq(_words(page.card, "GetReady"), "Get ready!", "ready")
	var writes := page.card.writes
	_pictures(5)
	eq(page.card.writes, writes, "nothing written again")
	_party().games_played = 1
	_pictures(1)
	eq(_words(page.card, "Game"), "Game 2 of 5", "second")
	eq(page.card.writes, writes + 1, "one label written")
	_party().games_played = 4
	_pictures(1)
	eq(_words(page.card, "Game"), "Last game! Two floors!", "fifth of five")


func test_pause_on_the_card_is_a_fingers_button_and_back() -> void:
	if not await _to_card():
		return
	eq(page.card.corner.text, "Pause", "words")
	check(page.card.corner.visible, "shown to a finger")
	await _ok()
	eq(_pauses, 0, "no key")
	await _click(page.card.corner.get_global_rect().get_center())
	eq(_pauses, 1, "a finger")
	# Out of the Pause that opened, so that Back asks again.
	check(page.go_back(), "Back keeps playing")
	check(page.go_back(), "Back is used")
	eq(_pauses, 2, "Back asks for pause")
	check(page.host != null and page.card != null, "still on the card")
	unmount()
	if await _to_card(1, SCREENS[3], Page.Kind.TV):
		check(not page.card.corner.visible, "a TV has no finger")


func test_the_results_name_the_winner_and_list_places_with_their_gain() -> void:
	await _to_game(4)
	if not await _finish([3, 1, 4, 2]):
		return
	check(page.rally.is_visible_in_tree(), "over the race")
	check(not page.lobby.is_visible_in_tree(), "lobby hidden")
	eq(_words(page.results_page, "Title"), "Cal wins!", "winner")
	eq(_rows("Name"), ["Cal", "Abe", "Dee", "Bo"] as Array[String], "order")
	eq(_rows("Place"), ["1st", "2nd", "3rd", "4th"] as Array[String], "places")
	# The points table: 3, 2, 1, 1.
	eq(_rows("Gain"), ["+3", "+2", "+1", "+1"] as Array[String], "gains")
	# The heads every other page shows too (test_party_faces.gd): seats 3, 1, 4, 2.
	var colors: Array[String] = ["#8124bd", "#3494f3", "#1acfbe", "#f58703"]
	var hats: Array[String] = ["bow", "ears", "cap", "antenna"]
	for i in 4:
		var face := page.results_page.find_child("Face%d" % i, true, false) as TextureRect
		var want := Face.paint(Color(colors[i]), hats[i])
		check(face.texture.get_image().get_data() == want.get_image().get_data(), "head of row %d" % i)
	var writes := page.results_page.writes
	_pictures(10)
	eq(page.results_page.writes, writes, "nothing written again")


func test_a_computer_winner_gets_no_title_and_its_row_is_a_face() -> void:
	await _to_game(1)
	if not await _finish([0, 1, 0, 0]):
		return
	eq(_words(page.results_page, "Title"), "", "no winner line")
	eq(_rows("Name"), ["", "Abe", "", ""] as Array[String], "names")
	eq(_rows("Gain"), ["", "+2", "", ""] as Array[String], "gains")
	for i in 4:
		check((page.results_page.find_child("Face%d" % i, true, false) as TextureRect).texture != null, "face %d" % i)


func test_who_was_away_has_no_place_and_stands_last() -> void:
	await _to_game(3)
	if not await _finish([3, 1, 2], [3]):
		return
	eq(_words(page.results_page, "Title"), "Abe wins!", "the first with a place")
	eq(_rows("Name"), ["Abe", "Bo", "Cal", ""] as Array[String], "order")
	eq(_rows("Place"), ["1st", "2nd", "", ""] as Array[String], "places")
	# An away player gets 1 point.
	eq(_rows("Gain"), ["+3", "+2", "+1", ""] as Array[String], "gains")


func test_the_last_games_results_say_go_on_and_the_button_leads_to_the_end() -> void:
	await _to_game(1)
	_party().length = 1
	if not await _finish([1, 0, 0, 0]):
		return
	eq(page.results_page.next.text, "Go on", "the last game")
	# The only game counts double: 3 * 2.
	eq(_rows("Gain"), ["+6", "", "", ""] as Array[String], "doubled")
	await _click(page.results_page.next.get_global_rect().get_center())
	check(page.reward != null and page.reward.is_visible_in_tree(), "Go on leads to the moment's page")
	eq(page.results_page, null, "the results are gone")
	await _let_moment_pass()
	eq(_party().phase, Party.Phase.END, "the end")
	check(page.ending != null and page.ending.is_visible_in_tree(), "the end's page")


func test_an_unfinished_puzzle_has_no_place_and_a_finished_one_says_1st() -> void:
	for done: bool in [false, true]:
		await _to_game(1)
		var result := Result.new()
		result.kind = Result.Game.SHAPE_RACE
		result.places = [1]
		result.finished = done
		check(_party().game_done(result), "the game is done")
		_pictures(1)
		await settle()
		eq(_rows("Place")[0], "1st" if done else "", "place, finished %s" % done)
		unmount()


func test_the_gain_stands_large_with_a_gold_star() -> void:
	for screen: Array in SCREENS:
		await _to_game(1, screen)
		if not await _finish([0, 1, 0, 0]):
			return
		await settle()
		var on := page.results_page
		var star := on.find_child("Gain1Star", true, false) as Control
		var gain := on.find_child("Gain1", true, false) as Label
		check(star != null and star.is_visible_in_tree(), "a star beside the gain %s" % screen[0])
		if star != null:
			check(star.get_global_rect().end.x <= gain.get_global_rect().position.x + 1.0, "star left %s" % screen[0])
			check(star.get_global_rect().position.x >= (on.find_child("Name1", true, false) as Control)
				.get_global_rect().end.x, "star clear of the name %s" % screen[0])
		var px := gain.get_theme_font_size("font_size")
		for other: String in ["Name1", "Place1"]:
			var size := (on.find_child(other, true, false) as Label).get_theme_font_size("font_size")
			check(px > size, "the +N is the largest: %d against %s %d at %s" % [px, other, size, screen[0]])
		var none := on.find_child("Gain0Star", true, false) as Control
		check(none == null or not none.is_visible_in_tree(), "no star where nothing was won %s" % screen[0])
		unmount()


func test_next_game_has_the_focus_at_the_shared_place_and_goes_on_to_the_board() -> void:
	await _to_game(1)
	if not await _finish([1, 0, 0, 0]):
		return
	var next := page.results_page.next
	eq(next.text, "Next game", "words")
	var place := Parts.main_rect(SCREENS[1][1])
	check(next.get_global_rect().is_equal_approx(place), "place: got %s, want %s" % [next.get_global_rect(), place])
	eq(page.get_viewport().gui_get_focus_owner(), next, "focus")
	await _click(page.rally.corner.get_global_rect().get_center())
	eq(_pauses, 1, "the finger's pause works on the results")
	# "Keep playing" has the focus in the Pause.
	await _ok()
	_pictures(1)
	await _ok()
	await _let_moment_pass()
	eq(_party().phase, Party.Phase.BOARD, "board")
	eq(page.results_page, null, "results gone")
	eq(page.rally, null, "race gone")
	check(page.board != null and not page.lobby.is_visible_in_tree(), "the board in their place")


func test_next_game_asks_with_the_turn_it_shows() -> void:
	await _to_game(1)
	if not await _finish([1, 0, 0, 0]):
		return
	# A pause and going on are two turns the page has not been shown.
	_party().pause(Party.SCREEN)
	_party().go_on()
	await _click(page.results_page.next.get_global_rect().get_center())
	eq(_party().phase, Party.Phase.RESULTS, "an old turn is refused")
	_pictures(1)
	await _click(page.results_page.next.get_global_rect().get_center())
	eq(_party().phase, Party.Phase.REWARD, "the shown turn is taken")


func test_a_press_begun_before_the_results_does_not_press_next_game() -> void:
	await _to_game(1)
	await _ok([true])
	await _click(Parts.main_rect(SCREENS[1][1]).get_center(), [true])
	if not await _finish([1, 0, 0, 0]):
		return
	await _ok([false])
	await _click(page.results_page.next.get_global_rect().get_center(), [false])
	eq(_party().phase, Party.Phase.RESULTS, "still the results")


func test_the_card_reads_at_four_screens() -> void:
	for screen: Array in SCREENS:
		for players: int in [1, 4]:
			if await _to_card(players, screen):
				for games: int in [1, 4]:
					_party().games_played = games
					_pictures(1)
					await settle()
					# The whole shell, for the paper under the card.
					_check_reads(page, screen, "card %s, game %d" % [screen[0], games + 1])
			unmount()


func test_the_results_read_at_four_screens() -> void:
	for screen: Array in SCREENS:
		for players: int in [1, 2, 3, 4]:
			await _to_game(players, screen)
			for i in players:
				_party().player(i + 1).name = "W".repeat(10)
				_party().player(i + 1).points = 999
			var places: Array[int] = [1, 2, 3, 4]
			# Computer cars fill the race for one player only.
			places.resize(players)
			if players == 1:
				places = [1, 0, 0, 0]
			if await _finish(places):
				for number: int in _party().gains:
					_party().gains[number] = 999
				_pictures(1)
				await settle()
				_check_reads(page.results_page, screen, "results %s with %d" % [screen[0], players])
				_check_rows_clear("results %s" % screen[0])
			unmount()


func _check_reads(on: Control, screen: Array, at: String) -> void:
	var got := Readability.check(on, Vector2(screen[0]))
	eq(got.faults, [] as Array[String], "readable: " + at)
	check(got.seen >= 3, "its words were looked at: " + at)
	var safe: Rect2 = screen[1]
	var rects: Array[Rect2] = []
	for node: Node in on.find_children("*", "Control", true, false):
		var c := node as Control
		if not c.is_visible_in_tree() or not (c is Label or c is Button or c is TextureRect or c.has_method("art")):
			continue
		var rect := c.get_global_rect()
		check(safe.grow(0.5).encloses(rect), "%s inside the safe area: %s %s" % [c.name, at, rect])
		for other in rects:
			check(not rect.grow(-0.5).intersects(other), "%s overlaps %s: %s %s" % [c.name, other, at, rect])
		rects.append(rect)


func _check_rows_clear(at: String) -> void:
	var card := (page.results_page.find_child("ResultCard", true, false) as Control).get_global_rect()
	var pause := page.rally.corner.get_global_rect()
	check(not card.intersects(pause), "the card leaves Pause in sight: %s, card %s, Pause %s" % [at, card, pause])
	var places := page.rally.find_children("RankPlace*", "Label", true, false)
	check(not places.is_empty(), "the race's places are looked at: " + at)
	for node: Node in places:
		var place := node as Label
		if place.is_visible_in_tree():
			check(not card.intersects(place.get_global_rect()), "the card covers %s: %s" % [place.name, at])
	for i in 4:
		for part: String in ["Place", "Face", "Name", "Gain"]:
			var node := page.results_page.find_child(part + str(i), true, false) as Control
			if node.is_visible_in_tree():
				var rect := node.get_global_rect()
				check(not rect.intersects(page.rally.corner.get_global_rect()), "%s clear of Pause: %s" % [node.name, at])
