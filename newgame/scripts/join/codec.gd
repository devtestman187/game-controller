## Join messages to and from the wire: one flat JSON object a packet, {"v":7,"t":<type>, ...that type's fields}.
## A packet comes from another device, so everything in it is checked and it only ever becomes numbers, strings
## and booleans, and for a tally one flat dictionary of those: the engine's object decoders are never used. The party's
## fields are checked in party_checks.gd, the play stats' in stats_checks.gd.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const Decoded := preload("res://scripts/join/decoded.gd")
const Values := preload("res://scripts/join/value_checks.gd")
const Party := preload("res://scripts/join/party_checks.gd")
const Stats := preload("res://scripts/join/stats_checks.gd")
const Limits := preload("res://scripts/limits.gd")

const VERSION := 7
## Every message is under this (a party's is the longest); checked before anything is parsed.
const MAX_BYTES := 256
const SEATS := Limits.SEATS
const MAX_COUNT := Values.MAX_COUNT
const MAX_BUTTONS := 255
## A saved party holds only what a party message can carry.
const PARTY_MAX_POINTS := Party.PARTY_MAX_POINTS
const PARTY_MAX_GAIN := Party.PARTY_MAX_GAIN
## What a race message takes: a car and a color a seat. A race itself holds Limits.RACE_CARS today, so a sender
## reads that one. Laps: the longest race a phone is sent.
const RACE_MAX_CARS := Limits.SEATS
const RACE_MAX_LAPS := 99
## Six bolts a lap on the one track, each taken once a lap, over the longest race: 6 x 99. The join layer keeps its
## own copy so it does not depend on the rally track's data.
const RACE_MAX_BOLTS := 594
const RACE_MAX_COLOR := Limits.PLAYER_COLORS - 1
## A hand's piece color as 0xRRGGBB, at most white.
const MAX_RGB := 0xFFFFFF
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
		"gain", "who", "wc", "ws", "colors"],
	Message.BYE: ["reason"],
	Message.LOOK: ["color", "hat", "animal", "face"],
	Message.LOOKS: ["color", "hat", "animal", "face", "heads", "animals", "faces", "picks"],
	Message.LOT: ["count", "won", "floors", "group"],
	Message.HAND: ["phase", "holding", "side", "rgb", "heavy"],
	Message.SHARE: ["yes"],
	Message.TALLY: ["n", "part", "mode", "data"],
}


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
	if not Values.is_whole(data.get("v"), VERSION, VERSION):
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
	Party.fall_back(kind, data)
	var out := Decoded.new()
	out.message = Message.new()
	out.message.type = kind
	for field: String in fields:
		if not data.has(field) or not _is_valid(kind, field, data[field]):
			return _refuse(field)
		out.message.set(field, data[field])
	var late := _out_of_order(kind, out.message)
	return _refuse(late) if late != "" else out


## A race's place is at most its number of cars and its lap at most its laps. Each is checked against the other
## field; the party's and the town's such pairs are in party_checks.gd.
static func _out_of_order(kind: String, message: Message) -> String:
	if Party.TYPES.has(kind):
		return Party.out_of_order(message)
	if Stats.TYPES.has(kind):
		return Stats.out_of_order(message)
	if kind != Message.RACE:
		return ""
	if message.place > message.of:
		return "place"
	if message.lap > message.laps:
		return "lap"
	return ""


static func _fields(kind: String, by_secret: bool) -> Array:
	return ["secret"] if kind == Message.JOIN and by_secret else FIELDS[kind]


## Whether the packet starts as this version's share or tally does, so that a wrong one can be dropped without ending
## the connection. Only the start is looked at: it may be too long or no message at all.
static func is_stats(packet: PackedByteArray) -> bool:
	for kind: String in Stats.TYPES:
		var start := ('{"v":%d,"t":"%s",' % [VERSION, kind]).to_ascii_buffer()
		if packet.slice(0, start.size()) == start:
			return true
	return false


## True when the packet is safe to hand to the parser.
static func is_plain(packet: PackedByteArray) -> bool:
	for byte in packet:
		var printable := byte >= FIRST_PRINTABLE and byte <= LAST_PRINTABLE and byte != BACKSLASH
		if not printable and not BLANKS.has(byte):
			return false
	return true


static func _is_valid(kind: String, field: String, value: Variant) -> bool:
	if Party.TYPES.has(kind):
		return Party.is_valid(field, value)
	if Stats.TYPES.has(kind):
		return Stats.is_valid(field, value)
	match field:
		"seat":
			return Values.is_whole(value, 1, SEATS)
		"seq":
			return Values.is_whole(value, 1, MAX_COUNT)
		"ack", "got", "id":
			return Values.is_whole(value, 0, MAX_COUNT)
		"buttons":
			return Values.is_whole(value, 0, MAX_BUTTONS)
		"x", "y":
			return Values.is_between(value, -1, 1)
		"reply":
			return typeof(value) == TYPE_BOOL
		"code":
			return Values.is_made_of(value, CODE_DIGITS, DIGITS)
		"secret":
			return Values.is_made_of(value, SECRET_CHARS, HEX_DIGITS)
		"reason":
			return typeof(value) == TYPE_STRING and Message.REASONS.has(value)
		"phase":
			return typeof(value) == TYPE_STRING and Message.PHASES.has(value)
		"place", "of":
			return Values.is_whole(value, 1, RACE_MAX_CARS)
		"lap":
			return Values.is_whole(value, 0, RACE_MAX_LAPS)
		"laps":
			return Values.is_whole(value, 1, RACE_MAX_LAPS)
		"bolts":
			return Values.is_whole(value, 0, RACE_MAX_BOLTS)
		"color":
			return Values.is_whole(value, 0, RACE_MAX_COLOR)
	return _is_valid_hand(field, value)


## The fields of a hand, but for its phase, which is one of a race's.
static func _is_valid_hand(field: String, value: Variant) -> bool:
	match field:
		"holding":
			return typeof(value) == TYPE_BOOL
		"side":
			return Values.is_whole(value, Message.SIDE_LEFT, Message.SIDE_RIGHT)
		"rgb":
			return Values.is_whole(value, 0, MAX_RGB)
		"heavy":
			return Values.is_whole(value, Message.HEAVY_LIGHT, Message.HEAVY_HEAVY)
	return false


## Kept to one short line, and never empty: an empty bad field would read as accepted.
static func _shown(key: String) -> String:
	var shown := key.strip_escapes().left(MAX_NAME_CHARS)
	return shown if shown != "" else "?"


static func _refuse(field: String) -> Decoded:
	var out := Decoded.new()
	out.bad_field = field
	return out
