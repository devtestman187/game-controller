## The ending step between a finished picture and the end card: a set length, a skip and a signal when it is over. It
## only takes time: the round is decided before it starts and it changes nothing of it. The picture that comes to life
## is a later step; it is built from what this is handed.
extends Node

signal over

const Done := preload("res://scripts/shape/shape_done.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
## No ending yet: the card comes at once.
const LENGTH_S := 0.0

var length_s: float = LENGTH_S
## The picture of the last ending begun, or null.
var done: Done

var _left_s: float = 0.0
var _running: bool = false


func begin(of_done: Done) -> void:
	done = of_done
	_left_s = length_s
	_running = true
	if _left_s <= 0.0:
		skip()


## A stall counts as one short step, as in the round, so that the ending is not jumped over.
func step(dt_s: float) -> void:
	if not _running:
		return
	_left_s -= clampf(dt_s, 0.0, Constants.MAX_STEP_S)
	if _left_s <= 0.0:
		skip()


## Ends it now; over is sent once for each begin.
func skip() -> void:
	if not _running:
		return
	_running = false
	over.emit()


## Drops it without a word, when its screen is left.
func cancel() -> void:
	_running = false


func _exit_tree() -> void:
	cancel()


## A tap, OK or a pad button. The press is used up here, so it presses nothing on the card that follows.
func _input(event: InputEvent) -> void:
	if _running and _skips(event):
		get_viewport().set_input_as_handled()
		skip()


static func _skips(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		return mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	return event.is_action_pressed("ui_accept")
