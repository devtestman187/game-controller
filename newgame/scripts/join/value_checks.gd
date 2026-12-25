## The plain checks on a value that came from another device, shared by the codec's checks of each topic.
extends RefCounted

## 2^31 - 1: a year of 60 messages a second stays under it.
const MAX_COUNT := 2147483647


## Infinity falls outside every range, so it needs no check of its own.
static func is_between(value: Variant, low: int, high: int) -> bool:
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return false
	return value >= low and value <= high


static func is_whole(value: Variant, low: int, high: int) -> bool:
	return is_between(value, low, high) and floorf(value) == value


static func is_made_of(value: Variant, length: int, allowed: String) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var text: String = value
	if text.length() != length:
		return false
	for character in text:
		if not allowed.contains(character):
			return false
	return true
