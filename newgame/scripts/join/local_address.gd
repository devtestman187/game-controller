## Picks the address a player types: a private IPv4 one, the only kind a phone on the same Wi-Fi can use. Home
## routers mostly give 192.168, and 172.16-31 is often a virtual adapter, so they are taken in that order.
extends RefCounted


## `found` is every address of the device. Empty when none is private.
static func pick(found: PackedStringArray) -> String:
	var best := ""
	var best_rank := -1
	for address in found:
		var rank := private_rank(address)
		if rank >= 0 and (best_rank < 0 or rank < best_rank):
			best = address
			best_rank = rank
	return best


## The last part of an address: what a player types in place of all of it, on the same network. "" for "".
static func join_number(address: String) -> String:
	return address.get_slice(".", 3)


## 0 is the likeliest to be the Wi-Fi's; -1 is not a private IPv4 address. The numbers are RFC 1918's ranges.
static func private_rank(address: String) -> int:
	var numbers := _numbers(address)
	if numbers.is_empty():
		return -1
	var first := numbers[0]
	var second := numbers[1]
	if first == 192 and second == 168:
		return 0
	if first == 10:
		return 1
	if first == 172 and second >= 16 and second <= 31:
		return 2
	return -1


## 127/8, the device itself: of use only to tests on one machine.
static func is_loopback(address: String) -> bool:
	var numbers := _numbers(address)
	return not numbers.is_empty() and numbers[0] == 127


## The 4 numbers of an IPv4 address; empty when it is not one.
static func _numbers(address: String) -> PackedInt32Array:
	var parts := address.split(".")
	if parts.size() != 4:
		return PackedInt32Array()
	var numbers := PackedInt32Array()
	for part in parts:
		if not part.is_valid_int() or part.to_int() < 0 or part.to_int() > 255:
			return PackedInt32Array()
		numbers.append(part.to_int())
	return numbers
