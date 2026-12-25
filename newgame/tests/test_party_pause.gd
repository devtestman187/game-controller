## Pause on the big screen: who paused, Keep playing, Skip this game and End party with its question, opened by the
## corner button, Back or a phone in every phase from the card to the board, and the 3-2-1 over the race after it.
extends "res://tests/join_net_case.gd"

const Ink := preload("res://tests/count_ink.gd")
const Readability := preload("res://tests/readability.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const PausePage := preload("res://scripts/party/screens/pause_page.gd")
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
const FRAME_MS := 100
## The card lasts 3 s and the race's start count 3 s: 70 pictures of 100 ms are past both.
const DRIVING_PICTURES := 70
## Far past the end of a one-lap race.
const MOST_PICTURES := 1000
const LONG_NAME := "WWWWWWWWWW"
const COVERED_PICTURES := 60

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


## The party on the card of its first game, with one player, on a host that only steps when a test says so.
func _to_card(screen: Array = SCREENS[1], kind := Page.Kind.BIG) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = "res://build/probe/party_pause.json"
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
	page.host.party_host.options.laps = 1
	page.host.party_host.options.car_speed = 5.0
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await _pictures(1)


func _to_phase(phase: Party.Phase) -> void:
	for i in MOST_PICTURES:
		if _party().phase == phase:
			break
		page.host.picture(FRAME_MS)
	await settle()
	eq(_party().phase, phase, "phase")


func _to_driving() -> void:
	for i in DRIVING_PICTURES:
		page.host.picture(FRAME_MS)
	await settle()


func _to_board() -> void:
	_party().skip()
	await _pictures(1)


func _party() -> Party:
	return page.host.party_host.party


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)
	await settle()


## A phone's pause (1) or the big screen's own (Party.SCREEN), then the picture that shows it. False, and a failed
## check, when no Pause is there.
func _paused_by(actor: int) -> bool:
	check(Asks.take(_party(), actor, Asks.What.PAUSE, _party().turn), "paused")
	await _pictures(1)
	check(page.pause != null and page.pause.is_visible_in_tree(), "a Pause is open")
	return page.pause != null


func _focus() -> Control:
	return page.get_viewport().gui_get_focus_owner()


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func test_a_phones_pause_names_them_and_keep_playing_has_the_focus_at_the_shared_place() -> void:
	await _to_card()
	if not await _paused_by(1):
		return
	eq(page.pause.title.text, "Leo paused", "who")
	check(page.pause.face.visible and page.pause.face.texture != null, "their face")
	eq(page.pause.keep.text, "Keep playing", "words")
	eq(page.pause.skip.text, "Skip this game", "words")
	eq(page.pause.end.text, "End party", "words")
	var place := Parts.main_rect(SCREENS[1][1])
	var got := page.pause.keep.get_global_rect()
	check(got.is_equal_approx(place), "place: got %s, want %s" % [got, place])
	eq(_focus(), page.pause.keep, "focus")


func test_the_big_screens_own_pause_names_nobody() -> void:
	await _to_card()
	if not await _paused_by(Party.SCREEN):
		return
	eq(page.pause.title.text, "Pause", "words")
	check(not page.pause.face.visible, "no face")


func test_skip_is_there_on_the_card_and_in_a_game_only() -> void:
	await _to_card()
	if not await _paused_by(Party.SCREEN):
		return
	check(page.pause.skip.visible, "card")
	page.pause.keep.pressed.emit()
	await _to_phase(Party.Phase.GAME)
	if not await _paused_by(Party.SCREEN):
		return
	check(page.pause.skip.visible, "game")
	page.pause.keep.pressed.emit()
	await _to_phase(Party.Phase.RESULTS)
	if not await _paused_by(Party.SCREEN):
		return
	check(not page.pause.skip.visible, "results")
	page.pause.keep.pressed.emit()
	await _to_board()
	if not await _paused_by(Party.SCREEN):
		return
	check(not page.pause.skip.visible, "board")
	check(page.pause.end.visible, "End party on the board")


func test_skip_this_game_leaves_the_game_for_the_board() -> void:
	await _to_card()
	await _to_phase(Party.Phase.GAME)
	if not await _paused_by(Party.SCREEN):
		return
	page.pause.skip.pressed.emit()
	await _pictures(1)
	eq(_party().phase, Party.Phase.BOARD, "board")
	eq(page.pause, null, "Pause closed")
	eq(page.rally, null, "race gone")
	eq(_focus(), page.board.next, "focus on Next game")


func test_end_party_asks_first_with_no_focused() -> void:
	await _to_card()
	if not await _paused_by(1):
		return
	page.pause.end.pressed.emit()
	await settle()
	eq(_party().phase, Party.Phase.CARD, "nothing ended yet")
	eq(page.pause.title.text, "End this party?", "question")
	eq(page.pause.yes.text, "Yes", "words")
	eq(page.pause.no.text, "No", "words")
	eq(_focus(), page.pause.no, "No has the focus")
	for hidden: Control in [page.pause.keep, page.pause.skip, page.pause.end, page.pause.face]:
		check(not hidden.visible, "%s is not in the question" % hidden.name)
	var yes := page.pause.yes.get_global_rect()
	page.pause.no.pressed.emit()
	await settle()
	eq(page.pause.title.text, "Leo paused", "back to the Pause")
	eq(_focus(), page.pause.keep, "Keep playing has the focus")
	check(not yes.intersects(page.pause.end.get_global_rect()), "a second tap on End party is not on Yes")
	page.pause.end.pressed.emit()
	page.pause.yes.pressed.emit()
	await _pictures(1)
	eq(_party().phase, Party.Phase.END, "Yes ends")
	eq(page.pause, null, "Pause closed")
	eq(_focus(), page.ending.again, "focus on Play again")


func test_back_opens_it_in_every_phase_and_back_again_keeps_playing() -> void:
	await _to_card()
	for phase: Party.Phase in [Party.Phase.CARD, Party.Phase.GAME, Party.Phase.RESULTS, Party.Phase.BOARD]:
		if phase == Party.Phase.BOARD:
			_ask_next()
			await _pictures(1)
		else:
			await _to_phase(phase)
		check(page.go_back(), "Back is used")
		await settle()
		eq(_party().paused, true, "paused in phase %d" % phase)
		eq(_party().paused_by, Party.SCREEN, "by the big screen")
		if page.pause == null:
			check(false, "no Pause in phase %d" % phase)
			return
		check(page.go_back(), "Back is used")
		await settle()
		eq(_party().paused, false, "keeps playing in phase %d" % phase)
		eq(_party().phase, phase, "nothing left")
		eq(page.pause, null, "closed")


## As on a phone: a child who backs out of the question has not asked to play on.
func test_back_on_the_question_answers_no() -> void:
	await _to_card()
	if not await _paused_by(Party.SCREEN):
		return
	# A remote: from Keep playing up to End party, then OK.
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	eq(page.pause.title.text, "End this party?", "asked")
	check(page.go_back(), "Back is used")
	await settle()
	eq(_party().paused, true, "still paused")
	eq(_party().phase, Party.Phase.CARD, "not ended")
	if page.pause == null:
		check(false, "no Pause")
		return
	eq(page.pause.title.text, "Pause", "back to the Pause")
	eq(_focus(), page.pause.keep, "Keep playing has the focus")
	check(page.go_back(), "Back is used")
	await settle()
	eq(_party().paused, false, "Back on the Pause keeps playing")


func test_the_corner_button_opens_it_and_that_press_presses_nothing_in_it() -> void:
	await _to_card()
	await _click(page.card.corner.get_global_rect().get_center())
	eq(_party().paused, true, "paused")
	if page.pause == null:
		check(false, "no Pause")
		return
	eq(page.pause.title.text, "Pause", "as it was opened")
	eq(page.get_child(-1), page.pause, "over everything")


func test_a_press_that_closes_it_presses_nothing_behind() -> void:
	await _to_card()
	await _to_board()
	for way: StringName in [&"finger", &"ok"]:
		if not await _paused_by(Party.SCREEN):
			return
		# Keep playing stands where Next game does.
		if way == &"finger":
			await _click(page.pause.keep.get_global_rect().get_center())
		else:
			await _key(KEY_ENTER)
		eq(_party().paused, false, "%s keeps playing" % way)
		await _pictures(1)
		eq(_party().phase, Party.Phase.BOARD, "%s did not press Next game" % way)
		eq(_focus(), page.board.next, "focus back")


func test_nothing_behind_takes_a_press_or_the_focus_while_it_is_open() -> void:
	await _to_card()
	await _to_board()
	var corner := page.board.corner.get_global_rect().get_center()
	if not await _paused_by(1):
		return
	var turn := _party().turn
	await _click(corner)
	eq(_party().turn, turn, "a finger on the corner does nothing")
	for code: Key in [KEY_UP, KEY_UP, KEY_UP, KEY_UP, KEY_LEFT, KEY_RIGHT, KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_DOWN,
			KEY_TAB, KEY_TAB, KEY_TAB, KEY_TAB]:
		await _key(code)
		check(_focus() != null and page.pause.is_ancestor_of(_focus()), "focus left the Pause by %d" % code)
	eq(_party().turn, turn, "arrows ask nothing")


func test_it_asks_with_the_turn_it_shows() -> void:
	await _to_card()
	if not await _paused_by(Party.SCREEN):
		return
	# Going on and pausing again are two turns the page has not been shown.
	_party().go_on()
	_party().pause(Party.SCREEN)
	page.pause.skip.pressed.emit()
	eq(_party().phase, Party.Phase.CARD, "an old turn is refused")
	await _pictures(1)
	page.pause.skip.pressed.emit()
	eq(_party().phase, Party.Phase.BOARD, "the shown turn is taken")


func test_it_writes_only_what_changed_and_is_gone_while_the_game_runs() -> void:
	await _to_card()
	if not await _paused_by(1):
		return
	var writes := page.pause.writes
	await _pictures(10)
	eq(page.pause.writes, writes, "writes")
	var refreshes := page.pause.refreshes
	check(refreshes >= 10, "refreshed while open")
	page.pause.keep.pressed.emit()
	await _to_driving()
	eq(page.pause, null, "no Pause page")
	eq(page.find_children("*", "", true, false).filter(
		func(node: Node) -> bool: return node.get_script() == PausePage).size(), 0, "none left in the tree")


func test_with_nobody_here_keep_playing_pauses_again() -> void:
	await _to_card()
	await _to_phase(Party.Phase.GAME)
	_party().player(1).here = false
	await _pictures(1)
	if page.pause == null:
		check(false, "no Pause")
		return
	eq(page.pause.title.text, "Pause", "the party paused itself")
	page.pause.keep.pressed.emit()
	await _pictures(1)
	check(page.pause != null and _party().paused, "paused again")


func test_going_on_shows_3_2_1_large_over_the_race() -> void:
	await _to_card()
	await _to_driving()
	eq(_party().phase, Party.Phase.GAME, "game")
	check(not page.rally.count_chip.visible, "no count while driving")
	if not await _paused_by(Party.SCREEN):
		return
	check(not page.rally.count_chip.visible, "no count while paused")
	page.pause.keep.pressed.emit()
	for want: String in ["3", "2", "1"]:
		await _pictures(1)
		check(page.rally.count_chip.visible, "count shown")
		eq(page.rally.count_line.text, want, "number")
		# A fifth of the screen's height is large from across a room.
		var px := page.rally.count_line.get_theme_font_size("font_size")
		check(px >= 390 / 5, "large: %d px" % px)
		await _pictures(9)
	await _pictures(2)
	check(not page.rally.count_chip.visible, "gone when the race runs")


func test_it_reads_well_at_every_size() -> void:
	for screen: Array in SCREENS:
		await _to_card(screen)
		var size: Vector2i = screen[0]
		var area: Rect2 = screen[1]
		_party().player(1).name = LONG_NAME
		if not await _paused_by(1):
			return
		eq(page.pause.title.text, LONG_NAME + " paused", "who")
		_reads(size, area, [page.pause.face, page.pause.title, page.pause.skip, page.pause.end, page.pause.keep])
		page.pause.end.pressed.emit()
		await settle()
		_reads(size, area, [page.pause.title, page.pause.yes, page.pause.no])
		unmount()


func test_the_count_reads_well_at_every_size() -> void:
	for screen: Array in SCREENS:
		await _to_card(screen)
		await _to_driving()
		if not await _paused_by(Party.SCREEN):
			return
		page.pause.keep.pressed.emit()
		await _pictures(1)
		var size: Vector2i = screen[0]
		var found: Dictionary = Readability.check(page.rally.count_chip, Vector2(size))
		eq(found.faults, [] as Array[String], "count at %s" % [screen[0]])
		eq(found.seen, 1, "one number")
		var area: Rect2 = screen[1]
		check(area.encloses(page.rally.count_chip.get_global_rect()), "inside the safe area")
		var middle := Ink.box(page.rally.count_line).get_center()
		check(middle.distance_to(Vector2(size) / 2.0) <= 2.0, "the number's ink at %s of %s" % [middle, size])
		unmount()


func test_a_go_still_up_is_unseen_under_the_count_after_a_pause() -> void:
	await _to_card()
	await _pictures(65)  # 30 for the card and 30 for the race's count: "Go!" is up.
	eq(page.rally.hud.count_chip.label.text, "Go!", "the race's own word")
	if not await _paused_by(Party.SCREEN):
		return
	page.pause.keep.pressed.emit()
	await _pictures(1)
	eq(page.rally.hud.count_chip.modulate.a, 0.0, "unseen under the other")
	await _pictures(35)
	eq(page.rally.hud.count_chip.modulate.a, 1.0, "seen again")


func test_the_covered_card_is_not_redrawn_and_is_up_to_date_when_it_closes() -> void:
	await _to_card()
	if not await _paused_by(Party.SCREEN):
		return
	_party().length = 7
	eq(await _redraws(page.card), 0, "redraws while covered")
	eq(_lines(page.card, "Game 1 of 7"), 0, "held while covered")
	page.pause.keep.pressed.emit()
	eq(_lines(page.card, "Game 1 of 7"), 1, "shown when Pause closes")


func test_the_covered_race_is_not_redrawn_and_counts_back_in_when_it_closes() -> void:
	await _to_card()
	await _to_driving()
	if not await _paused_by(Party.SCREEN):
		return
	eq(await _redraws(page.rally), 0, "redraws while covered")
	page.pause.keep.pressed.emit()
	# The 3-2-1 lasts 3 s, so it starts at "3", with no picture in between.
	eq(page.rally.count_line.text, "3", "shown when Pause closes")


func test_the_covered_results_are_not_redrawn_and_are_up_to_date_when_it_closes() -> void:
	await _to_card()
	await _to_phase(Party.Phase.RESULTS)
	if not await _paused_by(Party.SCREEN):
		return
	_party().player(1).name = "Mia"
	eq(await _redraws(page.results_page), 0, "redraws while covered")
	eq(_lines(page.results_page, "Mia"), 0, "held while covered")
	page.pause.keep.pressed.emit()
	eq(_lines(page.results_page, "Mia"), 1, "shown when Pause closes")


func test_the_covered_board_is_not_redrawn_and_is_up_to_date_when_it_closes() -> void:
	await _to_card()
	await _to_board()
	if not await _paused_by(Party.SCREEN):
		return
	_party().player(1).name = "Mia"
	eq(await _redraws(page.board), 0, "redraws while covered")
	eq(_lines(page.board, "Mia"), 0, "held while covered")
	page.pause.keep.pressed.emit()
	eq(_lines(page.board, "Mia"), 1, "shown when Pause closes")


## How often anything on `under` is drawn anew over the covered pictures, each given its frame.
func _redraws(under: Control) -> int:
	var count: Array[int] = [0]
	var items: Array[Node] = under.find_children("*", "CanvasItem", true, false)
	items.append(under)
	for item: CanvasItem in items:
		item.draw.connect(func() -> void: count[0] += 1)
	for i in COVERED_PICTURES:
		page.host.picture(FRAME_MS)
		await tree.process_frame
	return count[0]


func _lines(under: Control, words: String) -> int:
	return under.find_children("*", "Label", true, false).filter(
		func(line: Label) -> bool: return line.text == words).size()


## The Pause's readability, and its parts one under the other inside the card and the safe area.
func _reads(size: Vector2i, area: Rect2, parts: Array) -> void:
	var found: Dictionary = Readability.check(page.pause, Vector2(size))
	eq(found.faults, [] as Array[String], "readable at %s" % size)
	var card := page.pause.card.get_global_rect()
	check(area.grow(0.5).encloses(card), "card %s in the safe area at %s" % [card, size])
	var under := card.position.y
	for part: Control in parts:
		var rect := part.get_global_rect()
		check(card.grow(0.5).encloses(rect), "%s %s in the card %s at %s" % [part.name, rect, card, size])
		check(rect.position.y >= under - 0.5, "%s overlaps what is above at %s" % [part.name, size])
		under = rect.end.y


func _ask_next() -> void:
	check(page.host.party_host.ask(Asks.What.NEXT, _party().turn), "next")
