## Finds hosts: start, step with the time passed, read hosts(), stop. A platform's finder extends this, overrides
## _begin, _end and _poll, and reports with _hear and _lose. One that only learns of a host once (found and lost
## events) must report its known hosts again on each poll, or they expire.
extends RefCounted

const FoundHost := preload("res://scripts/join/found_host.gd")
const HostList := preload("res://scripts/join/host_list.gd")

var _list := HostList.new()
var _running := false


func start() -> void:
	if _running:
		return
	_running = true
	_begin()


## Also forgets what was found.
func stop() -> void:
	if not _running:
		return
	_running = false
	_end()
	_list.clear()


func step(delta_ms: int) -> void:
	if not _running:
		return
	# Aged first, so a host heard in this step has its whole time ahead.
	_list.step(delta_ms)
	_poll()


func running() -> bool:
	return _running


func hosts() -> Array[FoundHost]:
	return _list.hosts()


func overflowed() -> bool:
	return _list.overflowed()


func _begin() -> void:
	pass


func _end() -> void:
	pass


func _poll() -> void:
	pass


func _hear(entry: Variant) -> void:
	_list.hear(entry)


func _lose(address: String) -> void:
	_list.lose(address)
