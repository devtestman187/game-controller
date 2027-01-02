## The players of one party's record: what is watched on the party (time here, drops, leaving) and what is handed in.
## The state is plain data, so that it is saved with the unfinished record.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const TouchNames := preload("res://scripts/stats/touch_names.gd")

## Handed-in keys that go into the record as they are. "share" and "local" are judged; anything else is dropped.
const PASSED: Array[String] = ["install", "device", "touch", "join", "errors", "fun", "ping", "settings"]

## By the player's number as text: {look, connected_ms, drops, here, left_ms}.
var state: Dictionary = {}


func step(party: Party, delta_ms: int, at_ms: int) -> void:
	for player in party.players:
		var key := str(player.number)
		if not state.has(key):
			state[key] = {"connected_ms": 0, "drops": 0, "here": player.here, "left_ms": -1, "look": {}}
		var held: Dictionary = state[key]
		var was: bool = held["here"]
		if was and not player.here:
			held["drops"] = int(held["drops"]) + 1
			# The time before this picture, in which they were already gone.
			held["left_ms"] = at_ms - delta_ms
		if player.here:
			held["connected_ms"] = int(held["connected_ms"]) + delta_ms
			held["left_ms"] = -1
		held["here"] = player.here
		var look: Dictionary = held["look"]
		look["animal"] = player.look.animal
		look["face"] = player.look.face
		look["hat"] = player.look.hat


## One player's counts start anew.
func reset(number: int) -> void:
	var held: Dictionary = state.get(str(number), {})
	if held.is_empty():
		return
	held["connected_ms"] = 0
	held["drops"] = 0
	held["left_ms"] = -1


func numbers() -> PackedInt32Array:
	var out := PackedInt32Array()
	for key: String in state:
		out.append(key.to_int())
	return out


## The record's entries. `handed`: by number. `all_local`: a party alone. `own`: the settings of the host device.
func entries(handed: Dictionary[int, Dictionary], all_local: bool, allowed: bool, own: Dictionary) -> Array:
	var out: Array = []
	for number in numbers():
		var held: Dictionary = state[str(number)]
		var given: Dictionary = handed.get(number, {})
		var local := all_local or _is_true(given.get("local"))
		var connected: int = held["connected_ms"]
		var entry := {
			"player": number, "share": allowed if local else _is_true(given.get("share")), "look": held["look"],
			"connectedS": snappedf(connected / 1000.0, 0.01), "drops": held["drops"], "touch": {},
		}
		var left: int = held["left_ms"]
		if left >= 0:
			entry["leftS"] = snappedf(left / 1000.0, 0.01)
		if local:
			entry["local"] = true
			entry["settings"] = own
		for key in PASSED:
			if given.has(key):
				entry[key] = given[key]
		# Converted here only: `handed` (and so open.json) keeps the short keys.
		var touch: Dictionary = entry["touch"]
		entry["touch"] = TouchNames.of(touch)
		out.append(entry)
	return out


static func _is_true(value: Variant) -> bool:
	return typeof(value) == TYPE_BOOL and value == true
