## "Play here": a puzzle that is decided counts, also when "Skip this game" or "End party" comes in its finale or over
## its card, as a Shape Race with phones does. Before it is decided, leaving it gives nothing.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Round := preload("res://scripts/shape/shape_round.gd")

const SCREEN := Vector2i(844, 390)
const FRAME_MS := 100
## One picture of the Shape Race, within the round's longest step.
const FRAME_S := 0.05
## 3 s of card, or 3 s of count, with room.
const MOST_PICTURES := 100
## 0.5 s into the finale or the card; the finale takes 6 s and the card 3 s.
const INTO_ENDING := 10
## 10 s: more than the finale and the card together.
const PAST_ALL := 200

var page: Page


func unmount() -> void:
	super()
	page = null


func _party() -> Party:
	return page.host.party_host.party


func _shape() -> ShapeScene:
	var held: Variant = page.get("shape")
	return held if held is ShapeScene else null


func _frames(count: int) -> void:
	for i in count:
		_shape()._process(FRAME_S)


func _press(on: Node, named: String) -> void:
	(on.find_child(named, true, false) as Button).pressed.emit()
	await settle()


func _pictures_past(phase: Party.Phase) -> void:
	for i in MOST_PICTURES:
		if _party().phase != phase:
			break
		page.host.picture(FRAME_MS)
	await settle()


## From the title into a party of three Shape Races, the first of them playing.
func _to_playing() -> void:
	NameFile.new().keep("Mia")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = Rect2(Vector2.ZERO, SCREEN)
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, SCREEN)
	await _press(page.title, "Play")
	page.host.set_process(false)
	await _press(page, "Done")
	await _press(page.lobby, "Start")
	var kinds: Array[int] = [Result.Game.SHAPE_RACE]
	_party().offered = kinds
	_party().length = 3
	await _press(page.setup, "Start")
	past_goal(_party())
	page.host.picture(FRAME_MS)
	await _pictures_past(Party.Phase.CARD)
	_shape().set_process(false)
	for i in MOST_PICTURES:
		if _shape().flow.screen == Flow.Screen.PLAY:
			break
		_frames(1)
	eq(_shape().flow.screen, Flow.Screen.PLAY, "playing")


## The round is decided and the finale, or for time up the card, has begun.
func _decide(phase: Round.Phase) -> void:
	_shape().game.phase = phase
	_frames(1 + INTO_ENDING)


func _to_card() -> void:
	for i in PAST_ALL:
		if _shape().flow.screen == Flow.Screen.END:
			break
		_frames(1)
	_frames(INTO_ENDING)
	check(_shape().ending.visible, "its card stands")


func _skip() -> void:
	page.go_back()
	await settle()
	page.pause.skip.pressed.emit()
	await settle()


func _end_party() -> void:
	page.go_back()
	await settle()
	page.pause.end.pressed.emit()
	page.pause.yes.pressed.emit()
	await settle()


## The one game's points, floor and statue: 3 stars and a statue finished, 1 star and none for time up.
func _counted(puzzle: String, stars: int, statues: int, what: String) -> void:
	var me := _party().players[0]
	eq([_party().games_played, me.points, me.entries.size()], [1, stars, 1], what + ": games, points, floors")
	if me.entries.size() == 1:
		eq([me.entries[0].puzzle, me.entries[0].stars], [puzzle, stars], what + ": the floor")
	eq(me.rewards.size(), statues, what + ": statues")


func _puzzle() -> String:
	return _shape().game.board.puzzle.id


func test_a_finished_puzzle_skipped_in_its_finale_or_on_its_card_counts() -> void:
	for on_card: bool in [false, true]:
		await _to_playing()
		var puzzle := _puzzle()
		_decide(Round.Phase.FINISHED)
		eq(_shape().flow.screen, Flow.Screen.ENDING, "the finale")
		if on_card:
			_to_card()
		await _skip()
		eq(_party().phase, Party.Phase.RESULTS, "its results, on the card %s" % on_card)
		_counted(puzzle, 3, 1, "on the card %s" % on_card)
		unmount()


func test_time_up_skipped_on_its_card_gives_its_one_star() -> void:
	await _to_playing()
	var puzzle := _puzzle()
	_decide(Round.Phase.TIME_UP)
	check(_shape().ending.visible, "its card stands")
	await _skip()
	eq(_party().phase, Party.Phase.RESULTS, "its results")
	_counted(puzzle, 1, 0, "time up")


func test_party_ended_in_the_finale_keeps_what_the_puzzle_gave() -> void:
	await _to_playing()
	var puzzle := _puzzle()
	_decide(Round.Phase.FINISHED)
	await _end_party()
	eq(_party().phase, Party.Phase.END, "the end")
	_counted(puzzle, 3, 1, "ended")


func test_party_ended_on_the_time_up_card_keeps_its_one_star() -> void:
	await _to_playing()
	var puzzle := _puzzle()
	_decide(Round.Phase.TIME_UP)
	check(_shape().ending.visible, "its card stands")
	await _end_party()
	eq(_party().phase, Party.Phase.END, "the end")
	_counted(puzzle, 1, 0, "ended")


## Back again, the results wait for the player, and nothing of the finale comes after them.
func test_the_app_in_the_background_in_the_finale_counts_the_puzzle_once() -> void:
	await _to_playing()
	var puzzle := _puzzle()
	_decide(Round.Phase.FINISHED)
	eq(_shape().flow.screen, Flow.Screen.ENDING, "the finale")
	page.host.party_host.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	eq([_party().phase, _party().paused], [Party.Phase.RESULTS, true], "counted and waiting")
	_counted(puzzle, 3, 1, "away")
	page.host.party_host.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	page.host.picture(FRAME_MS)
	await settle()
	check(page.pause != null, "Pause is up")
	page.pause.keep.pressed.emit()
	await settle()
	_frames(PAST_ALL)
	await settle()
	check(not _shape().ending.visible, "no card under the results")
	eq([_party().phase, _party().paused], [Party.Phase.RESULTS, false], "its results go on")
	_counted(puzzle, 3, 1, "back again")


func test_left_before_it_is_decided_the_puzzle_gives_nothing() -> void:
	for leaves: Callable in [_skip, _end_party]:
		await _to_playing()
		_frames(INTO_ENDING)
		await leaves.call()
		var me := _party().players[0]
		eq([me.points, me.entries.size(), me.rewards.size()], [0, 0, 0], str(leaves.get_method()))
		eq(_party().phase, Party.Phase.BOARD if leaves == _skip else Party.Phase.END, str(leaves.get_method()))
		unmount()


## The results lie over the finished picture with nothing of the finale or the card left to come.
func test_after_a_skip_no_card_comes_up_and_nothing_counts_again() -> void:
	for on_card: bool in [false, true]:
		await _to_playing()
		var puzzle := _puzzle()
		_decide(Round.Phase.FINISHED)
		if on_card:
			_to_card()
		await _skip()
		check(_shape() != null and page.results_page != null, "results over the picture")
		if _shape() == null:
			return
		check(not _shape().ending.visible, "no card under the results")
		for i in PAST_ALL:
			_frames(1)
			check(not _shape().ending.visible, "none later, picture %d" % i)
		await settle()
		eq(_party().phase, Party.Phase.RESULTS, "still its results")
		_counted(puzzle, 3, 1, "later")
		unmount()


## The same words on the results, whether the finale was skipped or ran out.
func test_the_results_after_a_skip_are_those_without_it() -> void:
	var said: Array[PackedStringArray] = []
	for skips: bool in [false, true]:
		await _to_playing()
		_decide(Round.Phase.FINISHED)
		if skips:
			await _skip()
		else:
			_frames(PAST_ALL)
			await settle()
		check(page.results_page != null, "results, skipped %s" % skips)
		if page.results_page == null:
			return
		said.append(_words(page.results_page))
		unmount()
	check(said[0].has("Mia wins!"), "the winner is named: %s" % [said[0]])
	eq(said[1], said[0], "words")


func _words(under: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for node in under.find_children("*", "", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and (node is Label or node is Button):
			out.append(String(node.get("text")))
	return out
