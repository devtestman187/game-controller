## The hosts heard of lately: one per address, in the order first heard, so a list on screen does not reshuffle.
## It is bounded, and a host not heard again for a while is dropped. Time is passed in.
extends RefCounted

const FoundHost := preload("res://scripts/join/found_host.gd")

## One Wi-Fi with more than this many hosts is not a home's; anyone on it can make up entries.
const MAX_HOSTS := 8
const EXPIRE_MS := 5000

var _hosts: Dictionary[String, FoundHost] = {}
## How long ago each address was heard.
var _age_ms: Dictionary[String, int] = {}
## Above 0 while a host was lately turned away for lack of room, so the list is known to be incomplete.
var _overflow_ms := 0


## Returns FoundHost.bad_field(entry): empty when the entry was good, even if there was no room for it.
func hear(entry: Variant) -> String:
	var host: FoundHost = FoundHost.read(entry)
	if host == null:
		return FoundHost.bad_field(entry)
	if not _hosts.has(host.address) and _hosts.size() >= MAX_HOSTS:
		_overflow_ms = EXPIRE_MS
		return ""
	_hosts[host.address] = host
	_age_ms[host.address] = 0
	return ""


func lose(address: String) -> void:
	_hosts.erase(address)
	_age_ms.erase(address)


func step(delta_ms: int) -> void:
	_overflow_ms = maxi(_overflow_ms - delta_ms, 0)
	for address: String in _age_ms.keys():
		_age_ms[address] += delta_ms
		if _age_ms[address] >= EXPIRE_MS:
			lose(address)


func clear() -> void:
	_hosts.clear()
	_age_ms.clear()
	_overflow_ms = 0


func hosts() -> Array[FoundHost]:
	return _hosts.values()


func overflowed() -> bool:
	return _overflow_ms > 0
