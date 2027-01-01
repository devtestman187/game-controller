## Makes a record fit the store's limit. Over it, the lap lists go first, then the holds per button; `cut` says what
## went. A record still too long after both is returned as it then is: the sender must not send it.
extends RefCounted

## Bytes of the record's JSON in UTF-8 that the store takes (firebase/firestore.rules).
const MAX_BYTES := 60000
const LAP_KEYS: Array[String] = ["lapS"]
const HOLD_KEYS: Array[String] = ["pressMs", "pressMaxMs"]


static func bytes_of(record: Dictionary) -> int:
	return JSON.stringify(record).to_utf8_buffer().size()


## A copy that fits if the two cuts can make it; the record handed in is not changed.
static func trim(record: Dictionary) -> Dictionary:
	var out := record.duplicate(true)
	var cut: Array[String] = []
	if bytes_of(out) > MAX_BYTES and _drop_laps(out):
		cut.append("laps")
		out["cut"] = cut
	if bytes_of(out) > MAX_BYTES and _drop_holds(out):
		cut.append("holds")
		out["cut"] = cut
	return out


static func _drop_laps(record: Dictionary) -> bool:
	var dropped := false
	for held: Variant in _list(record, "rounds"):
		if held is Dictionary:
			var round_held: Dictionary = held
			for entry: Variant in _list(round_held, "each"):
				dropped = _erase(entry, LAP_KEYS) or dropped
	return dropped


static func _drop_holds(record: Dictionary) -> bool:
	var dropped := false
	for player: Variant in _list(record, "players"):
		if not player is Dictionary:
			continue
		var held: Dictionary = player
		var touch: Variant = held.get("touch")
		if touch is Dictionary:
			var games: Dictionary = touch
			for game: Variant in games.values():
				dropped = _erase(game, HOLD_KEYS) or dropped
	return dropped


static func _list(held: Dictionary, key: String) -> Array:
	var value: Variant = held.get(key)
	if value is Array:
		return value
	return []


static func _erase(entry: Variant, unwanted: Array[String]) -> bool:
	var erased := false
	if entry is Dictionary:
		var held: Dictionary = entry
		for key in unwanted:
			erased = held.erase(key) or erased
	return erased
