## Join messages to and from the wire: one flat JSON object a packet, {"v":3,"t":<type>, ...that type's fields}.
## A packet comes from another device, so everything in it is checked and it only ever becomes numbers, strings
## and booleans: the engine's object decoders are never used.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const Decoded := preload("res://scripts/join/decoded.gd")
const Names := preload("res://scripts/party/party_names.gd")
const Limits := preload("res://scripts/limits.gd")

const VERSION := 3
## The longest real message, a party's, is under 250 bytes; checked before anything is parsed.
const MAX_BYTES := 256
const SEATS := Limits.SEATS
## 2^31 - 1: a year of 60 messages a second stays under it.
const MAX_COUNT := 2147483647
const MAX_BUTTONS := 255
## Race limits. Cars: the four seats a race can hold. Laps: the longest race a phone is sent.
const RACE_MAX_CARS := Limits.RACE_CARS
const RACE_MAX_LAPS := 99
## Six bolts a lap on the one track, each taken once a lap, over the longest race: 6 x 99. The join layer keeps its
## own copy so it does not depend on the rally track's data.
const RACE_MAX_BOLTS := 594
const RACE_MAX_COLOR := Limits.RACE_CARS - 1
## Party limits. Games: the longest party is 7. Points: three digits, far above 7 games with the last one double.
## Gain: what one game gave, two digits. A turn takes 0 to MAX_COUNT, as it jumps by 1000 on every restored save.
const PARTY_MAX_GAMES := 7
const PARTY_MAX_POINTS := 999
const PARTY_MAX_GAIN := 99
const CODE_DIGITS := 4
const SECRET_CHARS := 32
## A refused field's name is the sender's own text, so it is cut before it can reach a log.
const MAX_NAME_CHARS := 24
const DIGITS := "0123456789"
const HEX_DIGITS := "0123456789abcdef"
## Printable ASCII. No field needs an escape, and escapes can make text the engine prints errors about.
const FIRST_PRINTABLE := 32
const LAST_PRINTABLE := 126
const BACKSLASH := 92
const BLANKS: Array[int] = [9, 10, 13]
## The fields of each type. A join sends "secret" in place of "code" to come back to its seat.
const FIELDS: Dictionary[String, Array] = {
	Message.JOIN: ["code"],
	Message.WELCOME: ["seat", "secret"],
	Message.REFUSED: ["reason"],
	Message.INPUT: ["seq", "x", "y", "buttons"],
	Message.STATE: ["seq", "ack", "got"],
	Message.PING: ["id", "reply"],
	Message.RACE: ["phase", "place", "of", "lap", "laps", "bolts", "color"],
	Message.HELLO: ["name"],
	Message.ASK: ["what", "turn"],
	Message.PARTY: ["turn", "phase", "paused", "lead", "ready", "can_start", "game", "games", "kind", "place", "points",
		"gain", "who"],
	Message.BYE: ["reason"],
}
## These share field names with other types (phase, place, reason) but not their ranges.
const PARTY_TYPES: Array[String] = [Message.HELLO, Message.ASK, Message.PARTY, Message.BYE]


## How many messages were made into text, so a test can tell that none is made only to be thrown away.
static var encodings := 0


static func encode(message: Message) -> String:
	encodings += 1
	var data := {"v": VERSION, "t": message.type}
	for field: String in _fields(message.type, message.secret != ""):
		data[field] = message.get(field)
	return JSON.stringify(data, "", false)


static func decode(packet: PackedByteArray) -> Decoded:
	if packet.size() > MAX_BYTES:
		return _refuse("size")
	if not is_plain(packet):
		return _refuse("bytes")
	var parser := JSON.new()
	if parser.parse(packet.get_string_from_ascii()) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return _refuse("json")
	var data: Dictionary = parser.data
	# The version comes first: another version's fields must not be judged by this one's rules.
	if not _is_whole(data.get("v"), VERSION, VERSION):
		return _refuse("v")
	var kind: Variant = data.get("t")
	if typeof(kind) != TYPE_STRING or not FIELDS.has(kind):
		return _refuse("t")
	return _read(kind, data)


static func _read(kind: String, data: Dictionary) -> Decoded:
	var fields := _fields(kind, data.has("secret") and not data.has("code"))
	for key: String in data:
		if key != "v" and key != "t" and not fields.has(key):
			return _refuse(_shown(key))
	var out := Decoded.new()
	out.message = Message.new()
	out.message.type = kind
	for field: String in fields:
		if not data.has(field) or not _is_valid(kind, field, data[field]):
			return _refuse(field)
		out.message.set(field, data[field])
	var late := _out_of_order(kind, out.message)
	return _refuse(late) if late != "" else out


## A race's place is at most its number of cars, its lap at most its laps, and a party's game at most its games.
## Each is checked against the other field.
static func _out_of_order(kind: String, message: Message) -> String:
	if kind == Message.PARTY and message.game > message.games:
		return "game"
	if kind != Message.RACE:
		return ""
	if message.place > message.of:
		return "place"
	if message.lap > message.laps:
		return "lap"
	return ""


static func _fields(kind: String, by_secret: bool) -> Array:
	return ["secret"] if kind == Message.JOIN and by_secret else FIELDS[kind]


## True when the packet is safe to hand to the parser.
static func is_plain(packet: PackedByteArray) -> bool:
	for byte in packet:
		var printable := byte >= FIRST_PRINTABLE and byte <= LAST_PRINTABLE and byte != BACKSLASH
		if not printable and not BLANKS.has(byte):
			return false
	return true


static func _is_valid(kind: String, field: String, value: Variant) -> bool:
	if PARTY_TYPES.has(kind):
		return _is_valid_party(field, value)
	match field:
		"seat":
			return _is_whole(value, 1, SEATS)
		"seq":
			return _is_whole(value, 1, MAX_COUNT)
		"ack", "got", "id":
			return _is_whole(value, 0, MAX_COUNT)
		"buttons":
			return _is_whole(value, 0, MAX_BUTTONS)
		"x", "y":
			return _is_between(value, -1, 1)
		"reply":
			return typeof(value) == TYPE_BOOL
		"code":
			return _is_made_of(value, CODE_DIGITS, DIGITS)
		"secret":
			return _is_made_of(value, SECRET_CHARS, HEX_DIGITS)
		"reason":
			return typeof(value) == TYPE_STRING and Message.REASONS.has(value)
		"phase":
			return typeof(value) == TYPE_STRING and Message.PHASES.has(value)
		"place", "of":
			return _is_whole(value, 1, RACE_MAX_CARS)
		"lap":
			return _is_whole(value, 0, RACE_MAX_LAPS)
		"laps":
			return _is_whole(value, 1, RACE_MAX_LAPS)
		"bolts":
			return _is_whole(value, 0, RACE_MAX_BOLTS)
		"color":
			return _is_whole(value, 0, RACE_MAX_COLOR)
	return false


## The fields of hello, ask, party and bye.
static func _is_valid_party(field: String, value: Variant) -> bool:
	match field:
		"name":
			return _is_name(value)
		"who":
			return (typeof(value) == TYPE_STRING and value == "") or _is_name(value)
		"what":
			return typeof(value) == TYPE_STRING and Message.WHATS.has(value)
		"turn":
			return _is_whole(value, 0, MAX_COUNT)
		"phase":
			return typeof(value) == TYPE_STRING and Message.PARTY_PHASES.has(value)
		"paused", "lead", "ready", "can_start":
			return typeof(value) == TYPE_BOOL
		"game":
			return _is_whole(value, 0, PARTY_MAX_GAMES)
		"games":
			return _is_whole(value, 1, PARTY_MAX_GAMES)
		"kind":
			return typeof(value) == TYPE_STRING and Message.KINDS.has(value)
		"place":
			return _is_whole(value, 0, SEATS)
		"points":
			return _is_whole(value, 0, PARTY_MAX_POINTS)
		"gain":
			return _is_whole(value, 0, PARTY_MAX_GAIN)
		"reason":
			return typeof(value) == TYPE_STRING and Message.BYE_REASONS.has(value)
	return false


## A name in its wire form, checked with every rule of names.
static func _is_name(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var wire: String = value
	return Names.from_wire(wire) != ""


## Infinity falls outside every range, so it needs no check of its own.
static func _is_between(value: Variant, low: int, high: int) -> bool:
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return false
	return value >= low and value <= high


static func _is_whole(value: Variant, low: int, high: int) -> bool:
	return _is_between(value, low, high) and floorf(value) == value


static func _is_made_of(value: Variant, length: int, allowed: String) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var text: String = value
	if text.length() != length:
		return false
	for character in text:
		if not allowed.contains(character):
			return false
	return true


## Kept to one short line, and never empty: an empty bad field would read as accepted.
static func _shown(key: String) -> String:
	var shown := key.strip_escapes().left(MAX_NAME_CHARS)
	return shown if shown != "" else "?"


static func _refuse(field: String) -> Decoded:
	var out := Decoded.new()
	out.bad_field = field
	return out
