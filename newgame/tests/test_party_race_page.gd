## The party's race on the big screen: the shell puts it in place of the pages in the game, it moves with each picture
## and stands while the party waits, no page is refreshed under it, and its one button is a finger's "Pause".
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const FRAME_MS := 100
## The card lasts 3 s and the race's start count 3 s: 80 pictures of 100 ms are past both.
const DRIVING_PICTURES := 80
## Far past the end of a one-lap race.
const MOST_PICTURES := 1000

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


## The shell with its lobby open, one player in, and a host that only steps when a test says so.
func _lobby(screen: Array = SCREENS[1], kind := Page.Kind.BIG, finger := true) -> Page:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_race_page.json")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = screen[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return finger
	_pauses = 0
	await mount(page, screen[0])
	if kind != Page.Kind.TV:
		page.title.main.pressed.emit()
	page.host.set_process(false)
	page.host.party_host.party.join(1, 1)
	page.host.party_host.options.laps = 1
	page.host.party_host.options.car_speed = 5.0
	page.lobby.refresh()
	await settle()
	return page


## Through the lobby's and setup's Start to the game. False, and a failed check, when no race page is there.
func _to_game() -> bool:
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	return await _to_phase(Party.Phase.GAME)


func _to_phase(phase: Party.Phase) -> bool:
	for i in MOST_PICTURES:
		if _party().phase == phase:
			break
		page.host.picture(FRAME_MS)
	await settle()
	eq(_party().phase, phase, "phase")
	check(page.rally != null, "a race page is there")
	if page.rally != null and not page.rally.pause.is_connected(_count_pause):
		page.rally.pause.connect(_count_pause)
	return page.rally != null


func _count_pause() -> void:
	_pauses += 1


func _party() -> Party:
	return page.host.party_host.party


func _ask(what: Asks.What) -> void:
	check(page.host.party_host.ask(what, _party().turn), "asked")


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)


func _places() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for car: Node3D in page.rally.view.cars.values():
		out.append(car.position)
	return out


func _count(type: Script) -> int:
	return page.find_children("*", "", true, false).filter(
		func(node: Node) -> bool: return node.get_script() == type).size()


func _click(at: Vector2, downs: Array = [true, false]) -> void:
	for down: bool in downs:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func test_the_race_stands_in_place_of_the_pages_with_one_view_and_one_hud() -> void:
	await _lobby()
	if not await _to_game():
		return
	check(page.rally.is_visible_in_tree(), "race shown")
	check(not page.lobby.is_visible_in_tree(), "lobby hidden")
	eq(page.setup, null, "setup closed")
	check(not (page.get_node("Paper") as Control).visible, "no paper over the 3D picture")
	eq(_count(PartyView), 1, "views")
	eq(_count(Hud), 1, "huds")


func test_no_party_page_is_refreshed_while_the_race_runs() -> void:
	await _lobby()
	if not await _to_game():
		return
	var title_before := page.title.refreshes
	var lobby_before := page.lobby.refreshes
	var writes_before := page.lobby.writes
	_pictures(DRIVING_PICTURES)
	eq(page.title.refreshes, title_before, "title refreshes")
	eq(page.lobby.refreshes, lobby_before, "lobby refreshes")
	eq(page.lobby.writes, writes_before, "lobby writes")
	## Setup, More, the board and the end close with queue_free, so none of them is on the screen to refresh or write.
	eq(page.setup, null, "setup is closed")
	eq(page.more, null, "More is closed")
	eq(page.board, null, "board is closed")
	eq(page.ending, null, "end is closed")


func test_the_picture_moves_and_stands_still_while_paused_and_counting_back_in() -> void:
	await _lobby()
	if not await _to_game():
		return
	_pictures(DRIVING_PICTURES - 40)
	var before := _places()
	_pictures(5)
	check(_places() != before, "the cars move")
	_ask(Asks.What.PAUSE)
	_pictures(1)
	var held := _places()
	var moods := page.rally.view.car_boxes.duplicate()
	_pictures(10)
	eq(_places(), held, "still while paused")
	eq(page.rally.view.car_boxes, moods, "nothing drawn anew")
	_ask(Asks.What.GO_ON)
	# 3 s of count: 20 pictures of 100 ms are inside it, 15 more past it.
	_pictures(20)
	eq(_places(), held, "still in the count")
	_pictures(15)
	check(_places() != held, "moving again")


func test_the_corner_button_is_a_fingers_pause_and_no_key_presses_it() -> void:
	await _lobby()
	if not await _to_game():
		return
	var corner := page.rally.corner
	eq(corner.text, "Pause", "words")
	check(corner.visible, "shown to a finger")
	check(page.get_viewport().gui_get_focus_owner() == null, "nothing holds the focus")
	for code: Key in [KEY_ENTER, KEY_SPACE]:
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = code
			e.pressed = down
			page.get_viewport().push_input(e)
	await settle()
	eq(_pauses, 0, "no key")
	await _click(corner.get_global_rect().get_center())
	eq(_pauses, 1, "a finger")
	eq(_party().phase, Party.Phase.GAME, "the party goes on")


func test_a_press_begun_before_the_race_presses_nothing_there() -> void:
	await _lobby()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(page.host.party_host.party)
	page.host.picture(100)
	await settle()
	check(page.card != null and page.card.corner.visible, "the card's Pause is up")
	if page.card == null:
		return
	var at := page.card.corner.get_global_rect().get_center()
	await _click(at, [true])
	if not await _to_phase(Party.Phase.GAME):
		return
	# The finger lifts where it went down, where the card's button was.
	await _click(at, [false])
	eq(_pauses, 0, "presses")
	check(not _party().paused, "the card's button is gone with its card")


func test_back_in_the_race_asks_for_pause_and_leaves_nothing() -> void:
	await _lobby()
	if not await _to_game():
		return
	check(page.go_back(), "the press is used")
	eq(_pauses, 1, "pause asked for")
	check(page.host != null and page.rally != null, "still hosting the race")


func test_a_tv_and_a_screen_without_touch_show_no_corner_button() -> void:
	for spec: Array in [[Page.Kind.TV, true], [Page.Kind.BIG, false]]:
		await _lobby(SCREENS[1], spec[0], spec[1])
		if await _to_game():
			check(not page.rally.corner.visible, "no corner button on %s" % [spec])
		unmount()


func test_the_finished_race_stays_without_a_places_card_until_the_row() -> void:
	await _lobby()
	if not await _to_game():
		return
	if not await _to_phase(Party.Phase.RESULTS):
		return
	check(not page.rally.hud.card.visible, "no places card")
	check(page.rally.hud.ranking.visible, "the ranking stays")
	check(not page.rally.hud.count_chip.visible and not page.rally.hud.call_chip.visible, "no count, no clock")
	var held := _places()
	_pictures(10)
	eq(_places(), held, "stands under the results")
	_ask(Asks.What.NEXT)
	_pictures(1)
	await settle()
	eq(_party().phase, Party.Phase.REWARD, "the moment")
	eq([page.rally, _count(PartyView)], [null, 0], "race gone from the moment on")
	# The moment's 8 s.
	_party().step(8000)
	_pictures(1)
	await settle()
	eq(_party().phase, Party.Phase.BOARD, "board")
	eq(page.rally, null, "race gone")
	eq(_count(PartyView), 0, "no view left")
	check(page.board != null and not page.lobby.is_visible_in_tree(), "the board in its place")
	# The board is the town, so the paper stays out of its way.
	check(page.board.shows_town and not (page.get_node("Paper") as Control).visible, "the town in the race's place")


func test_the_picture_choices_hold_in_the_race_only() -> void:
	await _lobby()
	var view := page.get_viewport()
	var before := view.msaa_3d
	view.msaa_3d = Viewport.MSAA_DISABLED
	if not await _to_game():
		view.msaa_3d = before
		return
	# The default choice is 2x edge smoothing (graphics.gd DEFAULTS).
	eq(view.msaa_3d, Viewport.MSAA_2X, "applied")
	page.get_parent().remove_child(page)
	eq(view.msaa_3d, Viewport.MSAA_DISABLED, "restored on leaving")
	view.add_child(page)


func test_the_corner_button_reads_and_covers_nothing_at_four_screens() -> void:
	for screen: Array in SCREENS:
		await _lobby(screen)
		if not await _to_game():
			unmount()
			continue
		_pictures(DRIVING_PICTURES - 40)
		await settle()
		var at := str(screen[0])
		# The button's own walk: the race's flat parts paint their own cards, which the walk cannot see.
		var got := Readability.check(page.rally.corner, Vector2(screen[0]))
		eq(got.faults, [] as Array[String], "readable at " + at)
		eq(got.seen, 1, "the button's words were looked at, at " + at)
		var corner := page.rally.corner.get_global_rect()
		var safe: Rect2 = screen[1]
		check(safe.grow(0.5).encloses(corner), "inside the safe area at %s: %s" % [at, corner])
		var rows := page.rally.hud.ranking.covered()
		check(rows.has_area() and not rows.intersects(corner), "clear of the ranking at %s" % at)
		for chip: Control in [page.rally.hud.count_chip, page.rally.hud.call_chip]:
			check(not chip.visible or not chip.get_global_rect().intersects(corner), "clear of a chip at " + at)
		unmount()


func test_the_word_sits_inside_the_corner_button_with_space_on_both_sides() -> void:
	for screen: Array in SCREENS:
		await _lobby(screen)
		if not await _to_game():
			unmount()
			continue
		var button := page.rally.corner
		var px := button.get_theme_font_size("font_size")
		var word := button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var frame := (button.get_theme_stylebox("normal") as StyleBoxFlat).border_width_left
		# Clear space on each side, inside the frame: at least a quarter of the text size.
		var need := word + 2.0 * (frame + px / 4.0)
		check(button.size.x >= need, "at %s: the button is %.1f wide, the word needs %.1f" % [screen[0], button.size.x, need])
		unmount()
