## The size and typing limits of the coding rules (lines a file, lines a function, parameters, types), read from a
## script's text. A function is its "func" line through the last line of its body; lambdas count inside the function
## that holds them.
extends RefCounted

const SCRIPT_LINES := 400
## A script with more lines than this is split before anything is added to it.
const ROOM_LINES := 370
const TEST_LINES := 500
const FUNC_LINES := 40
const PARAMS := 5


## One line per broken limit: path, line, what and how much.
static func check_text(path: String, text: String, is_test: bool) -> Array[String]:
	var faults: Array[String] = []
	var lines := _lines(text)
	var limit := TEST_LINES if is_test else SCRIPT_LINES
	if lines.size() > limit:
		faults.append("%s:%d file: %d lines, limit %d" % [path, lines.size(), lines.size(), limit])
	var code := PackedStringArray()
	for line in lines:
		code.append(_bare(line))
	for i in code.size():
		var head := code[i].strip_edges()
		if head.begins_with("func ") or head.begins_with("static func "):
			_check_function(path, code, i, faults)
	return faults


static func line_count(text: String) -> int:
	return _lines(text).size()


static func _lines(text: String) -> PackedStringArray:
	return text.replace("\r", "").trim_suffix("\n").split("\n")


## Scripts over ROOM_LINES, of which `full` names the ones that were so before and how long each was. Those may shrink
## and not grow, and no other may join them.
static func room(lengths: Dictionary[String, int], full: Dictionary[String, int]) -> Array[String]:
	var faults: Array[String] = []
	for path in lengths:
		if lengths[path] > ROOM_LINES and not full.has(path):
			faults.append("%s: %d lines, split it before it passes %d" % [path, lengths[path], ROOM_LINES])
		elif lengths[path] > full.get(path, ROOM_LINES):
			faults.append("%s: %d lines, it had %d" % [path, lengths[path], full[path]])
	for path in full:
		if lengths.get(path, 0) <= ROOM_LINES:
			faults.append("%s: no longer over %d, take it off the list" % [path, ROOM_LINES])
	return faults


## Whether scripts() enters the folder: hidden folders (the engine's cache) are not entered, and res://build is
## skipped because git ignores it and throwaway probes live there, never shipped.
static func walks(folder: String) -> bool:
	return not folder.get_file().begins_with(".") and folder != "res://build"


## Every .gd file under the folder, in the folders walks() allows.
static func scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		if walks(dir.path_join(sub)):
			out.append_array(scripts(dir.path_join(sub)))
	return out


## The line without its comment and without what its strings hold, so that brackets and colons can be counted.
static func _bare(line: String) -> String:
	if not line.contains("\"") and not line.contains("'"):
		return line.get_slice("#", 0)
	var out := ""
	var quote := ""
	var escaped := false
	for i in line.length():
		var c := line[i]
		if escaped:
			escaped = false
		elif quote != "":
			if c == "\\":
				escaped = true
			elif c == quote:
				quote = ""
				out += c
		elif c == "#":
			break
		else:
			if c == "\"" or c == "'":
				quote = c
			out += c
	return out


## How many brackets the text opens, less how many it closes.
static func _depth(text: String) -> int:
	return text.count("(") + text.count("[") + text.count("{") - text.count(")") - text.count("]") - text.count("}")


static func _indent(line: String) -> int:
	return line.length() - line.strip_edges(true, false).length()


static func _check_function(path: String, code: PackedStringArray, start: int, faults: Array[String]) -> void:
	var head := ""
	var head_done := false
	var depth := 0
	var last := start
	for i in range(start, code.size()):
		var line := code[i]
		var empty := line.strip_edges() == ""
		if i > start and depth == 0 and not empty and _indent(line) <= _indent(code[start]):
			break
		depth += _depth(line)
		if not head_done:
			head += line.strip_edges() + " "
			head_done = depth == 0
		if not empty:
			last = i
	var at := "%s:%d %s" % [path, start + 1, head.get_slice("func ", 1).get_slice("(", 0)]
	var length := last - start + 1
	if length > FUNC_LINES:
		faults.append("%s: %d lines, limit %d" % [at, length, FUNC_LINES])
	_check_head(at, head, faults)


static func _check_head(at: String, head: String, faults: Array[String]) -> void:
	var params: Array[String] = []
	var one := ""
	var depth := 0
	var i := head.find("(")
	while i < head.length():
		var c := head[i]
		depth += _depth(c)
		if depth == 0:
			break
		if depth == 1 and c == ",":
			params.append(one)
			one = ""
		elif not (depth == 1 and c == "("):
			one += c
		i += 1
	params.append(one)
	params = params.filter(func(p: String) -> bool: return p.strip_edges() != "")
	if params.size() > PARAMS:
		faults.append("%s: %d parameters, limit %d" % [at, params.size(), PARAMS])
	for p in params:
		# ":=" infers a type, so a colon before the first "=" is enough.
		if not p.get_slice("=", 0).contains(":") and not p.contains(":="):
			faults.append("%s: parameter %s has no type" % [at, p.get_slice("=", 0).strip_edges()])
	if not head.substr(i).contains("->"):
		faults.append("%s: no return type" % at)
