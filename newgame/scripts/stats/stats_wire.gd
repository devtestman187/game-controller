## What a phone knows about its play, made into the messages it sends: the share first, then with a yes the tallies,
## each at most Codec.MAX_BYTES at any numbers. Numbers stop at a fixed most, a text loses what cannot be sent, and an
## entry the host would refuse is left out. Rules only: who sends the messages, and when, is the caller's.
extends RefCounted

const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const Checks := preload("res://scripts/join/stats_checks.gd")


## What the phone knows. What is empty or 0 is not sent.
class Facts:
	var share := false
	## "rally" and "shape" (Message.KIND_*) to a TouchCount.result().
	var touch: Dictionary[String, Dictionary] = {}
	## kind, model, os, screen, install, camera, tilt, stick, floating (stats_checks.gd has their limits).
	var device: Dictionary[String, Variant] = {}
	## {"tries": int, "tookS": float, "failed": {reason: count}}.
	var join: Dictionary[String, Variant] = {}
	var errors := 0
	## 1 to 3; 0 for no answer.
	var fun := 0
	## PingTimes.result().
	var ping: Dictionary[String, int] = {}


## The tallies are numbered from `first_n` up. The host counts a number once, so the caller's next first_n is this one
## plus the size of what came back, and never one used before in this run of the app.
static func messages(facts: Facts, first_n: int) -> Array[Message]:
	var out: Array[Message] = [Message.share(facts.share)]
	if not facts.share:
		return out
	for game in Checks.GAMES:
		if facts.touch.has(game):
			_add_game(out, first_n, game, facts.touch[game])
	_add(out, first_n, Checks.DEVICE, "", facts.device)
	var joined := facts.join.duplicate()
	var failed: Dictionary = joined.get("failed", {})
	joined.erase("failed")
	_add(out, first_n, Checks.JOIN, "", joined)
	_add(out, first_n, Checks.FAIL, "", failed)
	var more := {}
	if facts.errors > 0:
		more["errors"] = facts.errors
	if facts.fun != 0:
		more["fun"] = facts.fun
	_add(out, first_n, Checks.MORE, "", more)
	_add(out, first_n, Checks.PING, "", facts.ping)
	return out


static func _add_game(out: Array[Message], first_n: int, game: String, result: Dictionary) -> void:
	var plain := {}
	for key: String in result:
		if typeof(result[key]) != TYPE_DICTIONARY:
			plain[key] = result[key]
	_add(out, first_n, Checks.PLAY, game, plain)
	for part in Checks.GAME_PARTS:
		if part != Checks.PLAY:
			var map: Dictionary = result.get(part, {})
			_add(out, first_n, part, game, map)


# As many entries a message as fit, sized with the longest number a message can have.
static func _add(out: Array[Message], first_n: int, part: String, mode: String, entries: Dictionary) -> void:
	var held := {}
	for key: String in entries:
		var value: Variant = _cleaned(part, key, entries[key])
		if not Checks.is_entry(part, key, value):
			continue
		held[key] = value
		var sized := Message.tally(Codec.MAX_COUNT, part, mode, held)
		if held.size() > 1 and Codec.encode(sized).length() > Codec.MAX_BYTES:
			held.erase(key)
			# The share is first, so the tallies before this one are the size less 1.
			out.append(Message.tally(first_n + out.size() - 1, part, mode, held))
			held = {key: value}
	if not held.is_empty():
		out.append(Message.tally(first_n + out.size() - 1, part, mode, held))


static func _cleaned(part: String, key: String, value: Variant) -> Variant:
	match typeof(value):
		TYPE_STRING:
			if Checks.DEVICE_TEXT_CHARS.has(key):
				var text: String = value
				return _plain(text).left(Checks.DEVICE_TEXT_CHARS[key])
		TYPE_INT, TYPE_FLOAT:
			# A setting outside its range is no fact at all, and neither is a face there is none of.
			if part == Checks.DEVICE or key == "fun":
				return value
			var number: float = value
			if not is_finite(number):
				return null
			if Checks.SECOND_MAPS.has(part) or Checks.PLAY_SECONDS.has(key) or key == "tookS":
				return snappedf(clampf(number, 0.0, Checks.MOST_SECONDS), 0.01)
			var most := Checks.MOST_COUNT
			if part == Checks.PING:
				most = Checks.MOST_PING_MS
			elif part == Checks.FAIL or key == "tries":
				most = Checks.MOST_TRIES
			return clampi(roundi(number), 0, most)
	return value


static func _plain(text: String) -> String:
	var out := ""
	for i in text.length():
		if Checks.is_plain_char(text.unicode_at(i)):
			out += text[i]
	return out
