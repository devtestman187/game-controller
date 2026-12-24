## Shape Race in "Play here": the two games take turns, the Puzzles and Puzzle time choices act on the next one, Pause
## stops it, and its own ending comes before the party's results.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const Puzzles := preload("res://scripts/party/party_puzzles.gd")
const CardArt := preload("res://scripts/party/screens/card_art.gd")

const SAVE := "res://build/probe/alone_shape.json"
const NAME := "res://build/probe/alone_shape_name.json"
const CHOICES := "res://build/probe/alone_shape_setup.json"
const SCREEN := Vector2i(844, 390)
const FRAME_MS := 100
## One picture of the Shape Race, within the round's longest step.
const FRAME_S := 0.05
## 3 s of card and 3 s of count, with room.
const MOST_PICTURES := 200

var page: Page
var _save := ""
var _name := ""
var _choices := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_save_path = _save
		NameFile.default_path = _name
		SetupFile.default_path = _choices
		page = null


## A phone's title with no choices kept, as a new player's.
func _title(forget := true) -> void:
	_save = HostPage.default_save_path
	_name = NameFile.default_path
	_choices = SetupFile.default_path
	HostPage.default_save_path = SAVE
	NameFile.default_path = NAME
	SetupFile.default_path = CHOICES
	if forget:
		DirAccess.remove_absolute(CHOICES)
	NameFile.new().keep("Mia")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = Rect2(Vector2.ZERO, SCREEN)
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	page.race_file = FakeRaceFile.new()
	await mount(page, SCREEN)


func _press(on: Control, node_name: String) -> void:
	var button := on.find_child(node_name, true, false) as Button if on != null else null
	check(button != null and button.is_visible_in_tree(), "a button " + node_name)
	if button != null:
		button.pressed.emit()
	await settle()


func _party() -> Party:
	return page.host.party_host.party


func _shape() -> ShapeScene:
	var held: Variant = page.get("shape")
	return held if held is ShapeScene else null


## From the title to the card, with Shape Race made the first game.
func _to_shape_card() -> void:
	await _press(page.title, "Play")
	page.host.set_process(false)
	await _press(page.setup, "Start")
	var first: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	_party().kinds = first
	page.host.picture(FRAME_MS)
	await settle()


## Past the card: the Shape Race is on the screen, counting. False, and a failed check, when it is not.
func _to_shape() -> bool:
	await _to_shape_card()
	for i in MOST_PICTURES:
		if _party().phase != Party.Phase.CARD:
			break
		page.host.picture(FRAME_MS)
	await settle()
	check(_shape() != null, "the Shape Race is on the screen")
	if _shape() != null:
		_shape().set_process(false)
	return _shape() != null


func _frames(count: int) -> void:
	for i in count:
		_shape()._process(FRAME_S)


func _to_playing() -> bool:
	if not await _to_shape():
		return false
	_frames(int(4.0 / FRAME_S))
	eq(_shape().flow.screen, Flow.Screen.PLAY, "playing")
	return true


func test_either_game_can_be_first() -> void:
	await _title()
	await _press(page.title, "Play")
	page.host.set_process(false)
	var firsts := {}
	for seed_value in 20:
		page.host.rng.seed = seed_value
		_party().start()
		var kinds := _party().kinds.duplicate()
		kinds.sort()
		eq(kinds, [Result.Game.RALLY, Result.Game.SHAPE_RACE], "both games take turns")
		firsts[_party().kind()] = true
		_party().fresh()
	eq(firsts.size(), 2, "both have been first over 20 seeds")


## At 844 by 156: a line of 6.24 leaves a side of 149.76; two sides and the gap of 39 leave 252.74 on the left. The
## piece set aside is a gap and half a side further, 113.88.
func test_the_cards_picture_is_a_square_of_four_pieces_one_set_aside() -> void:
	var art := CardArt.new(CardArt.Art.PIECES)
	art.size = Vector2(844, 156)
	var shapes := art.piece_shapes()
	art.free()
	eq(shapes.size(), 4, "four pieces")
	if shapes.size() != 4:
		return
	for shape in shapes:
		eq(shape.size(), 3, "a triangle")
	if shapes[0].size() != 3 or shapes[3].size() != 3:
		return
	check(shapes[0][0].distance_to(Vector2(252.74, 3.12)) < 0.01, "the square's corner: %s" % shapes[0][0])
	check(shapes[0][1].distance_to(Vector2(402.5, 3.12)) < 0.01, "its other top corner: %s" % shapes[0][1])
	check(shapes[0][2].distance_to(Vector2(327.62, 78.0)) < 0.01, "its middle: %s" % shapes[0][2])
	check(shapes[3][0].distance_to(Vector2(516.38, 3.12)) < 0.01, "the piece set aside: %s" % shapes[3][0])


func test_the_card_names_shape_race() -> void:
	await _title()
	await _to_shape_card()
	var words := page.card.find_child("Kind", true, false) as Label
	eq(words.text, "Shape Race", "the card's game")


func test_the_shape_race_counts_at_once_with_no_choice_and_no_rally() -> void:
	await _title()
	if not await _to_shape():
		return
	eq(_shape().flow.screen, Flow.Screen.COUNT, "straight to the count")
	check(not _shape().choice.visible, "no choice")
	eq(page.host.party_host.race.session, null, "no Rally under it")


func test_a_puzzle_is_of_the_picked_level_and_never_the_last_one() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# The levels are read from each puzzle's own file.
	for choice: String in ["easy", "hard", "mixed"]:
		var last := ""
		var levels := {}
		for i in 100:
			var id: String = Puzzles.pick(choice, last, rng)
			check(id != "" and id != last, "%s: a new puzzle, not %s again" % [choice, last])
			if id == "":
				return
			levels[Loader.new().load_puzzle(id).level] = true
			last = id
		var want := 3 if choice == "mixed" else 1
		eq(levels.size(), want, choice + " levels")
		check(choice == "mixed" or levels.has(choice), choice + " is that level")


func test_mores_picks_are_used_saved_and_reset() -> void:
	await _title()
	await _press(page.title, "Play")
	page.host.set_process(false)
	await _press(page.setup, "More")
	await _press(page.more, "puzzles_0")
	await _press(page.more, "time_0")
	await _press(page.more, "Back")
	await _press(page.setup, "Start")
	var first: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	_party().kinds = first
	for i in MOST_PICTURES:
		page.host.picture(FRAME_MS)
		if _party().phase != Party.Phase.CARD:
			break
	await settle()
	check(_shape() != null, "the Shape Race is on the screen")
	if _shape() == null:
		return
	eq(_shape().game.board.puzzle.level, "easy", "Easy was picked")
	# The first of the three times offered.
	eq(_shape().game.limit_s, 90.0, "90 s was picked")
	unmount()
	await _title(false)
	await _press(page.title, "Play")
	page.host.set_process(false)
	await _press(page.setup, "More")
	eq(SetupFile.new().puzzles(), "easy", "a new shell finds Easy")
	await _press(page.more, "Normal")
	eq(SetupFile.new().puzzles(), "mixed", "Back to normal: puzzles")
	eq(SetupFile.new().puzzle_time_s(), 120, "Back to normal: time")


func test_pause_stops_the_clock_and_it_goes_on() -> void:
	await _title()
	if not await _to_playing():
		return
	_frames(20)
	var left: float = _shape().game.time_left_s
	await _press(_shape().get_parent() as Control, "BackFromPuzzle")
	check(page.pause != null, "the corner button opens Pause")
	if page.pause == null:
		return
	_frames(20)
	eq(_shape().game.time_left_s, left, "the clock stands")
	page.go_back()
	await settle()
	check(page.pause == null, "Back keeps playing")
	_frames(20)
	check(_shape().game.time_left_s < left, "the clock goes on")
	page.go_back()
	await settle()
	check(page.pause != null and _shape() != null, "system Back opens Pause over the Shape Race")


## Ends the round as `phase` says, and runs the Shape Race's own ending out.
func _end_round(phase: Round.Phase) -> void:
	_shape().game.phase = phase
	_frames(1)
	for i in 400:
		if _shape().flow.screen == Flow.Screen.END:
			break
		_frames(1)


func _to_results() -> void:
	# The end card stands a few seconds, then the party hears of the result.
	_frames(int(5.0 / FRAME_S))
	await settle()


func test_a_finished_puzzle_shows_its_end_card_then_the_results() -> void:
	await _title()
	if not await _to_playing():
		return
	_end_round(Round.Phase.FINISHED)
	check(_shape().ending.visible, "Shape Race's own end card")
	check(not _shape().ending.again.visible and not _shape().ending.back.visible, "no Again and no Back")
	eq(_party().phase, Party.Phase.GAME, "the card comes first")
	await _to_results()
	eq(_party().phase, Party.Phase.RESULTS, "then the results")
	check(page.results_page != null and _shape() != null, "results over the Shape Race")
	if page.results_page == null:
		return
	check(not _shape().ending.visible, "the end card is gone under the results")
	var title := page.results_page.find_child("Title", true, false) as Label
	eq(title.text, "Mia wins!", "finished in time")
	await _press(page.results_page, "Next")
	check(_shape() == null and page.board != null, "the board takes its place")


func test_an_unfinished_puzzle_has_no_winner() -> void:
	await _title()
	if not await _to_playing():
		return
	_end_round(Round.Phase.TIME_UP)
	await _to_results()
	check(page.results_page != null, "results")
	if page.results_page == null:
		return
	check(not _shape().ending.visible, "the time-up card is gone under the results")
	var title := page.results_page.find_child("Title", true, false) as Label
	check(not title.is_visible_in_tree() or title.text == "", "nobody wins: '%s'" % title.text)
	var words: Array[String] = []
	for label: Label in page.results_page.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text != "":
			words.append(label.text)
	check(words.has("Mia") and words.has("+1") and not words.has("1"), "name and gain, no place: %s" % [words])
