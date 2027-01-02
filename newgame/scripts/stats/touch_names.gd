## A player's touch counts as a record holds them: the documented names (docs/play-stats.md, stat_list.gd), times in
## whole milliseconds. The counter, the wire and open.json keep the short keys of touch_count.gd.
extends RefCounted

const MS_PER_S := 1000.0
## Short key to record name, for the counts that only change their name.
const COUNTS: Dictionary[String, String] = {
	"t": "touches", "pr": "presses", "em": "empty", "nm": "near", "so": "slide", "rp": "rapid",
}
## Short key to record name, for seconds per button.
const BUTTON_TIMES: Dictionary[String, String] = {"hs": "pressMs", "hm": "pressMaxMs"}
## Short key to name under "sticks", for the stick's seconds.
const STICK_TIMES: Dictionary[String, String] = {"ss": "touchMs", "se": "fullMs"}


## `touch` by game with the short keys; a new dictionary, what is handed in is not changed.
static func of(touch: Dictionary) -> Dictionary:
	var out := {}
	for name: String in touch:
		var held: Dictionary = touch[name]
		out[name] = _game(held)
	return out


static func _game(short: Dictionary) -> Dictionary:
	var out := {}
	for key: String in COUNTS:
		if short.has(key):
			out[COUNTS[key]] = short[key]
	if short.has("ps"):
		out["activeMs"] = _ms(short["ps"])
	for key: String in BUTTON_TIMES:
		if not short.has(key):
			continue
		var seconds: Dictionary = short[key]
		var times := {}
		for button: String in seconds:
			times[button] = _ms(seconds[button])
		out[BUTTON_TIMES[key]] = times
	var sticks := {}
	for key: String in STICK_TIMES:
		if short.has(key):
			sticks[STICK_TIMES[key]] = _ms(short[key])
	if not sticks.is_empty():
		out["sticks"] = sticks
	return out


static func _ms(seconds: float) -> int:
	return roundi(seconds * MS_PER_S)
