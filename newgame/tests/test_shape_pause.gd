## The pause of Shape Race: no time passes for the round, and no control moves, drops or turns a piece. Real input
## events at 844x390; the tests step the scene themselves, 1/16 s a step, which adds up exactly.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Player := preload("res://tests/shape_player.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")

const PHONE := Vector2i(844, 390)
const STEP_S := 0.0625
const PIECES := '{"id": "a", "shape": {"rect": [10, 10]}, "color": "sky", "at": [20, 20]}, ' \
		+ '{"id": "b", "shape": {"circle": 5}, "color": "red", "at": [50, 20]}'
## Clear of the buttons, where a floating stick may land.
const STICK_AT := Vector2(100, 250)
const LEAN := Vector2(40, 0)
const PAUSES := 10
## Up to 3 s.
const LONGEST_PAUSE := 48

var scene: Scene
var player: Player


## A player whose round is paused before some of its steps, and who presses things meanwhile. Sticks are left as
## they are, so the steps after a pause see the same push as without it.
class Pausing extends Player:
	## By the step it comes before, how many steps long the pause is.
	var pauses: Dictionary[int, int] = {}
	var calls := 0
	var paused_steps := 0

	func _step() -> void:
		if pauses.has(calls):
			scene.paused = true
			for i in pauses[calls]:
				press(JOY_BUTTON_A)
				button(JOY_BUTTON_RIGHT_SHOULDER, i % 2 == 0)
				scene._process(DT)
				paused_steps += 1
			button(JOY_BUTTON_RIGHT_SHOULDER, false)
			scene.paused = false
		calls += 1
		super()


func _open() -> void:
	scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.tuning_file = FakeFile.new('{"stick_size": 1}')
	scene.phone = false
	scene.tv = false
	scene.safe = null
	await mount(scene, PHONE)
	scene.set_process(false)
	player = Player.new(scene)


func _start() -> void:
	# The same deal each time.
	seed(5)
	scene.start(Loader.new().parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s]}' % PIECES, "t"))


## Starts a round and takes the first piece into the hand, in three steps: the last one sees the button up again, so
## that the next press counts.
func _take() -> void:
	_start()
	var board := scene.game.board
	board.pointer = board.lies[0].pos
	player._ok()
	player.wait(1)
	eq(board.held, 0, "in hand for the case")


## The held piece, the pointer and the turn.
func _hand() -> Array:
	var board := scene.game.board
	return [board.held, board.lies[0].pos, board.lies[0].angle_deg, board.pointer]


func _touch(at: Vector2, down: bool, finger := 0, long := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	event.long_press = long
	scene.get_viewport().push_input(event, true)


func _drag(at: Vector2, finger := 0) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = at
	scene.get_viewport().push_input(event, true)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	scene.get_viewport().push_input(event)


func _middle(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func test_a_paused_round_keeps_its_clock_and_its_hint_wait() -> void:
	await _open()
	_take()
	player.wait(99)
	scene.paused = true
	# 2000 steps are 125 s, more than the whole round.
	player.wait(2000)
	# 102 steps of 1/16 s were played: 6.375 s.
	eq([scene.game.time_left_s, scene.game.elapsed_s], [113.625, 6.375], "clock")
	eq([scene.game.phase, scene.game.hint_slot, scene.flow.screen],
			[0, -1, Flow.Screen.PLAY], "no time-up and no hint")
	scene.paused = false
	# The hint comes after 10 s in hand, 160 steps; the step that took the piece is not one of them.
	player.wait(59)
	eq(scene.game.hint_slot, -1, "one step short")
	player.wait(1)
	eq(scene.game.hint_slot, 0, "after 10 s of play")


func test_no_control_moves_drops_or_turns_a_piece_while_paused() -> void:
	await _open()
	_take()
	var before := _hand()
	scene.paused = true
	_key(KEY_RIGHT, true)
	_key(KEY_ENTER, true)
	player.axis(JOY_AXIS_LEFT_Y, 1.0)
	player.axis(JOY_AXIS_RIGHT_X, 1.0)
	player.button(JOY_BUTTON_RIGHT_SHOULDER, true)
	_touch(STICK_AT, true)
	_drag(STICK_AT + LEAN)
	_touch(STICK_AT + LEAN, true, 0, true)
	_touch(_middle(scene.pad.turn_cw), true, 1)
	_touch(_middle(scene.pad.grab), true, 2)
	# 1 s: past the 0.4 s after which a held OK turns.
	player.wait(16)
	eq(_hand(), before, "while paused")
	_key(KEY_RIGHT, false)
	_key(KEY_ENTER, false)
	player.axis(JOY_AXIS_LEFT_Y, 0.0)
	player.axis(JOY_AXIS_RIGHT_X, 0.0)
	player.button(JOY_BUTTON_RIGHT_SHOULDER, false)
	for finger in 3:
		_touch(STICK_AT, false, finger)
	scene.paused = false
	player.wait(16)
	eq(_hand(), before, "after it, with all let go")


func test_a_held_ok_let_go_in_the_pause_does_not_drop_the_piece() -> void:
	await _open()
	_take()
	_key(KEY_ENTER, true)
	player.wait(1)
	scene.paused = true
	_key(KEY_ENTER, false)
	player.wait(5)
	scene.paused = false
	player.wait(2)
	eq(scene.game.board.held, 0, "still in hand")
	_key(KEY_ENTER, true)
	_key(KEY_ENTER, false)
	player.wait(1)
	eq(scene.game.board.held, -1, "a new press drops it")


## It counts on from where it stood: the pause adds nothing to the 0.4 s after which it turns.
func test_an_ok_held_over_the_pause_goes_on_as_it_was() -> void:
	await _open()
	_take()
	_key(KEY_ENTER, true)
	player.wait(1)
	scene.paused = true
	player.wait(16)
	scene.paused = false
	player.wait(1)
	eq(scene.game.board.lies[0].angle_deg, 0.0, "0.125 s held, no turn yet")
	_key(KEY_ENTER, false)
	player.wait(1)
	eq(scene.game.board.held, -1, "a short press still drops")


func test_a_grab_pressed_in_the_pause_and_held_past_it_does_nothing() -> void:
	await _open()
	_take()
	scene.paused = true
	_touch(_middle(scene.pad.grab), true)
	_key(KEY_ENTER, true)
	player.wait(2)
	scene.paused = false
	player.wait(16)
	eq([scene.game.board.held, scene.game.board.lies[0].angle_deg], [0, 0.0], "held past it")
	_touch(_middle(scene.pad.grab), false)
	_key(KEY_ENTER, false)
	player.wait(1)
	eq(scene.game.board.held, 0, "let go")


func test_the_count_stops_too() -> void:
	await _open()
	seed(5)
	scene.pick("boat")
	scene.paused = false
	eq(scene.flow.number(), 3, "counting")
	scene.paused = true
	player.wait(80)
	eq([scene.flow.screen, scene.flow.number()], [Flow.Screen.COUNT, 3], "5 s later")


func test_a_new_round_and_leaving_end_the_pause() -> void:
	await _open()
	_take()
	scene.paused = true
	scene.choose()
	eq(scene.paused, false, "leaving")
	scene.paused = true
	_start()
	eq(scene.paused, false, "a new round")
	scene.paused = true
	scene.pick("boat")
	eq(scene.paused, false, "a new pick")
	_take()
	_touch(_middle(scene.pad.grab), true)
	_touch(_middle(scene.pad.grab), false)
	player.wait(1)
	eq(scene.game.board.held, -1, "the controls work again")


## One whole round by the scripted player; all that decides how it ended.
func _whole_round(by: Player) -> Array:
	_start()
	by.finish()
	var lies: Array = []
	for lie in scene.game.board.lies:
		lies.append([lie.state, lie.slot, lie.pos, lie.angle_deg])
	return [scene.game.phase, scene.game.finish_time_s, scene.game.time_left_s, scene.game.placed_order, lies]


func test_a_round_paused_at_ten_moments_ends_the_same() -> void:
	await _open()
	var counted := Pausing.new(scene)
	var plain := _whole_round(counted)
	eq(plain[0], 1, "the script finishes the picture")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var paused := Pausing.new(scene)
	while paused.pauses.size() < PAUSES:
		paused.pauses[rng.randi_range(0, counted.calls - 1)] = rng.randi_range(1, LONGEST_PAUSE)
	eq(_whole_round(paused), plain, "placed pieces and finish time")
	check(paused.paused_steps >= PAUSES, "paused: %d steps" % paused.paused_steps)
