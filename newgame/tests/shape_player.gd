## A scripted player with a gamepad: it mounts nothing and reads only what a player sees on the board. It pushes real
## input events into the scene's viewport and steps the scene itself, counting the steps it played.
extends RefCounted

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
## Exact in binary, so the time played is exactly steps * DT.
const DT := 0.0625
## At full push the pointer goes 48 units a second and the right stick turns 270 degrees a second.
const UNITS_PER_STEP := 3.0
const DEGREES_PER_STEP := 16.875
## More steps than any one move needs.
const TRIES := 80

var scene: Scene
var steps := 0


func _init(of_scene: Scene) -> void:
	scene = of_scene


func button(index: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = down
	scene.get_viewport().push_input(event)


func press(index: JoyButton) -> void:
	button(index, true)
	button(index, false)


func axis(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	scene.get_viewport().push_input(event)


func wait(count: int) -> void:
	for i in count:
		scene._process(DT)


func _step() -> void:
	steps += int(scene.flow.screen == Flow.Screen.PLAY)
	scene._process(DT)


## Pushes the left stick until the point that "from" gives is at "to". The stick's dead zone is 0.1.
func _steer(from: Callable, to: Vector2) -> void:
	for i in TRIES:
		var at: Vector2 = from.call()
		var away := to - at
		if away.length() < 0.01:
			break
		var lean := away.normalized() * (0.1 + 0.9 * minf(away.length() / UNITS_PER_STEP, 1.0))
		axis(JOY_AXIS_LEFT_X, lean.x)
		axis(JOY_AXIS_LEFT_Y, lean.y)
		_step()
	axis(JOY_AXIS_LEFT_X, 0.0)
	axis(JOY_AXIS_LEFT_Y, 0.0)


## Turns the held piece with the right stick, whose dead zone is 0.15.
func _turn(index: int, want_deg: float) -> void:
	for i in TRIES:
		var off := wrapf(want_deg - scene.game.board.lies[index].angle_deg, -180.0, 180.0)
		if absf(off) < 0.5:
			break
		axis(JOY_AXIS_RIGHT_X, signf(off) * (0.15 + 0.85 * minf(absf(off) / DEGREES_PER_STEP, 1.0)))
		_step()
	axis(JOY_AXIS_RIGHT_X, 0.0)


func _ok() -> void:
	_step()
	press(JOY_BUTTON_A)
	_step()


## Picks up whatever lies under the piece still to place, and takes what is in hand to its own target, or for a
## piece with twins to a free one.
func place_one() -> void:
	var board := scene.game.board
	var wanted := 0
	while board.lies[wanted].state == Lie.State.LOCKED:
		wanted += 1
	_steer(func() -> Vector2: return board.pointer, board.lies[wanted].pos)
	_ok()
	if board.held < 0:
		return
	var held := board.held
	var slot := held
	if board.lies.any(func(lie: Lie) -> bool: return lie.slot == held):
		slot = board.nearest_free_slot(held)
	_turn(held, board.puzzle.pieces[slot].target_angle_deg)
	_steer(func() -> Vector2: return board.lies[held].pos, board.target_at(slot))
	_ok()


func finish() -> void:
	for i in 2 * scene.game.board.lies.size():
		if scene.game.phase != Round.Phase.PLAYING:
			break
		place_one()
