## One push of a gamepad's stick counts once. A stick held where a push begins crosses that point again and again, so a
## push ends only when the stick is back near its middle, or is thrown the other way.
extends RefCounted

## Under this share of the stick's way it is at rest; well under the 0.5 where ui_left and ui_right begin.
const REST_SHARE := 0.3
## The engine's pad numbers run from 0 to under this (its JOYPADS_MAX); a number with no pad reads as at rest.
const PADS_MOST := 16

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


## For a menu's `_init`: moves go unheard before the page is in the tree and while it is hidden, so on each of these the
## sticks are taken as they stand.
func follow(page: Control) -> void:
	page.tree_entered.connect(take_over)
	page.visibility_changed.connect(take_over)


## Forgets what was counted.
func clear() -> void:
	_held.clear()


## Counts every push that stands now, so that more of it moves nothing; a stick not past the push point counts anew.
func take_over() -> void:
	clear()
	for device in PADS_MOST:
		for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			var stands := InputEventJoypadMotion.new()
			stands.device = device
			stands.axis = axis
			stands.axis_value = Input.get_joy_axis(device, axis)
			repeats(stands)
