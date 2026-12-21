## Picks the address a player types: a private IPv4 one, the only kind a phone on the same Wi-Fi can use. Home
## routers mostly give 192.168, and 172.16-31 is often a virtual adapter, so they are taken in that order.
extends RefCounted


## `found` is every address of the device. Empty when none is private.
static func pick(found: PackedStringArray) -> String:
	var best := ""
	var best_rank := -1
	for address in found:
		var rank := _rank(address)
		if rank >= 0 and (best_rank < 0 or rank < best_rank):
			best = address
			best_rank = rank
	return best


## 0 is the likeliest to be the Wi-Fi's; -1 is not a private IPv4 address. The numbers are RFC 1918's ranges.
static func _rank(address: String) -> int:
	var parts := address.split(".")
	if parts.size() != 4:
		return -1
	for part in parts:
		if not part.is_valid_int() or part.to_int() < 0 or part.to_int() > 255:
			return -1
	var first := parts[0].to_int()
	var second := parts[1].to_int()
	if first == 192 and second == 168:
		return 0
	if first == 10:
		return 1
	if first == 172 and second >= 16 and second <= 31:
		return 2
	return -1
