## How the party's pages use their room: the results without a winner's line, the Pause card around what it holds, the
## race's own Pause button under the card, and the words and dots of "How many games?".
extends "res://tests/join_net_case.gd"

const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Readability := preload("res://tests/readability.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Asks := preload("res://scripts/party/party_asks.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const FRAME_MS := 100
## The card lasts 3 s: 31 pictures of 100 ms are past it.
const PAST_CARD := 31
## The most room, as shares of the safe height: inside a frame above and below, and between a title and a button.
const MOST_EDGE := 0.05
const MOST_UNDER_TITLE := 0.1
## Pixels that rounding may move a part by.
const ROUNDING_PX := 2.0

var page: Page
var _port := 0
var _save := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_port = _port
		HostPage.default_save_path = _save
		page = null
	server = null


## The shell with setup open and one player, under a host that only steps when a test says so.
func _open(screen: Array, kind := Page.Kind.BIG) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_layout.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = screen[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	if kind != Page.Kind.TV:
		page.title.main.pressed.emit()
	page.host.set_process(false)
	_party().join(1, 1)
	_party().player(1).name = "Leo"
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()


func _close() -> void:
	page.get_parent().remove_child(page)
	page.free()
	unmount()


func _to_card() -> void:
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(_party())
	await _pictures(1)


func _to_game() -> void:
	await _to_card()
	await _pictures(PAST_CARD)
	eq(_party().phase, Party.Phase.GAME, "phase")


func _to_results(places: Array[int]) -> void:
	var result := Result.new()
	result.places = places
	check(_party().game_done(result), "the game is done")
	await _pictures(1)


func _party() -> Party:
	return page.host.party_host.party


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)
	await settle()


func _pause_by(actor: int) -> bool:
	check(Asks.take(_party(), actor, Asks.What.PAUSE, _party().turn), "paused")
	await _pictures(1)
	check(page.pause != null, "a Pause is open")
	return page.pause != null


func test_a_computers_win_leaves_no_hole_and_the_rows_share_the_height() -> void:
	for screen: Array in SCREENS:
		await _open(screen)
		await _to_game()
		await _to_results([Player.COMPUTER, 1, Player.COMPUTER, Player.COMPUTER])
		var card := page.results_page.find_child("ResultCard", true, false) as Control
		var rows: Array[Control] = []
		for i in 4:
			rows.append(page.results_page.find_child("Place%d" % i, true, false).get_parent() as Control)
		var area: Rect2 = screen[1]
		var high := area.size.y
		var above := rows[0].position.y
		var below := card.size.y - rows[3].get_rect().end.y
		check(above <= high * MOST_EDGE, "no hole above the rows at %s: %s px" % [screen[0], above])
		check(absf(above - below) <= ROUNDING_PX, "even at %s: %s above, %s below" % [screen[0], above, below])
		for i in 3:
			var gap := rows[i + 1].position.y - rows[i].get_rect().end.y
			check(absf(gap) <= ROUNDING_PX, "rows share the height at %s: gap %s" % [screen[0], gap])
		var got := Readability.check(page.results_page, Vector2(screen[0]))
		eq(got.faults, [] as Array[String], "readable at %s" % screen[0])
		_close()


func test_a_players_win_keeps_the_rows_under_the_headline() -> void:
	await _open(SCREENS[1])
	await _to_game()
	await _to_results([1, Player.COMPUTER, Player.COMPUTER, Player.COMPUTER])
	var title := page.results_page.find_child("Title", true, false) as Control
	var row := page.results_page.find_child("Place0", true, false).get_parent() as Control
	check(title.visible and row.position.y >= title.get_rect().end.y - ROUNDING_PX,
		"row at %s, headline ends at %s" % [row.position.y, title.get_rect().end.y])


## Shares of the safe height, as the sketch's card: the room inside its frame, the headline, and the card's gap to the
## top of its room and to the button.
const CARD_PAD := 0.015
const CARD_TITLE := 0.11
const CARD_GAP := 0.02
## Who had which place, for 1, 2 and 4 rows. A computer car first leaves no headline; so does a puzzle left unfinished.
const ENDS: Array = [
	[[1], true],
	[[1, 0], true],
	[[1, 0, 0, 0], true],
	[[0], false],
	[[0, 1], false],
	[[0, 1, 0, 0], false],
]


func test_the_results_card_is_as_high_as_its_rows_and_stands_in_the_middle_over_the_button() -> void:
	for screen: Array in SCREENS:
		var row_high := 0.0
		for end: Array in ENDS:
			var places: Array[int] = []
			places.assign(end[0])
			await _open(screen)
			await _to_game()
			await _to_results(places)
			var at := "%s %s" % [screen[0], places]
			var card := page.results_page.find_child("ResultCard", true, false) as Control
			var row := page.results_page.find_child("Place0", true, false).get_parent() as Control
			var area: Rect2 = screen[1]
			var high := area.size.y
			var top := page.rally.corner.get_global_rect().end.y + high * CARD_GAP
			var bottom := page.results_page.next.global_position.y - high * CARD_GAP
			var above := high * (CARD_PAD + (CARD_TITLE if end[1] else 0.0))
			# One row is as high as each of four under a headline in all the room.
			if row_high == 0.0:
				row_high = (bottom - top - high * (CARD_PAD * 2.0 + CARD_TITLE)) / 4.0
			check(absf(row.size.y - row_high) <= ROUNDING_PX, "row %s: %s, want %s" % [at, row.size.y, row_high])
			check(absf(row.position.y - above) <= ROUNDING_PX, "above the rows %s: %s" % [at, row.position.y])
			var want := above + places.size() * row_high + high * CARD_PAD
			check(absf(card.size.y - want) <= ROUNDING_PX, "card %s: %s, want %s" % [at, card.size.y, want])
			var over := card.global_position.y - top
			var under := bottom - card.get_global_rect().end.y
			check(absf(over - under) <= ROUNDING_PX, "in the middle %s: %s over, %s under" % [at, over, under])
			var button_x := page.results_page.next.get_global_rect().get_center().x
			check(absf(card.get_global_rect().get_center().x - button_x) <= ROUNDING_PX, "over the button " + at)
			var got := Readability.check(page.results_page, Vector2(screen[0]))
			eq(got.faults, [] as Array[String], "readable " + at)
			_close()


## The card holds everything shown, without a hole above it or between the title and the first button under it.
func _check_fits(screen: Array, at: String) -> void:
	var pause := page.pause
	var area: Rect2 = screen[1]
	var card := pause.card.get_global_rect()
	var top := INF
	var first_button := INF
	for part: Control in [pause.face, pause.title, pause.keep, pause.skip, pause.end, pause.yes, pause.no]:
		if not part.visible:
			continue
		var rect := part.get_global_rect()
		check(card.grow(0.5).encloses(rect), "%s on the card, %s %s" % [part.name, at, screen[0]])
		top = minf(top, rect.position.y)
		if part is Button:
			first_button = minf(first_button, rect.position.y)
	var above := top - card.position.y
	check(above <= area.size.y * MOST_EDGE, "no hole at the top, %s %s: %s px" % [at, screen[0], above])
	var under := first_button - pause.title.get_global_rect().end.y
	check(under <= area.size.y * MOST_UNDER_TITLE, "no hole under the title, %s %s: %s px" % [at, screen[0], under])
	var main: Button = pause.no if pause.no.visible else pause.keep
	var got := main.get_global_rect()
	var want := Parts.main_rect(area)
	check(got.is_equal_approx(want), "main button, %s %s: got %s, want %s" % [at, screen[0], got, want])


func test_the_pause_card_without_a_name_and_the_question_fit_what_they_hold() -> void:
	for screen: Array in SCREENS:
		await _open(screen)
		await _to_card()
		if not await _pause_by(Party.SCREEN):
			return
		_check_fits(screen, "no name")
		page.pause.end.pressed.emit()
		await settle()
		_check_fits(screen, "question")
		check(not page.pause.yes.get_global_rect().intersects(page.pause.end.get_global_rect()), "Yes off End party")
		page.pause.no.pressed.emit()
		await settle()
		_check_fits(screen, "no name again")
		_close()


func test_the_pause_card_without_skip_fits_what_it_holds() -> void:
	for screen: Array in SCREENS:
		for actor: int in [Party.SCREEN, 1]:
			await _open(screen)
			await _to_game()
			await _to_results([1, Player.COMPUTER, Player.COMPUTER, Player.COMPUTER])
			if not await _pause_by(actor):
				return
			check(not page.pause.skip.visible, "no Skip on the results")
			_check_fits(screen, "results, by %d" % actor)
			_close()


func test_the_races_pause_button_is_hidden_while_the_pause_card_is_open() -> void:
	await _open(SCREENS[1])
	await _to_game()
	check(page.rally.corner.is_visible_in_tree(), "there in the race")
	if not await _pause_by(Party.SCREEN):
		return
	check(not page.rally.corner.is_visible_in_tree(), "gone under the card")
	page.pause.keep.pressed.emit()
	await _pictures(1)
	check(page.rally.corner.is_visible_in_tree(), "back when the card closes")


func test_a_tv_gets_no_race_pause_button_after_the_card_closes() -> void:
	await _open(SCREENS[3], Page.Kind.TV)
	await _to_game()
	if not await _pause_by(Party.SCREEN):
		return
	page.pause.keep.pressed.emit()
	await _pictures(1)
	check(not page.rally.corner.is_visible_in_tree(), "no finger, no button")


## The words and the dots of a length are one group in the middle of its box. A Button writes its words in the middle
## of what its frame's margins leave.
func test_words_and_dots_are_centered_in_each_box_as_one_group() -> void:
	for screen: Array in SCREENS:
		await _open(screen)
		for word: String in ["Short", "Medium", "Long"]:
			var card := page.setup.find_child(word, true, false) as Button
			var box := card.get_theme_stylebox("normal")
			var font := card.get_theme_font("font")
			var text_high := font.get_height(card.get_theme_font_size("font_size"))
			var above := box.get_margin(SIDE_TOP)
			var room := card.size.y - above - box.get_margin(SIDE_BOTTOM)
			var text_top := above + (room - text_high) / 2.0
			var dot := card.get_node("Dot0") as Control
			var under := card.size.y - dot.get_rect().end.y
			check(absf(text_top - under) <= ROUNDING_PX,
				"%s at %s: %s px above the words, %s under the dots" % [word, screen[0], text_top, under])
			check(dot.position.y >= text_top + text_high - ROUNDING_PX, "%s at %s: dots under words" % [word, screen[0]])
		_close()
