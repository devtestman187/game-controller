## The Shape Race play loop: choose a puzzle, 3-2-1, play, finish or time up, again or back. Input is pushed as real
## events into the viewport; the scene is stepped by hand.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Player := preload("res://tests/shape_player.gd")
const DT := 0.0625
## 3 s of 0.0625 s steps.
const COUNT_STEPS := 48


func _player(size := Vector2i(1280, 800)) -> Player:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	await mount(scene, size)
	scene.set_process(false)
	return Player.new(scene)


## Picks puzzle 0, 1 or 2 with the d-pad and A, and waits out the count.
func _pick(player: Player, index: int) -> void:
	for i in index:
		player.press(JOY_BUTTON_DPAD_RIGHT)
	player.press(JOY_BUTTON_A)
	player.wait(COUNT_STEPS)


func _key(scene: Scene, code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	scene.get_viewport().push_input(event)


## A click in the middle of a control; a finger reaches a button as this same mouse event.
func _tap(control: Control) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.pressed = down
		control.get_viewport().push_input(event)


func test_the_scene_opens_on_the_choice_with_the_easy_puzzle_focused() -> void:
	var scene := (await _player()).scene
	eq(scene.flow.screen, Flow.Screen.CHOOSE, "screen")
	check(scene.choice.visible, "choice shown")
	check(not scene.pad.visible and not scene.clock.visible, "no controls, no clock")
	eq(scene.choice.buttons.size(), 3, "buttons")
	check(scene.choice.buttons[0].has_focus(), "easy has the focus")


func test_a_tap_on_a_picture_picks_that_puzzle() -> void:
	var scene := (await _player()).scene
	_tap(scene.choice.buttons[1])
	eq(scene.flow.screen, Flow.Screen.COUNT, "screen")
	eq(scene.game.board.puzzle.id if scene.game != null else "", "boat", "the middle one")


func test_the_count_shows_3_2_1_then_the_round_plays() -> void:
	var player := await _player()
	var scene := player.scene
	_key(scene, KEY_ENTER, true)
	_key(scene, KEY_ENTER, false)
	check(scene.count.visible and not scene.choice.visible and not scene.pad.visible, "only the count")
	eq(scene.count.label.text, "3", "first")
	player.wait(16)
	eq(scene.count.label.text, "2", "after 1 s")
	player.wait(16)
	eq(scene.count.label.text, "1", "after 2 s")
	eq(scene.game.elapsed_s if scene.game != null else -1.0, 0.0, "the round waits")
	player.wait(16)
	eq(scene.flow.screen, Flow.Screen.PLAY, "playing")
	check(scene.pad.visible and not scene.count.visible, "controls, no count")


func test_an_ok_held_from_the_count_into_play_grabs_nothing() -> void:
	var player := await _player()
	var scene := player.scene
	player.press(JOY_BUTTON_A)
	eq(scene.flow.screen, Flow.Screen.COUNT, "picked")
	player.button(JOY_BUTTON_A, true)
	_key(scene, KEY_ENTER, true)
	player.wait(COUNT_STEPS)
	eq(scene.flow.screen, Flow.Screen.PLAY, "playing")
	scene.game.board.pointer = scene.game.board.lies[0].pos
	player.button(JOY_BUTTON_A, false)
	_key(scene, KEY_ENTER, false)
	player.wait(10)
	eq(scene.game.board.held, -1, "nothing in hand")


func test_a_finger_put_down_in_the_count_moves_nothing_in_play() -> void:
	var player := await _player()
	var scene := player.scene
	player.press(JOY_BUTTON_A)
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(60, 600)
	touch.pressed = true
	scene.get_viewport().push_input(touch)
	player.wait(COUNT_STEPS)
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(160, 600)
	scene.get_viewport().push_input(drag)
	eq(scene.pad.touch.stick_value, Vector2.ZERO, "no push")
	eq(scene.flow.screen, Flow.Screen.PLAY, "playing")


func _finishes(index: int, pieces: int) -> void:
	var player := await _player()
	var scene := player.scene
	_pick(player, index)
	eq(scene.flow.screen, Flow.Screen.PLAY, "playing")
	if scene.game == null:
		return
	var sent := [0]
	scene.finished.connect(func() -> void: sent[0] += 1)
	player.finish()
	# The ending's 6 s are 96 steps; then the card.
	player.wait(101)
	eq(scene.game.board.placed_count(), pieces, "pieces placed")
	eq(scene.flow.screen, Flow.Screen.END, "end")
	eq(sent[0], 1, "finished sent once")
	eq(scene.ending.title.text, "Done!", "words")
	# The player counted its own steps; whole seconds that have passed.
	var seconds := floori(player.steps * DT)
	check(seconds > 0, "time passed: %d" % seconds)
	eq(scene.ending.time.text, "%d:%02d" % [floori(seconds / 60.0), seconds % 60], "time shown")
	check(scene.ending.visible and not scene.pad.visible and not scene.clock.visible, "only the card")
	check(scene.ending.again.has_focus(), "Again has the focus")


func test_a_scripted_player_finishes_the_easy_puzzle() -> void:
	await _finishes(0, 4)


func test_a_scripted_player_finishes_the_medium_puzzle() -> void:
	await _finishes(1, 8)


func test_a_scripted_player_finishes_the_hard_puzzle() -> void:
	await _finishes(2, 11)


func test_time_up_ends_the_round_and_shows_the_two_minutes() -> void:
	var player := await _player()
	var scene := player.scene
	_pick(player, 0)
	if scene.game == null:
		check(false, "no round")
		return
	scene.game.time_left_s = DT
	player.wait(1)
	eq(scene.flow.screen, Flow.Screen.END, "end")
	eq(scene.ending.title.text, "Time is up", "words")
	eq(scene.ending.time.text, "2:00", "the whole time")


func test_an_ok_held_at_time_up_presses_nothing_on_the_end_card() -> void:
	var player := await _player()
	var scene := player.scene
	_pick(player, 0)
	if scene.game == null:
		check(false, "no round")
		return
	player.button(JOY_BUTTON_A, true)
	scene.game.time_left_s = DT
	player.wait(1)
	player.button(JOY_BUTTON_A, false)
	eq(scene.flow.screen, Flow.Screen.END, "still the end card")


func test_again_starts_the_same_puzzle_with_everything_fresh() -> void:
	var player := await _player()
	var scene := player.scene
	_pick(player, 1)
	if scene.game == null:
		check(false, "no round")
		return
	var first := scene.game
	player.place_one()
	eq(first.board.placed_count(), 1, "one placed before")
	first.hint_slot = 2
	player.axis(JOY_AXIS_LEFT_X, 1.0)
	first.time_left_s = DT
	player.wait(1)
	player.press(JOY_BUTTON_A)
	eq(scene.flow.screen, Flow.Screen.COUNT, "counting again")
	eq(scene.count.label.text, "3", "from 3")
	player.wait(COUNT_STEPS)
	check(scene.game != first, "a new round")
	eq(scene.game.board.puzzle.id, "boat", "same puzzle")
	eq(scene.game.elapsed_s, 0.0, "time taken")
	eq(scene.game.time_left_s, 120.0, "time left")
	eq(scene.game.phase, Round.Phase.PLAYING, "phase")
	eq(scene.game.board.placed_count(), 0, "placed")
	eq(scene.game.board.held, -1, "hands")
	eq(scene.game.hint_slot, -1, "hint")
	eq(scene.view.pieces.size(), 8, "pieces shown")
	var pointer := scene.game.board.pointer
	player.wait(4)
	eq(scene.game.board.pointer, pointer, "the stick held before is forgotten")


func test_back_returns_to_the_choice_on_the_puzzle_played() -> void:
	var player := await _player()
	var scene := player.scene
	_pick(player, 2)
	if scene.game == null:
		check(false, "no round")
		return
	scene.game.time_left_s = DT
	player.wait(1)
	player.press(JOY_BUTTON_DPAD_DOWN)
	check(scene.ending.back.has_focus(), "down goes to Back")
	player.press(JOY_BUTTON_A)
	eq(scene.flow.screen, Flow.Screen.CHOOSE, "choice")
	check(scene.choice.visible and not scene.ending.visible, "choice shown")
	check(scene.choice.buttons[2].has_focus(), "on the hard one")


func test_the_end_buttons_work_by_tap() -> void:
	var player := await _player()
	var scene := player.scene
	_pick(player, 0)
	if scene.game == null:
		check(false, "no round")
		return
	scene.game.time_left_s = DT
	player.wait(1)
	await settle()
	_tap(scene.ending.back)
	eq(scene.flow.screen, Flow.Screen.CHOOSE, "Back")
