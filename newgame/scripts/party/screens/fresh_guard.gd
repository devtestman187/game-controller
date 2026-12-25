## The pages' side of the rule in join/fresh_rule.gd, one for every shell: which events are presses. A shell calls see() with
## the page in front, step() with its picture time, and keeps what swallows() says from the GUI; press() asks for one
## that is no input event (the system's Back).
extends "res://scripts/join/fresh_rule.gd"


## A finger, the mouse's button, OK, Back or Escape, or a pad's button going down. A pad's directions only move the
## focus, and a release presses nothing by itself.
static func is_press(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	var click := event as InputEventMouseButton
	if click != null:
		return click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	var touch := event as InputEventScreenTouch
	if touch != null:
		return touch.pressed
	var pad := event as InputEventJoypadButton
	if pad != null:
		var direction := pad.button_index >= JOY_BUTTON_DPAD_UP and pad.button_index <= JOY_BUTTON_DPAD_RIGHT
		return pad.pressed and not direction
	return event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")


## True when this event is a press that is to do nothing.
func swallows(event: InputEvent) -> bool:
	return is_press(event) and press()
