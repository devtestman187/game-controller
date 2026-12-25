## One push of a gamepad's stick counts once. A stick held where a push begins crosses that point again and again, so a
## push ends only when the stick is back near its middle, or is thrown the other way.
extends RefCounted

## Under this share of the stick's way it is at rest; well under the 0.5 where ui_left and ui_right begin.
const REST_SHARE := 0.3

## The way each pad's stick is pushed, -1 or 1; a pad at rest has no entry.
var _held: Dictionary[int, int] = {}


## -1 or 1 while the stick is past where a push begins, else 0.
static func way_of(motion: InputEventJoypadMotion) -> int:
	return int(motion.is_action_pressed("ui_right")) - int(motion.is_action_pressed("ui_left"))


## Hears every move of the stick's left and right. True when this one is more of a push that already counted.
func repeats(motion: InputEventJoypadMotion) -> bool:
	var way := way_of(motion)
	if way == 0:
		if absf(motion.axis_value) < REST_SHARE:
			_held.erase(motion.device)
		return false
	if _held.get(motion.device, 0) == way:
		return true
	_held[motion.device] = way
	return false


## For when moves may have gone unheard.
func clear() -> void:
	_held.clear()
