## The codec's checks of the play stats messages, share and tally, and the lists and limits both ends read. A tally's
## data is one flat dictionary of numbers, booleans and short plain texts, checked entry by entry for its part.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const Values := preload("res://scripts/join/value_checks.gd")
const Touch := preload("res://scripts/stats/touch_limits.gd")

const TYPES: Array[String] = [Message.SHARE, Message.TALLY]
const GAMES: Array[String] = [Message.KIND_RALLY, Message.KIND_SHAPE]

## The parts of one game's touch counts, named as TouchCount.result()'s keys, but for "play": its plain numbers.
const PLAY := "play"
const COUNT_MAPS: Array[String] = ["pr", "em", "nm", "so", "rp"]
const SECOND_MAPS: Array[String] = ["hs", "hm"]
const PLAY_SECONDS: Array[String] = ["ss", "se", "ps"]
const GAME_PARTS: Array[String] = [PLAY, "pr", "hs", "hm", "em", "nm", "so", "rp"]
## The parts that belong to no game.
const DEVICE := "device"
const JOIN := "join"
const FAIL := "fail"
const MORE := "more"
const PING := "ping"
const OTHER_PARTS: Array[String] = [DEVICE, JOIN, FAIL, MORE, PING]

## Why a join failed is one of Message.REASONS, or this: JoinClient.LOST, which the codec cannot read from the client
## that reads the codec.
const LOST := "lost"
const DEVICE_KINDS: Array[String] = ["phone", "tablet", "tv", "pc"]
const DEVICE_TEXT_CHARS: Dictionary[String, int] = {"model": 40, "os": 32, "screen": 16}
## The most of each setting: a camera's number, a tilt in degrees, a stick size in percent.
const SETTING_MOST: Dictionary[String, int] = {"camera": 9, "tilt": 90, "stick": 500}
const INSTALL_KEY := "install"
const INSTALL_CHARS := 32
const HEX_DIGITS := "0123456789abcdef"
const BUTTON_CHARS := "abcdefghijklmnopqrstuvwxyz0123456789_"
const MAX_BUTTON_NAME := 16
const MOST_COUNT := Touch.MOST_COUNT
const MOST_SECONDS := Touch.MOST_SECONDS
const MOST_TRIES := 1000
const MOST_PING_MS := 5000
## "Was that fun?": the plain face to the big smile.
const FUN_LEAST := 1
const FUN_MOST := 3


static func is_valid(field: String, value: Variant) -> bool:
	match field:
		"yes":
			return typeof(value) == TYPE_BOOL
		"n":
			return Values.is_whole(value, 1, Values.MAX_COUNT)
		"part":
			return typeof(value) == TYPE_STRING and (GAME_PARTS.has(value) or OTHER_PARTS.has(value))
		"mode":
			return typeof(value) == TYPE_STRING and (value == "" or GAMES.has(value))
		"data":
			if typeof(value) != TYPE_DICTIONARY:
				return false
			var data: Dictionary = value
			return not data.is_empty()
	return false


## What depends on the part: whether it names a game, and its entries. The field that is wrong, or "".
static func out_of_order(message: Message) -> String:
	if message.type != Message.TALLY:
		return ""
	if GAME_PARTS.has(message.part) != (message.mode != ""):
		return "mode"
	for key: String in message.data:
		if not is_entry(message.part, key, message.data[key]):
			return "data"
	return ""


static func is_entry(part: String, key: String, value: Variant) -> bool:
	if part == PLAY:
		if key == "t":
			return Values.is_whole(value, 0, MOST_COUNT)
		return PLAY_SECONDS.has(key) and _is_seconds(value)
	if part == "em":
		return _is_cell(key) and Values.is_whole(value, 0, MOST_COUNT)
	if COUNT_MAPS.has(part):
		return _is_button(key) and Values.is_whole(value, 0, MOST_COUNT)
	if SECOND_MAPS.has(part):
		return _is_button(key) and _is_seconds(value)
	return _is_other_entry(part, key, value)


static func _is_other_entry(part: String, key: String, value: Variant) -> bool:
	match part:
		DEVICE:
			return _is_device_entry(key, value)
		JOIN:
			if key == "tries":
				return Values.is_whole(value, 0, MOST_TRIES)
			return key == "tookS" and _is_seconds(value)
		FAIL:
			return (key == LOST or Message.REASONS.has(key)) and Values.is_whole(value, 0, MOST_TRIES)
		MORE:
			if key == "errors":
				return Values.is_whole(value, 0, MOST_COUNT)
			return key == "fun" and Values.is_whole(value, FUN_LEAST, FUN_MOST)
		PING:
			return (key == "median" or key == "p95") and Values.is_whole(value, 0, MOST_PING_MS)
	return false


static func _is_device_entry(key: String, value: Variant) -> bool:
	if DEVICE_TEXT_CHARS.has(key):
		return _is_plain_text(value, DEVICE_TEXT_CHARS[key])
	if SETTING_MOST.has(key):
		return Values.is_whole(value, 0, SETTING_MOST[key])
	match key:
		"kind":
			return typeof(value) == TYPE_STRING and DEVICE_KINDS.has(value)
		INSTALL_KEY:
			return Values.is_made_of(value, INSTALL_CHARS, HEX_DIGITS)
		"floating":
			return typeof(value) == TYPE_BOOL
	return false


static func _is_seconds(value: Variant) -> bool:
	return Values.is_between(value, 0, int(MOST_SECONDS))


static func _is_button(key: String) -> bool:
	return key.length() <= MAX_BUTTON_NAME and Values.is_made_of(key, maxi(key.length(), 1), BUTTON_CHARS)


## "column,row" of TouchCount's grid.
static func _is_cell(key: String) -> bool:
	var at := key.split(",")
	if at.size() != 2 or not at[0].is_valid_int() or not at[1].is_valid_int():
		return false
	var column := at[0].to_int()
	var row := at[1].to_int()
	return key == "%d,%d" % [column, row] and column >= 0 and column < Touch.GRID_COLUMNS \
			and row >= 0 and row < Touch.GRID_ROWS


## Printable ASCII that needs no escape: the codec takes no backslash.
static func is_plain_char(code: int) -> bool:
	return code >= 32 and code <= 126 and code != 34 and code != 92


static func _is_plain_text(value: Variant, most: int) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var text: String = value
	if text.length() > most:
		return false
	for i in text.length():
		if not is_plain_char(text.unicode_at(i)):
			return false
	return true
