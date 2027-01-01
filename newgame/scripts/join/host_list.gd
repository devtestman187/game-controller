## The hosts heard of lately: one per address, in the order first heard, so a list on screen does not reshuffle.
## It is bounded, and a host not heard again for a while is dropped. Time is passed in.
extends RefCounted

const FoundHost := preload("res://scripts/join/found_host.gd")

## One Wi-Fi with more than this many hosts is not a home's; anyone on it can make up entries.
const MAX_HOSTS := 8
const EXPIRE_MS := 5000

## Goes up when hosts() or overflowed() would say something else than before, so that a page draws the list only then.
var revision := 0

var _hosts: Dictionary[String, FoundHost] = {}
## How long ago each address was heard.
var _age_ms: Dictionary[String, int] = {}
## Above 0 while a host was lately turned away for lack of room, so the list is known to be incomplete.
var _overflow_ms := 0


## An entry that is no host's changes nothing, and a new host for which there is no room only marks the list.
func hear(entry: Variant) -> void:
	var host: FoundHost = FoundHost.read(entry)
	if host == null:
		return
	var known: FoundHost = _hosts.get(host.address)
	if known == null and _hosts.size() >= MAX_HOSTS:
		_set_overflow(EXPIRE_MS)
		return
	if known == null or known.port != host.port or known.name != host.name:
		revision += 1
	_hosts[host.address] = host
	_age_ms[host.address] = 0


func lose(address: String) -> void:
	if _hosts.erase(address):
		revision += 1
	_age_ms.erase(address)


func step(delta_ms: int) -> void:
	_set_overflow(maxi(_overflow_ms - delta_ms, 0))
	for address: String in _age_ms.keys():
		_age_ms[address] += delta_ms
		if _age_ms[address] >= EXPIRE_MS:
			lose(address)


func clear() -> void:
	revision += 1
	_hosts.clear()
	_age_ms.clear()
	_overflow_ms = 0


func hosts() -> Array[FoundHost]:
	return _hosts.values()


func overflowed() -> bool:
	return _overflow_ms > 0


func _set_overflow(left_ms: int) -> void:
	if (left_ms > 0) != overflowed():
		revision += 1
	_overflow_ms = left_ms
