## The race's inputs turned into one steer: the two halves of the screen (by finger or a held mouse button), arrows and
## A or D, a TV remote's arrows, and a pad's d-pad or left stick. Every finger, key and button is held on its own; a left and a right at once are straight.
## It draws nothing and knows no nodes: the page passes events and notifications.
extends RefCounted

const Steer := preload("res://scripts/rally/steer.gd")

## Stands for the keyboard, the remote and the screen where a pad has its device number, which is never negative.
const KEY_DEVICE := -2
const TOUCH_DEVICE := -3
const MOUSE_DEVICE := -4
## Keeps the stick apart from the button numbers.
const STICK_CODE := 1000
## A stick leaning less than this share of its travel is let go: steering is all or nothing, so a resting or
## slightly tilted thumb must not turn the car.
const STICK_DEAD_ZONE := 0.3

## A remote's arrows arrive as the same keys, or as the d-pad.
const KEYS: Dictionary[Key, Steer.Kind] = {KEY_LEFT: Steer.Kind.LEFT, KEY_A: Steer.Kind.LEFT,
	KEY_RIGHT: Steer.Kind.RIGHT, KEY_D: Steer.Kind.RIGHT}
const BUTTONS: Dictionary[JoyButton, Steer.Kind] = {JOY_BUTTON_DPAD_LEFT: Steer.Kind.LEFT,
	JOY_BUTTON_DPAD_RIGHT: Steer.Kind.RIGHT}
## Notifications after which a lifted finger or key may never be reported.
const FOCUS_LOSSES: Array[int] = [Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT,
	Node.NOTIFICATION_APPLICATION_PAUSED]

## The side a key, pad or mouse newly pressed in the last take(), NONE for any other event; for the play stats.
var tapped := Steer.Kind.NONE

## What is held now, by (device, code).
var _held: Dictionary[Vector2i, Steer.Kind] = {}


func take(event: InputEvent, screen_width_px: float) -> void:
	tapped = Steer.Kind.NONE
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	var motion := event as InputEventJoypadMotion
	if event is InputEventMouse:
		_take_mouse(event as InputEventMouse, screen_width_px)
	elif touch != null:
		_set_held(Vector2i(TOUCH_DEVICE, touch.index), _half(touch.position.x, screen_width_px), touch.pressed)
	elif drag != null:
		# Only a finger already down: after a release, a finger still sliding presses nothing.
		var finger := Vector2i(TOUCH_DEVICE, drag.index)
		if _held.has(finger):
			_held[finger] = _half(drag.position.x, screen_width_px)
	elif key != null and not key.echo and KEYS.has(key.keycode):
		_set_held(Vector2i(KEY_DEVICE, key.keycode), KEYS[key.keycode], key.pressed)
	elif button != null and BUTTONS.has(button.button_index):
		_set_held(Vector2i(button.device, button.button_index), BUTTONS[button.button_index], button.pressed)
	elif motion != null and motion.axis == JOY_AXIS_LEFT_X:
		var side := Steer.Kind.LEFT if motion.axis_value < 0.0 else Steer.Kind.RIGHT
		_set_held(Vector2i(motion.device, STICK_CODE), side, absf(motion.axis_value) >= STICK_DEAD_ZONE)


## What the player's car is told now.
func steer() -> Steer.Kind:
	var sides := _held.values()
	var left := sides.has(Steer.Kind.LEFT)
	if left == sides.has(Steer.Kind.RIGHT):
		return Steer.Kind.NONE
	return Steer.Kind.LEFT if left else Steer.Kind.RIGHT


## Whether a finger holds this side.
func finger_on(side: Steer.Kind) -> bool:
	for source: Vector2i in _held:
		if source.x == TOUCH_DEVICE and _held[source] == side:
			return true
	return false


func release_all() -> void:
	_held.clear()


## An unplugged pad reports no releases.
func drop_device(device: int) -> void:
	for source: Vector2i in _held.keys():
		if source.x == device:
			_held.erase(source)


## Takes the page's notifications.
func note(what: int) -> void:
	if FOCUS_LOSSES.has(what):
		release_all()


# The left button, held, is one more finger. The engine also sends every touch as a mouse event; that one is left out,
# as the touch itself is counted.
func _take_mouse(event: InputEventMouse, screen_width_px: float) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var pointer := Vector2i(MOUSE_DEVICE, 0)
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		_set_held(pointer, _half(click.position.x, screen_width_px), click.pressed)
	elif click == null and _held.has(pointer):
		_held[pointer] = _half(event.position.x, screen_width_px)


static func _half(x_px: float, screen_width_px: float) -> Steer.Kind:
	return Steer.Kind.LEFT if x_px < screen_width_px / 2.0 else Steer.Kind.RIGHT


func _set_held(source: Vector2i, side: Steer.Kind, down: bool) -> void:
	if down:
		# A stick held over says so again and again: only a new side is a new press.
		if source.x != TOUCH_DEVICE and _held.get(source, Steer.Kind.NONE) != side:
			tapped = side
		_held[source] = side
	else:
		_held.erase(source)
