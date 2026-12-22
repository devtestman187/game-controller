## The race's seed: a stable 32-bit FNV-1a hash, the same number on every run and platform.
extends RefCounted

const FNV_OFFSET := 0x811c9dc5
const FNV_PRIME := 0x01000193
const LOW_32_BITS := 0xffffffff


## Hashes the UTF-16 code units of `text`, as the Dart race does. A 32-bit value times the 25-bit prime stays inside
## the engine's 64-bit int, so nothing overflows before the mask.
static func rally_hash(text: String) -> int:
	var units := text.to_utf16_buffer()
	var h := FNV_OFFSET
	for at in range(0, units.size(), 2):
		h ^= units.decode_u16(at)
		h = (h * FNV_PRIME) & LOW_32_BITS
	return h


static func race_seed(track_id: String, race_round: int) -> int:
	return rally_hash("%s:%d" % [track_id, race_round])
