## When a press counts on a page of the party, one rule for every shell. A page that has just come up, or was just
## uncovered, takes no press for a moment, and a press also has to come after a pause from the last one that was
## swallowed: so neither a child's second press nor steady tapping runs on through the pages. A shell calls see() with
## the page in front, step() with its picture time, and keeps what swallows() says from the GUI.
extends RefCounted

## A page's wait: long enough for a second press meant for the page before.
const FRESH_S := 0.5
## The least time after a swallowed press; a child who keeps tapping never gets past it.
const QUIET_S := 0.3
## The end page's wait: the champion is always seen.
const END_FRESH_S := 1.5
## Sums of picture times are not exact.
const SLACK_S := 0.001

## The page in front, by instance id; 0 where nothing is guarded.
var _front_id := 0
var _wait_s := 0.0
var _since_swallowed_s := QUIET_S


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


## `front` is the page a press would land on, or null where every press counts (a running game, the steering page).
## One that was not in front before starts its wait.
func see(front: Object, wait_s: float = FRESH_S) -> void:
	var id := 0 if front == null else front.get_instance_id()
	if id == _front_id:
		return
	_front_id = id
	_wait_s = wait_s


func step(delta_s: float) -> void:
	_wait_s -= delta_s
	_since_swallowed_s += delta_s


## Asks about one press, for one that is no input event (the system's Back): true when it is to do nothing.
func press() -> bool:
	if _front_id == 0 or (_wait_s <= SLACK_S and _since_swallowed_s >= QUIET_S - SLACK_S):
		return false
	_since_swallowed_s = 0.0
	return true


## True when this event is a press that is to do nothing.
func swallows(event: InputEvent) -> bool:
	return is_press(event) and press()
