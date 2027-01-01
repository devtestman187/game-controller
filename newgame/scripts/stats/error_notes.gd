## The game's own script errors. They are counted for the play stats whatever was answered. Only with a crash yes, in a
## build that can send reports, the first of a run are written for the app to send, every player name replaced. The
## engine calls this from several threads. It never prints and reads no node.
extends Logger

const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const HeardNames := preload("res://scripts/stats/heard_names.gd")
const TextFile := preload("res://scripts/text_file.gd")

## The most lines one run writes: one fault that repeats says enough.
const MOST := 20
const HIDDEN := "[name]"
## Stands in for a hidden name until all are found, so that no later name is looked for inside HIDDEN. No name has it.
const MARK := "\u0001"
## The apostrophe a keyboard may type; names keep the straight one.
const CURLY := "\u2019"

## Where the app looks for the lines; tests replace it.
static var default_path := "user://errors.jsonl"

var path: String

var _can_crash: bool
var _lock := Mutex.new()
var _count := 0
var _written := 0
## The answer as of `_seen` answers, so that an error without a yes opens no file.
var _yes := false
var _seen := -1
var _busy := false


func _init(can_crash: bool, file_path: String = default_path) -> void:
	_can_crash = can_crash
	path = file_path
	if can_crash:
		_may_write()


func count() -> int:
	_lock.lock()
	var out := _count
	_lock.unlock()
	return out


# The engine fixes this override's 8 values, over the limit of 5 parameters, so they are taken as one list:
# function, file, line, code, rationale, editor_notify, error_type, script_backtraces.
func _log_error(...what: Array) -> void:
	var kind: int = what[6]
	if kind != ERROR_TYPE_SCRIPT:
		return
	_lock.lock()
	# The lock lets its own thread in again: an error made while writing one is not written inside it.
	if not _busy:
		_busy = true
		_count += 1
		if _can_crash and _written < MOST and _may_write():
			var rationale: String = what[4]
			var text: String = rationale if rationale != "" else str(what[3])
			var script: String = what[1]
			var line: int = what[2]
			_append(text, script, line)
		_busy = false
	_lock.unlock()


func _may_write() -> bool:
	var changes := SharingFile.changes
	if _seen != changes:
		_seen = changes
		_yes = SharingFile.new().may_crash()
	return _yes


## Added in place, as the app empties the file in place.
func _append(text: String, script: String, line: int) -> void:
	var forms := _name_forms()
	var held := {"text": _hidden(text, forms), "script": _hidden(script, forms), "line": line}
	if TextFile.add_line(path, JSON.stringify(held)):
		_written += 1


## Each name as written, with a curly apostrophe, and as it goes over the network; the longest first.
static func _name_forms() -> Array[String]:
	var out: Array[String] = []
	for name in HeardNames.all():
		out.append_array([name, name.replace("'", CURLY), Marshalls.utf8_to_base64(name)])
	out.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	return out


static func _hidden(text: String, forms: Array[String]) -> String:
	var out := text
	for form in forms:
		out = out.replacen(form, MARK)
	return out.replace(MARK, HIDDEN)
