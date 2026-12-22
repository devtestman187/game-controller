## A host a finder heard of. An entry comes from another device, so read() checks it field by field and takes only
## a number and two strings from it; other keys are never looked at.
extends RefCounted

const Codec := preload("res://scripts/join/codec.gd")

const MAX_PORT := 65535
const MAX_NAME_CHARS := 24
## A name is the sender's own text, of any length, so only this much of it is ever walked through.
const NAME_CHARS_LOOKED_AT := 256
## From here up, the first number of an IPv4 address means multicast or broadcast, not one device.
const FIRST_GROUP_OCTET := 224
const MAX_OCTET := 255

## IPv4 in its plain form, so two spellings cannot list one device twice.
var address := ""
var port := 0
## Printable ASCII, possibly empty.
var name := ""


## Empty when the entry is good, else the field to refuse it for ("entry" when it has none).
static func bad_field(entry: Variant) -> String:
	if not entry is Dictionary:
		return "entry"
	var fields: Dictionary = entry
	if not _is_address(fields.get("address")):
		return "address"
	if not _is_port(fields.get("port")):
		return "port"
	if not fields.get("name") is String:
		return "name"
	return ""


## Null when the entry is refused.
static func read(entry: Variant) -> RefCounted:
	if bad_field(entry) != "":
		return null
	var fields: Dictionary = entry
	var host := new()
	host.address = fields["address"]
	@warning_ignore("unsafe_call_argument")
	host.port = int(fields["port"])
	@warning_ignore("unsafe_call_argument")
	host.name = _printable(fields["name"])
	return host


static func _is_address(value: Variant) -> bool:
	if not value is String:
		return false
	var text: String = value
	var parts := text.split(".")
	if parts.size() != 4:
		return false
	for part in parts:
		# Writing the number back rejects signs, spaces, leading zeros and anything that is not a number.
		if str(part.to_int()) != part or part.to_int() < 0 or part.to_int() > MAX_OCTET:
			return false
	var first := parts[0].to_int()
	return first > 0 and first < FIRST_GROUP_OCTET


static func _is_port(value: Variant) -> bool:
	if not (value is int or value is float):
		return false
	var number: float = value
	return number >= 1 and number <= MAX_PORT and number == floorf(number)


static func _printable(text: String) -> String:
	var out := ""
	for c: String in text.left(NAME_CHARS_LOOKED_AT):
		var at := c.unicode_at(0)
		if at >= Codec.FIRST_PRINTABLE and at <= Codec.LAST_PRINTABLE:
			out += c
	return out.strip_edges().left(MAX_NAME_CHARS).strip_edges()
