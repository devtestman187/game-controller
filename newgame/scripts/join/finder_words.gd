## The words on the air for finding a host: a phone asks QUESTION, a host answers one flat JSON object. A packet
## comes from another device, so it is checked before and after parsing, and the engine's object decoders are
## never used.
extends RefCounted

const Codec := preload("res://scripts/join/codec.gd")
const FoundHost := preload("res://scripts/join/found_host.gd")
const LocalAddress := preload("res://scripts/join/local_address.gd")

const QUESTION := "TPQ1"
const KIND := "tp-host"
const VERSION := 1
## The longest real answer is 52 bytes (the longest kind is "Computer"); checked before anything is parsed.
const MAX_BYTES := 96
const FIELDS: Array[String] = ["t", "v", "port", "name"]
## The kinds a host calls itself. Any other name is refused when it is read, so a host's free text never gets further.
const KINDS: Array[String] = ["TV", "Phone", "Computer"]
## Would need an escape in JSON, and a packet with a backslash is refused.
const ESCAPED := "\"\\"


static func is_question(packet: PackedByteArray) -> bool:
	return packet == QUESTION.to_ascii_buffer()


## `name` is the kind of device, never anything about a person. Empty when the port is out of range.
static func make_answer(port: int, name: String) -> PackedByteArray:
	if port < 1 or port > FoundHost.MAX_PORT:
		return PackedByteArray()
	var data := {"t": KIND, "v": VERSION, "port": port, "name": _sendable(name)}
	return JSON.stringify(data, "", false).to_ascii_buffer()


## The entry {address, port, name} for a finder, or empty when the packet or its sender is refused.
static func read_answer(packet: PackedByteArray, sender: String, loopback_ok := false) -> Dictionary[String, Variant]:
	if not is_private(sender, loopback_ok) or packet.size() > MAX_BYTES or not Codec.is_plain(packet):
		return {}
	var parser := JSON.new()
	if parser.parse(packet.get_string_from_ascii()) != OK or not parser.data is Dictionary:
		return {}
	var data: Dictionary = parser.data
	if not _is_answer(data):
		return {}
	var port: float = data["port"]
	return {"address": sender, "port": int(port), "name": data["name"]}


static func is_private(address: String, loopback_ok := false) -> bool:
	return LocalAddress.private_rank(address) >= 0 or (loopback_ok and LocalAddress.is_loopback(address))


## Exactly the answer's fields, each of its own type and range: the count rules out any other field.
static func _is_answer(data: Dictionary) -> bool:
	if data.size() != FIELDS.size() or not data.has_all(FIELDS):
		return false
	# Types are asked first: comparing values of two types is an engine error.
	if not data["t"] is String or data["t"] != KIND or not data["v"] is float or data["v"] != VERSION:
		return false
	if not data["port"] is float or not data["name"] is String:
		return false
	var port: float = data["port"]
	var name: String = data["name"]
	return port >= 1 and port <= FoundHost.MAX_PORT and port == floorf(port) and KINDS.has(name)


## The name as it may go on the air: printable ASCII without escapes, at most 24 characters.
static func _sendable(name: String) -> String:
	var out := ""
	for character in name:
		var at := character.unicode_at(0)
		if at >= Codec.FIRST_PRINTABLE and at <= Codec.LAST_PRINTABLE and not ESCAPED.contains(character):
			out += character
	return out.left(FoundHost.MAX_NAME_CHARS)
