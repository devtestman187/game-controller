## The big screen's points between games and its end page: what they say, who is where on the board, that they ask with
## the turn they show, that no press carries over to them, and that a child can read them. The end's champions are in
## test_party_end_town.gd.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const TownState := preload("res://tests/town_state.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const FRAME_MS := 100
const FADE_LIMIT_S := 1.0
## The crown sits at 1.8 s.
const CROWNED_S := 2.0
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


## To the card of a five-game party with `players` in, under a host that only steps when a test says so.
func _to_card(players: int, screen: Array = SCREENS[1], kind := Page.Kind.BIG) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_board_end.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = screen[1]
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
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(_party())
	page.host.picture(FRAME_MS)
	await settle()


## The first game is skipped, so no race has to run. False, and a failed check, when there is no board.
func _to_board(players: int, screen: Array = SCREENS[1], kind := Page.Kind.BIG) -> bool:
	await _to_card(players, screen, kind)
	_party().skip()
	await _picture()
	check(page.board != null, "a board page is there")
	if page.board == null:
		return false
	page.board.pause.connect(func() -> void: _pauses += 1)
	return true


## Points by player number, then the party ends. False, and a failed check, when there is no end page.
func _to_end(points: Array[int], screen: Array = SCREENS[1]) -> bool:
	await _to_card(points.size(), screen)
	_give(points)
	_party().end_party()
	await _picture()
	check(page.ending != null, "an end page is there")
	return page.ending != null


func _give(points: Array[int]) -> void:
	for i in points.size():
		_party().player(i + 1).points = points[i]


func _party() -> Party:
	return page.host.party_host.party


func _picture() -> void:
	page.host.picture(FRAME_MS)
	await settle()


func _click(at: Vector2, downs: Array = [true, false]) -> void:
	# A release alone is for a press begun before.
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


func _key(key: Key, downs: Array = [true, false]) -> void:
	if downs[0]:
		past_fresh(page)
	for down: bool in downs:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _focus() -> Control:
	return page.get_viewport().gui_get_focus_owner()


## The words a named node shows; "" when it is not shown.
func _words(on: Control, node_name: String) -> String:
	var node := on.find_child(node_name, true, false) as Control
	if node == null or not node.is_visible_in_tree():
		return ""
	return node.get("text")


## What the writings on the houses' foundations say, by seat.
func _written(part: String) -> Array[String]:
	TownState.run(page.town.view)
	var out: Array[String] = []
	for i in 4:
		var writing := page.town.view.writing_of(i)
		if writing != null and writing.visible:
			out.append(writing.get_node(part).get("text"))
	return out


## A made-up third kind, past the real ones: the line takes its name from the table, so it is not called a Rally.
func test_the_board_names_the_next_game_as_the_table_of_kinds_does() -> void:
	var balloons := Kinds.Kind.new()
	balloons.id = 2
	balloons.title = "Balloons"
	Kinds.table.append(balloons)
	if await _to_board(1):
		_party().kinds = [balloons.id] as Array[int]
		# Another count of games played, so that the page sees a change.
		_party().games_played = 2
		await _picture()
		eq(_words(page.board, "Next"), "Next: Balloons", "what comes next")
	Kinds.table.erase(balloons)


func test_the_board_shows_points_on_the_lots_the_next_game_and_next_game_button() -> void:
	if not await _to_board(4):
		return
	_give([2, 5, 5, 0])
	await _picture()
	eq(_words(page.board, "Next"), "Next: Rally", "what comes next")
	# The lots stand in seat order, whoever leads.
	eq(_written("Name"), ["Abe", "Bo", "Cal", "Dee"] as Array[String], "order")
	eq(_written("Count"), ["2", "5", "5", "0"] as Array[String], "points")
	var next := page.board.next
	eq(next.text, "Next game", "button")
	var want := Parts.flat_rect(SCREENS[1][1])
	check(next.get_global_rect().is_equal_approx(want), "place: got %s, want %s" % [next.get_global_rect(), want])
	eq(_focus(), next, "focus")
	await _key(KEY_UP)
	await _key(KEY_RIGHT)
	eq(_focus(), next, "focus stays")
	check(not page.lobby.is_visible_in_tree(), "lobby hidden")


func test_the_board_writes_only_what_changed_and_is_not_refreshed_hidden() -> void:
	if not await _to_board(2):
		return
	TownState.run(page.town.view)
	var writes := page.board.writes
	var signs: int = page.town.view.signs.writes
	await _picture()
	eq([page.board.writes, page.town.view.signs.writes], [writes, signs], "nothing written again")
	_party().player(1).points = 4
	await _picture()
	TownState.run(page.town.view)
	check(page.town.view.signs.writes > signs, "new points are written")
	page.board.visible = false
	var refreshes := page.board.refreshes
	await _picture()
	eq(page.board.refreshes, refreshes, "hidden")


func test_before_the_last_game_the_board_says_two_floors() -> void:
	if not await _to_board(1):
		return
	# Four of five games played: the next one is the last. The card after the board names the game.
	_party().games_played = 4
	await _picture()
	eq(_words(page.board, "Next"), "Last game! Golden floor!", "warned in the title's place")
	check(page.board.find_child("Last", true, false) == null, "one line")


func test_pause_on_the_board_is_a_fingers_button_and_back() -> void:
	if not await _to_board(1):
		return
	eq(page.board.corner.text, "Pause", "words")
	check(page.board.corner.visible, "shown to a finger")
	eq(page.board.corner.focus_mode, Control.FOCUS_NONE, "no key reaches it")
	await _click(page.board.corner.get_global_rect().get_center())
	eq(_pauses, 1, "a finger")
	# Out of the Pause that opened, so that Back asks again.
	check(page.go_back(), "Back keeps playing")
	check(page.go_back(), "Back is used")
	eq(_pauses, 2, "Back asks for pause")
	check(page.host != null and page.board != null, "still on the board")
	unmount()
	if await _to_board(1, SCREENS[3], Page.Kind.TV):
		check(not page.board.corner.visible, "a TV has no finger")


func test_next_game_on_the_board_asks_with_the_turn_it_shows() -> void:
	if not await _to_board(1):
		return
	_party().pause(Party.SCREEN)
	_party().go_on()
	await _click(page.board.next.get_global_rect().get_center())
	eq(_party().phase, Party.Phase.BOARD, "an old turn is refused")
	await _picture()
	await _key(KEY_ENTER)
	eq(_party().phase, Party.Phase.CARD, "the shown turn is taken")
	eq(page.board, null, "board gone")


func test_the_press_that_left_the_results_presses_nothing_in_the_moment() -> void:
	await _to_card(1)
	# The card lasts 3 s: 31 pictures of 100 ms are past it.
	for i in 31:
		page.host.picture(FRAME_MS)
	var result := Result.new()
	result.places = [1, 0, 0, 0] as Array[int]
	check(_party().game_done(result), "the game is done")
	await _picture()
	await _key(KEY_ENTER)
	eq(_party().phase, Party.Phase.REWARD, "one press, one step")
	check(page.reward != null and _focus() == page.reward.go_on, "the moment waits")


func test_the_end_names_the_one_champion_and_writes_only_what_changed() -> void:
	if not await _to_end([2, 7, 3]):
		return
	eq(_words(page.ending, "Title"), "", "no words before the crown sits")
	page.ending.advance(CROWNED_S)
	eq(_words(page.ending, "Title"), "Bo wins the party!", "champion")
	eq(page.ending.again.text, "Play again", "main")
	eq(page.ending.new_party.text, "New party", "second")
	var writes := page.ending.writes
	await _picture()
	eq(page.ending.writes, writes, "nothing written again")
	page.ending.visible = false
	var refreshes := page.ending.refreshes
	await _picture()
	eq(page.ending.refreshes, refreshes, "hidden")


func test_focus_is_on_play_again_and_reaches_new_party_only_by_an_arrow() -> void:
	if not await _to_end([1, 0]):
		return
	var again := page.ending.again
	var want := Parts.flat_rect(SCREENS[1][1])
	check(again.get_global_rect().is_equal_approx(want), "place: got %s, want %s" % [again.get_global_rect(), want])
	eq(_focus(), again, "focus")
	await _picture()
	eq(_focus(), again, "stays")
	await _key(KEY_LEFT)
	await _key(KEY_DOWN)
	eq(_focus(), again, "other edges stop")
	await _key(KEY_UP)
	eq(_focus(), page.ending.new_party, "up")
	await _key(KEY_DOWN)
	eq(_focus(), again, "down")


func test_play_again_starts_a_new_party_of_games() -> void:
	if not await _to_end([4, 1]):
		return
	await _key(KEY_ENTER)
	eq(_party().phase, Party.Phase.GOAL, "the goal again")
	eq(_party().player(1).points, 0, "points from 0")
	eq(page.ending, null, "end gone")


func test_new_party_leads_to_the_lobby_and_asks_with_the_turn_shown() -> void:
	if not await _to_end([4, 1]):
		return
	_party().pause(Party.SCREEN)
	_party().go_on()
	await _click(page.ending.new_party.get_global_rect().get_center())
	eq(_party().phase, Party.Phase.END, "an old turn is refused")
	await _picture()
	await _click(page.ending.new_party.get_global_rect().get_center())
	eq(_party().phase, Party.Phase.LOBBY, "lobby")
	eq(page.ending, null, "end gone")
	check(page.lobby.is_visible_in_tree(), "lobby shown")
	eq(_focus(), page.lobby.find_child("Start", true, false), "on its Start")


func test_a_press_begun_before_the_end_presses_nothing_there() -> void:
	await _to_card(1)
	await _key(KEY_ENTER, [true])
	await _click(Parts.flat_rect(SCREENS[1][1]).get_center(), [true])
	_party().end_party()
	await _picture()
	check(page.ending != null, "an end page is there")
	if page.ending == null:
		return
	await _key(KEY_ENTER, [false])
	await _click(page.ending.again.get_global_rect().get_center(), [false])
	eq(_party().phase, Party.Phase.END, "still the end")


func test_the_board_reads_at_four_screens() -> void:
	for screen: Array in SCREENS:
		for players: int in [1, 4]:
			if await _to_board(players, screen):
				_fill(players)
				for games: int in [1, 4]:
					_party().games_played = games
					await _picture()
					TownState.run(page.town.view)
					# Longer than the town's fade in, so that the writings are read as they stay.
					await tree.create_timer(FADE_LIMIT_S).timeout
					_check_reads(screen, "board %s, %d players, %d played" % [screen[0], players, games])
			unmount()


func test_the_end_reads_at_four_screens() -> void:
	for screen: Array in SCREENS:
		for points: Array[int] in [[999] as Array[int], [999, 1, 1, 1] as Array[int], [999, 999, 999, 999] as Array[int]]:
			if await _to_end(points, screen):
				_fill(points.size())
				await _picture()
				TownState.run(page.town.view)
				# Longer than the lawn's fade, so that the town is what is read.
				await tree.create_timer(FADE_LIMIT_S).timeout
				_check_reads(screen, "end %s with %s" % [screen[0], points])
			unmount()


## The longest names; points of three digits are given by the caller or here on the board.
func _fill(players: int) -> void:
	for i in players:
		_party().player(i + 1).name = "W".repeat(10)
		if _party().phase == Party.Phase.BOARD:
			_party().player(i + 1).points = 999


## The whole shell, for the paper under the page.
func _check_reads(screen: Array, at: String) -> void:
	var got := Readability.check(page, Vector2(screen[0]))
	eq(got.faults, [] as Array[String], "readable: " + at)
	check(got.seen >= 3, "its words were looked at: " + at)
	var safe: Rect2 = screen[1]
	var rects: Array[Rect2] = []
	for node: Node in page.find_children("*", "Control", true, false):
		var c := node as Control
		if not c.is_visible_in_tree() or not (c is Label or c is Button or c is TextureRect):
			continue
		var rect := c.get_global_rect()
		check(safe.grow(0.5).encloses(rect), "%s inside the safe area: %s %s" % [c.name, at, rect])
		for other in rects:
			check(not rect.grow(-0.5).intersects(other), "%s overlaps %s: %s %s" % [c.name, other, at, rect])
		rects.append(rect)
