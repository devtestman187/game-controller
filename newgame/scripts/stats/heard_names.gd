## Every player name this run has seen, so that none can leave in an error text. party_names.gd notes each name as it
## passes its rules; a name that has left the party stays. Kept in memory only, and safe to use from any thread.
extends RefCounted

static var _lock := Mutex.new()
static var _names: Dictionary[String, bool] = {}


static func note(name: String) -> void:
	if name == "":
		return
	_lock.lock()
	_names[name] = true
	_lock.unlock()


static func all() -> Array[String]:
	_lock.lock()
	var out: Array[String] = []
	out.assign(_names.keys())
	_lock.unlock()
	return out
