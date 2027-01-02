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

var SAVE := run_path("alone_shape.json")
var NAME := run_path("alone_shape_name.json")
var CHOICES := run_path("alone_shape_setup.json")
const Readability := preload("res://tests/readability.gd")
const ShapePlayer := preload("res://tests/shape_player.gd")
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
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
func _title(forget := true, screen: Array = SCREENS[1]) -> void:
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
	page.safe = screen[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	page.race_file = FakeRaceFile.new()
	await mount(page, screen[0])


func _press(on: Control, node_name: String) -> void:
	var button := on.find_child(node_name, true, false) as Button if on != null else null
	check(button != null and button.is_visible_in_tree(), "a button " + node_name)
	if button != null:
		var taken: Array[bool] = [false]
		var note := func() -> void: taken[0] = true
		button.pressed.connect(note)
		await _finger_tap(button.get_global_rect().get_center())
		check(taken[0], node_name + " takes a press on its place")
		if is_instance_valid(button) and button.pressed.is_connected(note):
			button.pressed.disconnect(note)
	await settle()


func _party() -> Party:
	return page.host.party_host.party


func _shape() -> ShapeScene:
	var held: Variant = page.get("shape")
	return held if held is ShapeScene else null


## From the title through the picking page and the lobby to setup, with a host that only steps when a test says so.
func _to_setup() -> void:
	await _press(page.title, "Play")
	await _press(page, "Done")
	await _press(page.lobby, "Start")
	page.host.set_process(false)


## From the title to the card, with Shape Race made the first game.
func _to_shape_card() -> void:
	await _to_setup()
	await _press(page.setup, "Start")
	var first: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	_party().kinds = first
	past_goal(_party())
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


func test_both_games_take_turns_and_rally_is_first() -> void:
	await _title()
	await _to_setup()
	for seed_value in 20:
		page.host.rng.seed = seed_value
		_party().start()
		var rally := Result.Game.RALLY
		var shape := Result.Game.SHAPE_RACE
		# Five games, written at Start.
		eq(_party().kinds, [rally, shape, rally, shape, rally] as Array[int], "both games take turns")
		eq(_party().kind(), Result.Game.RALLY, "Rally first, seed %d" % seed_value)
		_party().fresh()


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
	eq([page.host.party_host.race.session, page.host.party_host.get("shape_scene")], [null, _shape()], "no Rally")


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
	await _to_setup()
	await _press(page.setup, "More")
	await _press(page.more, "puzzles_0")
	await _press(page.more, "time_0")
	await _press(page.more, "Back")
	await _press(page.setup, "Start")
	var first: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	_party().kinds = first
	past_goal(_party())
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
	await _to_setup()
	await _press(page.setup, "More")
	eq(SetupFile.new().puzzles(), "easy", "a new shell finds Easy")
	await _press(page.more, "Normal")
	eq(SetupFile.new().puzzles(), "mixed", "Defaults: puzzles")
	eq(SetupFile.new().puzzle_time_s(), 120, "Defaults: time")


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


## Solved through the round's own steps, so that the time on the card is the round's, not a phase set by hand.
func test_a_puzzle_solved_by_play_shows_its_time_on_the_end_card() -> void:
	await _title()
	if not await _to_shape():
		return
	var player := ShapePlayer.new(_shape())
	for i in MOST_PICTURES:
		if _shape().flow.screen == Flow.Screen.PLAY:
			break
		player.wait(1)
	player.finish()
	for i in 400:
		if _shape().flow.screen == Flow.Screen.END:
			break
		player.wait(1)
	eq(_shape().game.phase, Round.Phase.FINISHED, "solved")
	# The player counts the steps it played; each is DT long.
	var taken := floori(player.steps * ShapePlayer.DT)
	eq(_shape().ending.time.text, "%d:%02d" % [floori(taken / 60.0), taken % 60], "the time taken")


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
	check(_shape() == null and page.reward != null, "the moment takes its place")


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


## A finger reaches a screen as the mouse event Godot makes from it and as its touch.
func _finger_tap(at: Vector2) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.device = InputEvent.DEVICE_ID_EMULATION
		mouse.position = at
		mouse.global_position = at
		mouse.pressed = down
		page.get_viewport().push_input(mouse)
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = down
		page.get_viewport().push_input(touch)
	await settle()


func _key(code: Key) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		page.get_viewport().push_input(event)
	await settle()


## A finger taps the button; a remote walks up to it from where the focus stands and presses OK.
func _use(button: Button, finger: bool) -> void:
	if finger:
		await _finger_tap(button.get_global_rect().get_center())
		return
	for i in 4:
		if page.get_viewport().gui_get_focus_owner() == button:
			break
		await _key(KEY_UP)
	await _key(KEY_ENTER)


## Pause over the ending, `pictures` of FRAME_S into it: 10 are 0.5 s, before a press may skip, 30 are 1.5 s, after.
func _paused_in_the_ending(pictures: int) -> bool:
	await _title()
	if not await _to_playing():
		return false
	_shape().game.phase = Round.Phase.FINISHED
	_frames(1 + pictures)
	eq(_shape().flow.screen, Flow.Screen.ENDING, "in the ending")
	page.go_back()
	await settle()
	check(page.pause != null, "Pause is open")
	return page.pause != null


## Every button of the Pause over the ending, for one way of pressing, before and after the ending can be skipped.
func _every_button_answers(finger: bool) -> void:
	for pictures: int in [10, 30]:
		var at := "%s after %d pictures" % ["finger" if finger else "OK", pictures]
		if await _paused_in_the_ending(pictures):
			await _use(page.pause.end, finger)
			check(page.pause != null and page.pause.yes.visible, "End party asks, " + at)
			if page.pause != null and page.pause.yes.visible:
				await _use(page.pause.yes, finger)
				eq(_party().phase, Party.Phase.END, "Yes ends, " + at)
		unmount()
		if await _paused_in_the_ending(pictures):
			await _no_then_keep_then_skip(finger, at)
		unmount()


## The buttons that leave the ending where it is, over the same picture, and Skip last.
func _no_then_keep_then_skip(finger: bool, at: String) -> void:
	for fresh: bool in [true, false]:
		if not fresh:
			for button: Button in [page.pause.end, page.pause.no]: await _use(button, finger)
			eq([page.pause.keep.visible, _party().phase], [true, Party.Phase.GAME], "No: Pause, nothing ended, " + at)
		await _use(page.pause.keep, finger)
		var now := [page.pause == null, _party().paused, _shape().flow.screen]
		eq(now, [true, false, Flow.Screen.ENDING], "Keep playing, no skip, fresh=%s, %s" % [fresh, at])
		page.go_back()
		await settle()
	await _use(page.pause.skip, finger)
	eq(_party().phase, Party.Phase.RESULTS, "Skip this game, " + at)


func test_a_finger_works_every_pause_button_over_the_ending() -> void:
	await _every_button_answers(true)


func test_a_remotes_ok_works_every_pause_button_over_the_ending() -> void:
	await _every_button_answers(false)


func test_after_going_on_the_ending_plays_to_its_end() -> void:
	if not await _paused_in_the_ending(10):
		return
	await _use(page.pause.keep, false)
	# The finale's own length in pictures, and one for the rounding.
	_frames(ceili(_shape().finale.length_s / FRAME_S) + 1)
	eq(_shape().flow.screen, Flow.Screen.END, "the end card")


func test_after_going_on_the_ending_can_still_be_skipped() -> void:
	if not await _paused_in_the_ending(10):
		return
	await _use(page.pause.keep, true)
	# 0.5 s before the pause and 1 s now are past the 1.2 s from which a press skips.
	_frames(20)
	eq(_shape().flow.screen, Flow.Screen.ENDING, "still playing")
	await _key(KEY_ENTER)
	eq(_shape().flow.screen, Flow.Screen.END, "skipped")


## To the board with these two games taking turns, `played` of the party's games behind it.
func _to_board(kinds: Array[int], screen: Array, played := 0) -> bool:
	await _title(true, screen)
	await _to_setup()
	await _press(page.setup, "Start")
	_party().kinds = kinds
	_party().games_played = played
	_party().skip()
	page.host.picture(FRAME_MS)
	await settle()
	check(page.board != null, "on the board")
	return page.board != null


func _line(node_name: String) -> Label:
	var label := page.board.find_child(node_name, true, false) as Label
	return label if label != null and label.is_visible_in_tree() else null


## Game 2 is kinds[1]: skipping game 1 puts it next.
func test_the_board_names_the_partys_next_game_and_it_fits() -> void:
	var rally_first: Array[int] = [Result.Game.RALLY, Result.Game.SHAPE_RACE]
	for screen: Array in SCREENS:
		if await _to_board(rally_first, screen):
			var next := _line("Next")
			eq(next.text, "Next: Shape Race", "before a Shape Race")
			var area: Rect2 = screen[1]
			var rect := next.get_global_rect()
			check(area.encloses(rect), "%s inside %s" % [rect, area])
			check(absf(rect.get_center().x - area.get_center().x) < 1.0, "centered %s in %s" % [rect, area])
			check(not rect.intersects(page.board.corner.get_global_rect()), "clear of Pause at %s" % screen[0])
			# The whole page, as the board's background is the shell's paper.
			eq(Readability.check(page, Vector2(screen[0])).faults, [] as Array[String], "at %s" % screen[0])
		unmount()


func test_the_board_says_rally_before_a_rally() -> void:
	var shape_first: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	if await _to_board(shape_first, SCREENS[1]):
		eq(_line("Next").text, "Next: Rally", "before a Rally")


## Skipping the fourth of five games leaves the fifth, kinds[0] again.
func test_before_a_last_shape_race_the_board_says_two_floors() -> void:
	var shape_first: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	if await _to_board(shape_first, SCREENS[1], 3):
		eq(_line("Next").text, "Last game! Golden floor!", "warned; the card names the game")
