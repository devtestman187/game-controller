## The pages of a party with phones that plays a Shape Race: in each phase the big screen and every phone show their
## page and no other, Pause in the sides' phase, "One team", a place for the game on the big screen, and what of it is
## read ahead.
extends "res://tests/shape_pages_case.gd"

const CodeAhead := preload("res://scripts/code_ahead.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")

const ShapePage := preload("res://scripts/party/screens/shape_page.gd")
const SHAPE_PAGE := "res://scripts/party/screens/shape_page.gd"


func test_every_page_in_its_phase_with_2_phones() -> void:
	await _whole_party(2)


func test_every_page_in_its_phase_with_3_phones() -> void:
	await _whole_party(3)


func test_every_page_in_its_phase_with_4_phones() -> void:
	await _whole_party(4)


func test_pause_in_the_sides_phase_offers_skip_and_brings_the_same_page_back() -> void:
	await _to_teams(3)
	var sides := party().sides.duplicate()
	page.go_back()
	go()
	check(party().paused, "Back asked for Pause")
	eq(big_up(), ["teams"] as Array[String], "the page stays under Pause")
	check(page.pause != null and page.pause.skip.visible, "Skip game on the big screen")
	for i in 3:
		eq(phone_up(i), ["pause"] as Array[String], "phone %d" % i)
	check(phones[0].pages.pause.skip.visible, "Skip game on the leader's phone")
	page.pause.keep.pressed.emit()
	go()
	shows(["teams"], ["teams"], "after Go on")
	eq(party().sides, sides, "the same sides")


func test_the_big_screens_start_goes_on_without_the_phones() -> void:
	await _to_teams(2)
	var start := child("TeamsPage").find_child("Start", true, false) as Button
	go(FRESH_PICTURES)
	start.pressed.emit()
	go()
	eq(party().phase, Party.Phase.CARD, "on to the card")
	shows(["card"], ["card"], "after Start")


func test_one_team_has_no_page_to_pick_a_side() -> void:
	SetupFile.new().set_one_team(true)
	await _to_board(2)
	screen(Asks.What.NEXT)
	eq(party().phase, Party.Phase.CARD, "straight to the card")
	shows(["card"], ["card"], "with one team")
	SetupFile.new().set_one_team(false)


func test_a_phone_that_comes_back_while_sides_are_picked_gets_the_page() -> void:
	await _to_teams(3)
	phones[2].player.client.close()
	go()
	link(phones[2])
	go()
	shows(["teams"], ["teams"], "back")


func test_a_phone_that_comes_back_in_the_game_gets_its_hand() -> void:
	await _to_teams(2)
	all_ready()
	to_match()
	phones[1].player.client.close()
	go()
	link(phones[1])
	go()
	shows(["shape"], ["game", "hand"], "back in the game")


func test_the_hand_holds_nothing_after_pause_or_the_games_end() -> void:
	await _to_teams(2)
	all_ready()
	to_match()
	var pad := phones[1].pages.shape.pad
	for leave: Callable in [func() -> void: tap(0, "pause"), match_to_results]:
		pad.keys.take(_key(KEY_RIGHT))
		pad.touch.take(_finger(pad.idle_at))
		check(pad.touch.stick_held(), "a finger on the stick")
		leave.call()
		check(not pad.touch.stick_held(), "no finger is remembered")
		eq(phones[1].pages.shape.is_visible_in_tree(), false, "the hand is away")
		if party().paused:
			tap(0, "go_on")
			shows(["shape"], ["game", "hand"], "after Go on")


func test_the_shape_race_has_its_place_on_the_big_screen() -> void:
	await _to_teams(2)
	all_ready()
	to_match()
	var place := child("ShapePlace")
	check(place != null, "a place for the game")
	if place == null:
		return
	for offered: String in ["show_host", "lay_out"]:
		check(place.has_method(offered), "offers " + offered)
	check(place.has_signal("pause"), "offers pause")
	eq(place.get("covered"), false, "not covered")
	page.go_back()
	go()
	check(party().paused, "Back asked for Pause")
	eq(place.get("covered"), true, "covered under Pause")


func test_the_games_page_is_built_before_it_opens_and_shows_the_match() -> void:
	await _to_teams(2)
	check(page._game.shapes.ahead != null, "building while sides are picked")
	all_ready()
	pictures_to(Party.Phase.GAME)
	var place := child("ShapePlace") as ShapePage
	check(place != null, "the page that draws the game")
	if place == null:
		return
	check(place.ahead.built(), "built as it opened")
	eq(page._game.shapes.ahead, null, "handed over")
	to_match()
	go()
	check(place.ready_for_match(), "the match is on the screen")
	page.go_back()
	go()
	eq(place.covered, true, "covered")
	tap(0, "go_on")
	eq(place.covered, false, "and back")
	match_to_results()
	check(place.is_visible_in_tree(), "under the results")


## No host gets here today: the game is taken away by hand, as a kind in the table without one would be.
func test_a_shape_race_the_host_has_no_game_for_is_passed_over() -> void:
	await _to_teams(2)
	all_ready()
	go()
	eq([party().phase, party().games_played], [Party.Phase.CARD, 1], "on its card")
	var games := page.host.party_host._games
	games.shape.drop_ahead()
	games._games.erase(Result.Game.SHAPE_RACE)
	games.shape = null
	pictures_to(Party.Phase.BOARD)
	eq(party().games_played, 2, "the next game's turn")
	shows(["board"], ["board"], "the party goes on")


func test_what_was_built_ahead_goes_with_a_party_that_ends_before_the_game() -> void:
	await _to_teams(2)
	go(40)
	var built := page._game.shapes.ahead
	check(built != null and built.view != null, "something was built")
	if built == null:
		return
	screen(Asks.What.END)
	eq(page._game.shapes.ahead, null, "let go")
	eq(built.view, null, "and freed")


func test_ten_parties_leave_no_node_behind() -> void:
	await open_party(2)
	var nodes := 0
	var orphans := 0.0
	for i in 11:
		_short_party()
		await tree.process_frame
		# The first party makes what is kept for the run.
		if i == 0:
			nodes = page.get_child_count()
			orphans = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	eq(page.get_child_count(), nodes, "the shell's pages")
	eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), orphans, "orphan nodes")


func test_the_card_takes_its_name_and_picture_from_the_table() -> void:
	var card := CardPage.new()
	await mount(card, BIG)
	for case: Array in [[Result.Game.SHAPE_RACE, "Shape Race", true], [Result.Game.RALLY, "Rally", false]]:
		card.show_kind(case[0])
		eq((card.find_child("Kind", false, false) as Label).text, case[1], "name")
		eq((card.find_child("Pieces", false, false) as Control).visible, case[2], "pieces")


## 1280 x 720 is the least screen for two boards; on 800 x 480 the host offers the Rally alone.
func test_more_has_the_shape_rows_only_where_the_host_can_run_it() -> void:
	for case: Array in [[BIG, true], [Vector2i(800, 480), false]]:
		await open_party(2, case[0])
		page.lobby.start_chosen.emit(party().turn)
		page.setup.more_chosen.emit()
		for named: String in ["Row_games", "Row_puzzles", "Row_time", "OneTeam"]:
			var row := page.more.find_child(named, true, false) as Control
			check(row != null, "there is a " + named)
			eq(row != null and row.visible, case[1], "%s on %s" % [named, case[0]])
		unmount()


## A third kind, with no places: it is called by its own name and shows the pieces, not as a Rally or a Shape Race.
func test_a_made_up_kind_has_its_own_card() -> void:
	var made := Kinds.Kind.new()
	made.id = 7
	made.title = "Towers"
	Kinds.table.append(made)
	var card := CardPage.new()
	await mount(card, BIG)
	card.show_kind(made.id)
	eq((card.find_child("Kind", false, false) as Label).text, "Towers", "name")
	eq((card.find_child("Pieces", false, false) as Control).visible, true, "pieces")
	Kinds.table.erase(made)


## The pages a party opens for the first time come with code that the title or the loading screen has read.
func test_no_page_of_a_party_is_read_when_it_first_opens() -> void:
	var seen: Dictionary[String, bool] = {}
	for path in CodeAhead.PAGES:
		_walk(path, seen)
	for named: String in ["teams_page", "team_board", "team_head", "phone_teams", "phone_shape", "shape_page"]:
		check(seen.has("res://scripts/party/screens/%s.gd" % named), "read ahead: " + named)
	check(CodeAhead.PAGES.has(SHAPE_PAGE), "the game's page is on the list")


# A preload is read with the script that names it; a script's dependencies do not list it.
func _walk(path: String, seen: Dictionary[String, bool]) -> void:
	if seen.has(path):
		return
	seen[path] = true
	for dependency in ResourceLoader.get_dependencies(path):
		_walk(dependency.get_slice("::", dependency.get_slice_count("::") - 1), seen)
	if path.get_extension() == "gd":
		var preloads := RegEx.create_from_string("(?m)^[^#\\n]*\\bpreload\\(\"(res://[^\"]+)\"\\)")
		for found: RegExMatch in preloads.search_all(FileAccess.get_file_as_string(path)):
			_walk(found.get_string(1), seen)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event


func _finger(at: Vector2) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = true
	return event


# Lobby, the goal, a game skipped on the board, the sides' page, its card, then ended and back to the lobby.
func _short_party() -> void:
	start_party()
	go(GOAL_PICTURES)
	screen(Asks.What.NEXT)
	screen(Asks.What.SKIP)
	screen(Asks.What.NEXT)
	eq(party().phase, Party.Phase.TEAMS, "sides")
	screen(Asks.What.END)
	screen(Asks.What.FRESH)
	eq(party().phase, Party.Phase.LOBBY, "the lobby again")


# The first game played, at the board before the Shape Race.
func _to_board(count: int) -> void:
	await open_party(count)
	start_party()
	go(GOAL_PICTURES)
	screen(Asks.What.NEXT)
	rally_to_results()
	go(FRESH_PICTURES)
	screen(Asks.What.NEXT)
	pictures_to(Party.Phase.BOARD)


func _to_teams(count: int) -> void:
	await _to_board(count)
	go(FRESH_PICTURES)
	screen(Asks.What.NEXT)
	eq(party().phase, Party.Phase.TEAMS, "sides are picked")


func _whole_party(count: int) -> void:
	await open_party(count)
	shows(["lobby"], ["lobby"], "at the start")
	start_party()
	shows(["goal"], ["goal"], "at the goal")
	go(GOAL_PICTURES)
	screen(Asks.What.NEXT)
	shows(["card"], ["card"], "at the Rally's card")
	pictures_to(Party.Phase.GAME)
	shows(["rally"], ["game"], "in the Rally")
	rally_to_results()
	shows(["rally", "results"], ["results"], "at the Rally's results")
	_past_results(Party.Phase.BOARD)
	screen(Asks.What.NEXT)
	shows(["teams"], ["teams"], "picking sides")
	all_ready()
	shows(["card"], ["card"], "at the Shape Race's card")
	to_match()
	shows(["shape"], ["game", "hand"], "in the Shape Race")
	match_to_results()
	shows(["shape", "results"], ["results"], "at its results")
	_past_results(Party.Phase.BOARD)
	screen(Asks.What.NEXT)
	shows(["card"], ["card"], "at the last card, no sides")
	rally_to_results()
	_past_results(Party.Phase.END)


func _past_results(to: Party.Phase) -> void:
	go(FRESH_PICTURES)
	screen(Asks.What.NEXT)
	shows(["reward"], ["reward"], "in the moment")
	pictures_to(to)
	var named := "board" if to == Party.Phase.BOARD else "end"
	shows([named], [named], "after the moment")
	go(FRESH_PICTURES)
