## One push of a gamepad's stick counts once. A stick held where a push begins crosses that point again and again, so a
## push ends only when the stick is back near its middle, or is thrown the other way.
extends RefCounted

## Under this share of the stick's way it is at rest; well under the 0.5 where ui_left and ui_right begin.
const REST_SHARE := 0.3

## The way each pad's stick is pushed along each of its axes, -1 or 1; an axis at rest has no entry.
var _held: Dictionary[Vector2i, int] = {}


## -1 (left or up) or 1 (right or down) while the stick is past where a push begins, else 0.
static func way_of(motion: InputEventJoypadMotion) -> int:
	var side := int(motion.is_action_pressed("ui_right")) - int(motion.is_action_pressed("ui_left"))
	return side + int(motion.is_action_pressed("ui_down")) - int(motion.is_action_pressed("ui_up"))


## Hears every move of one of the stick's axes. True when this one is more of a push that already counted.
func repeats(motion: InputEventJoypadMotion) -> bool:
	var way := way_of(motion)
	var axis := Vector2i(motion.device, motion.axis)
	if way == 0:
		if absf(motion.axis_value) < REST_SHARE:
			_held.erase(axis)
		return false
	if _held.get(axis, 0) == way:
		return true
	_held[axis] = way
	return false


## For a menu's `_input`: keeps more of a counted push from the engine's own move of the focus, which takes each
## crossing of the push point for a new push. A page that is not seen hears nothing.
func hold_back(event: InputEvent, page: Control) -> void:
	var motion := event as InputEventJoypadMotion
	if motion != null and page.is_visible_in_tree() and repeats(motion):
		page.get_viewport().set_input_as_handled()


## For when moves may have gone unheard.
func clear() -> void:
	_held.clear()
