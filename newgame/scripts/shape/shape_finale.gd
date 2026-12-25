## The ending step between a finished picture and the end card: a set length, a skip and a signal when it is over. It
## only takes time: the round is decided before it starts and it changes nothing of it. The picture that comes to life
## meanwhile is shape_celebration.gd's.
extends Node

signal over

const Done := preload("res://scripts/shape/shape_done.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Reveal := preload("res://scripts/shape/shape_reveal.gd")
## As long as the reveal takes.
const LENGTH_S := Reveal.LENGTH_S
## A press skips only from here on: a child who is still tapping must not miss the ending.
const SKIP_AFTER_S := 1.2

var length_s: float = LENGTH_S
## While on, every press is left alone: it is for the Pause that lies over the ending.
var paused: bool = false
## The picture of the last ending begun, or null.
var done: Done

var _left_s: float = 0.0
var _running: bool = false
## True between the mouse event Godot makes from a finger, used up here, and that finger's own touch.
var _touch_follows: bool = false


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


## A tap, OK or a pad button. The press is used up here, early or not, so it presses nothing on the card that follows.
## A finger arrives twice, first as a mouse event and then as a touch, and a button takes either: the touch is used up
## too, or it would press what the card has just put under the finger. The finger's lifting ends the wait for it.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var mouse := event as InputEventMouseButton
	if mouse != null and not mouse.pressed:
		_touch_follows = false
	if paused:
		return
	if _touch_follows and touch != null and touch.pressed:
		_touch_follows = false
		get_viewport().set_input_as_handled()
	elif _running and _skips(event):
		get_viewport().set_input_as_handled()
		_touch_follows = event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION
		if length_s - _left_s >= SKIP_AFTER_S:
			skip()


static func _skips(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		return mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch:
		# A long press is a finger that was down already, such as the thumb still on the stick.
		var touch := event as InputEventScreenTouch
		return touch.pressed and not touch.long_press
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	return event.is_action_pressed("ui_accept")
