## The ending step between a finished picture and the end card: its length, its skip, what it is handed and leaving in
## the middle of it. These tests give the ending 2 s, 32 steps of 0.0625 s; a press skips it from 1.2 s on.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Done := preload("res://scripts/shape/shape_done.gd")
const Placed := preload("res://scripts/shape/shape_placed.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Player := preload("res://tests/shape_player.gd")
const ENDING_S := 2.0
const ENDING_STEPS := 32


## How often the ending said it was over, and the scene that the round ended.
class Heard:
	var over := 0
	var finished := 0


var _heard := Heard.new()


## A scene whose round of the boat (the middle choice) is one step from nothing: the count is over.
func _playing(length_s: float) -> Player:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	await mount(scene, Vector2i(1280, 800))
	scene.set_process(false)
	var player := Player.new(scene)
	player.press(JOY_BUTTON_DPAD_RIGHT)
	player.press(JOY_BUTTON_A)
	player.wait(48)
	eq(scene.flow.screen, Flow.Screen.PLAY, "playing")
	scene.finale.length_s = length_s
	scene.finale.over.connect(func() -> void: _heard.over += 1)
	scene.finished.connect(func() -> void: _heard.finished += 1)
	return player


## The picture is finished and the 2 s ending has just begun.
func _ending() -> Player:
	var player := await _playing(ENDING_S)
	player.finish()
	eq(player.scene.game.phase, Round.Phase.FINISHED, "picture finished")
	eq(player.scene.flow.screen, Flow.Screen.ENDING, "in the ending")
	return player


## The ending 20 steps on, 1.25 s: a press skips it now.
func _skippable() -> Player:
	var player := await _ending()
	player.wait(20)
	return player


func _card_once(scene: Scene, over: int, what: String) -> void:
	eq(scene.flow.screen, Flow.Screen.END, what + ": screen")
	check(scene.ending.visible, what + ": card shown")
	eq([_heard.over, _heard.finished], [over, 1], what + ": over, finished")


func test_an_ending_of_no_length_goes_straight_to_the_card() -> void:
	var player := await _playing(0.0)
	player.finish()
	_card_once(player.scene, 1, "0 s")
	eq(player.scene.ending.title.text, "Done!", "words")


func test_the_card_comes_once_after_the_set_length() -> void:
	var player := await _ending()
	var scene := player.scene
	check(not scene.ending.visible and not scene.pad.visible and not scene.clock.visible, "no card, no controls")
	check(not scene.marks.visible and not scene.view.tray.visible and scene.view.visible, "only the picture")
	player.wait(ENDING_STEPS - 1)
	eq(scene.flow.screen, Flow.Screen.ENDING, "a step before")
	eq(_heard.finished, 0, "not finished yet")
	player.wait(1)
	_card_once(scene, 1, "after 2 s")
	player.wait(ENDING_STEPS * 2)
	_card_once(scene, 1, "later")


func test_the_clock_and_the_result_stand_still_in_the_ending() -> void:
	var player := await _ending()
	var game := player.scene.game
	var before := [game.phase, game.elapsed_s, game.time_left_s, game.finish_time_s]
	player.axis(JOY_AXIS_LEFT_X, 1.0)
	player.wait(ENDING_STEPS - 1)
	eq([game.phase, game.elapsed_s, game.time_left_s, game.finish_time_s], before, "during")
	player.wait(1)
	eq([game.phase, game.elapsed_s, game.time_left_s, game.finish_time_s], before, "after")
	var seconds := floori(game.finish_time_s)
	eq(player.scene.ending.time.text, "%d:%02d" % [floori(seconds / 60.0), seconds % 60], "the card's time")


func _mouse(scene: Scene, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = scene.ending.again.get_global_rect().get_center()
	event.pressed = down
	scene.get_viewport().push_input(event)


## Where Again will stand: the skipping press must not press it, and neither must its release.
func test_a_tap_skips_the_ending_and_presses_nothing_on_the_card() -> void:
	var player := await _skippable()
	_mouse(player.scene, true)
	_card_once(player.scene, 1, "press")
	await settle()
	_mouse(player.scene, false)
	_card_once(player.scene, 1, "release")
	# The same place does press Again with a tap of its own, so the card was under the skipping finger.
	_mouse(player.scene, true)
	_mouse(player.scene, false)
	eq(player.scene.flow.screen, Flow.Screen.COUNT, "a second tap presses Again")


func test_a_finger_on_the_screen_skips_the_ending() -> void:
	var player := await _skippable()
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(300, 300)
	touch.pressed = true
	player.scene.get_viewport().push_input(touch)
	_card_once(player.scene, 1, "touch")


func _key(scene: Scene, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ENTER
	event.physical_keycode = KEY_ENTER
	event.pressed = down
	scene.get_viewport().push_input(event)


func test_the_ok_key_skips_the_ending_and_presses_nothing_on_the_card() -> void:
	var player := await _skippable()
	_key(player.scene, true)
	_card_once(player.scene, 1, "press")
	_key(player.scene, false)
	_card_once(player.scene, 1, "release")


func test_the_pads_ok_skips_the_ending_and_presses_nothing_on_the_card() -> void:
	var player := await _skippable()
	player.button(JOY_BUTTON_A, true)
	_card_once(player.scene, 1, "press")
	player.button(JOY_BUTTON_A, false)
	_card_once(player.scene, 1, "release")


func test_any_other_pad_button_skips_the_ending() -> void:
	var player := await _skippable()
	player.button(JOY_BUTTON_Y, true)
	_card_once(player.scene, 1, "Y")


func test_sticks_pointer_moves_and_releases_do_not_skip() -> void:
	var player := await _skippable()
	player.axis(JOY_AXIS_LEFT_X, 1.0)
	player.button(JOY_BUTTON_Y, false)
	_key(player.scene, false)
	player.scene.get_viewport().push_input(InputEventMouseMotion.new())
	eq(player.scene.flow.screen, Flow.Screen.ENDING, "still in the ending")
	eq(_heard.over, 0, "not over")


func test_time_up_has_no_ending() -> void:
	var player := await _playing(ENDING_S)
	player.scene.game.time_left_s = Player.DT
	player.wait(1)
	_card_once(player.scene, 0, "time up")


func test_going_to_the_choice_in_the_ending_drops_it() -> void:
	var player := await _ending()
	var scene := player.scene
	scene.choose()
	player.button(JOY_BUTTON_Y, true)
	player.wait(ENDING_STEPS * 2)
	eq(scene.flow.screen, Flow.Screen.CHOOSE, "choice")
	check(not scene.ending.visible, "no card")
	eq([_heard.over, _heard.finished], [0, 0], "nothing said")


func test_a_new_round_in_the_ending_plays_on() -> void:
	var player := await _ending()
	player.scene.pick("boat")
	player.wait(48)
	player.button(JOY_BUTTON_Y, true)
	player.wait(ENDING_STEPS * 2)
	eq(player.scene.flow.screen, Flow.Screen.PLAY, "playing")
	eq(_heard.over, 0, "the old ending is gone")


func test_leaving_the_scene_in_the_ending_is_safe() -> void:
	var player := await _ending()
	var scene := player.scene
	scene.get_parent().remove_child(scene)
	scene.finale.step(ENDING_S)
	scene.finale.skip()
	eq([_heard.over, _heard.finished], [0, 0], "nothing said")
	scene.free()
	await settle()


func test_the_ending_is_handed_the_picture_in_the_order_it_was_built() -> void:
	var player := await _playing(ENDING_S)
	var scene := player.scene
	var order: Array[String] = []
	var seen: Array[int] = []
	for i in 16:
		if scene.game.phase != Round.Phase.PLAYING:
			break
		player.place_one()
		for j in scene.game.board.lies.size():
			if scene.game.board.lies[j].state == Lie.State.LOCKED and not seen.has(j):
				seen.append(j)
				order.append(scene.game.board.puzzle.pieces[j].id)
	var done := scene.finale.done
	if done == null:
		check(false, "nothing handed in")
		return
	eq(done.puzzle_id, "boat", "puzzle")
	eq(done.pieces.size(), 8, "pieces")
	eq(done.pieces.map(func(placed: Placed) -> String: return placed.piece.id), Array(order), "order")
	eq(done.player, 0, "whose board")
	eq(done.color, PlayerColors.of(0), "the player's color")


## Targets [20, 20] and [50, 20] lie at field (36, 33) and (66, 33). The second piece is placed first.
func test_each_placed_piece_has_its_place_and_color() -> void:
	var loader := Loader.new()
	var puzzle := loader.parse('{"id": "t", "name": "t", "level": "easy", "pieces": ['
		+ '{"id": "p0", "shape": {"rect": [10, 10]}, "color": "red", "at": [20, 20]},'
		+ '{"id": "p1", "shape": {"circle": 5}, "color": "green", "at": [50, 20]}]}', "t")
	eq(loader.error, "", "test puzzle")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var game := Round.new(puzzle, rng)
	for i: int in [1, 0]:
		game.board.lies[i].state = Lie.State.LOOSE
		game.board.lies[i].pos = Vector2(60, 50)
		game.board.lies[i].angle_deg = 0.0
		game.board.pointer = Vector2(60, 50)
		var press := Controls.new()
		press.grab = true
		game.step(Player.DT, press)
		game.step(Player.DT, Controls.new())
		game.board.lies[i].pos = Vector2(36 + 30 * i, 33)
		game.step(Player.DT, press)
		game.step(Player.DT, Controls.new())
	var done := Done.of(game, 3, Color("#123456"))
	eq([done.puzzle_id, done.player, done.color], ["t", 3, Color("#123456")], "puzzle, board, color")
	eq(done.pieces.size(), 2, "pieces")
	if done.pieces.size() != 2:
		return
	var first := done.pieces[0]
	var second := done.pieces[1]
	eq([first.piece.id, first.pos, first.angle_deg, first.piece.color],
		["p1", Vector2(66, 33), 0.0, Color("#27AE60")], "first placed")
	eq([second.piece.id, second.pos, second.angle_deg, second.piece.color],
		["p0", Vector2(36, 33), 0.0, Color("#C0392B")], "second placed")
