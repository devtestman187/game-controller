## The coding rules about what a script does, read from its text: where it saves, what it keeps, what it copies and how
## a test waits. Every check takes texts without comments (code_text.gd) and gives one line per case, path first.
extends RefCounted

const CodeText := preload("res://tests/code_text.gd")
## The one script that saves: beside the old file, then in its place.
const SAVES := "res://scripts/text_file.gd"
## A body of this many lines in two scripts is a copy; shorter ones are alike by chance.
const COPY_LINES := 6
## Types that hold one value and never grow. A Callable is a way to make something, not what was made.
const PLAIN: Array[String] = ["bool", "int", "float", "String", "StringName", "NodePath", "Vector2", "Vector2i",
	"Vector3", "Vector3i", "Vector4", "Rect2", "Color", "Basis", "Transform2D", "Transform3D", "Callable"]

## Any of the engine's ways to open a file, with all that stands between its brackets.
static var _open := RegEx.create_from_string("FileAccess\\.open\\w*(\\((?:[^()]++|(?1))*\\))")
static var _static := RegEx.create_from_string("(?m)^[ \\t]*static var (\\w+)([^\\n]*)$")
static var _wait := RegEx.create_from_string("\\b(create_timer|OS\\.delay_[mu]sec)\\(")
static var _reason := RegEx.create_from_string("# wait: \\S")
static var _preloaded := RegEx.create_from_string("const (\\w+) := preload\\(\"([^\"]+)\"\\)")


## Files opened in any way but for reading, outside text_file.gd.
static func saving(path: String, code: String) -> Array[String]:
	var out: Array[String] = []
	if path == SAVES or not code.contains("FileAccess.open"):
		return out
	var bare := CodeText.without_strings(code)
	for call_found in _open.search_all(bare):
		var values := call_found.get_string(1)
		if not values.contains("FileAccess.READ") or values.contains("WRITE"):
			out.append("%s:%d" % [path, CodeText.line_of(bare, call_found.get_start())])
	return out


## What a script keeps for the run that holds objects or can grow: "<path> <name>" each.
static func stores(path: String, code: String) -> Array[String]:
	var out: Array[String] = []
	if code.contains("static var "):
		for found in _static.search_all(code):
			if not _is_plain(found.get_string(2).strip_edges()):
				out.append("%s %s" % [path, found.get_string(1)])
	return out


## Whether what follows a static variable's name says that it is a number, a text, a place or a function. Anything
## else counts as a store, so that a kind this does not know is asked about.
static func _is_plain(rest: String) -> bool:
	if not rest.begins_with(":="):
		return PLAIN.has(rest.trim_prefix(":").get_slice("=", 0).strip_edges())
	var value := rest.trim_prefix(":=").strip_edges()
	if value.begins_with("func") or value.begins_with("\"") or value.begins_with("-"):
		return true
	return PLAIN.has(value.get_slice("(", 0)) or not (value.contains("(") or value.contains("[") or value.contains("{"))


## The stores that tests/kept_state.gd, or a text like it, names, as stores() writes them.
static func emptied(code: String) -> Array[String]:
	var out: Array[String] = []
	for script in _preloaded.search_all(code):
		var member := RegEx.create_from_string("\\b%s\\.(\\w+)" % script.get_string(1))
		for found in member.search_all(code):
			var store := "%s %s" % [script.get_string(2), found.get_string(1)]
			if not out.has(store):
				out.append(store)
	return out


## Waits for a fixed real time without a reason, "# wait: <reason>" on the line or the one before: the line numbers.
## Takes the text with its comments.
static func bare_waits(text: String) -> Array[int]:
	var out: Array[int] = []
	if _wait.search(text) == null:
		return out
	var lines := text.replace("\r", "").split("\n")
	var code := CodeText.without_strings(CodeText.without_comments("\n".join(lines))).split("\n")
	for i in code.size():
		if _wait.search(code[i]) == null or _reason.search(lines[i]) != null:
			continue
		if i == 0 or not lines[i - 1].strip_edges().begins_with("#") or _reason.search(lines[i - 1]) == null:
			out.append(i + 1)
	return out


## Functions whose bodies are the same text, line for line, in two scripts or more: "<path> <name> = <path> <name>".
static func copies(code: Dictionary[String, String]) -> Array[String]:
	var places: Dictionary[String, PackedStringArray] = {}
	for path in code:
		var bodies := _bodies(code[path])
		for body in bodies:
			if body.count("\n") >= COPY_LINES:
				var owners: PackedStringArray = places.get(body, PackedStringArray())
				owners.append("%s %s" % [path, bodies[body]])
				places[body] = owners
	var out: Array[String] = []
	for body in places:
		var owners := places[body]
		if owners.size() > 1:
			owners.sort()
			out.append(" = ".join(owners))
	return out


## Each function's body, a line break after every line and no empty ones, as if it stood at the edge: body and name.
## Of functions that are the same within one script only the last counts.
static func _bodies(code: String) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	var name := ""
	var edge := 0
	var in_head := false
	var body := PackedStringArray()
	for line in (code + "\nend").split("\n"):
		var words := line.strip_edges()
		if words == "":
			continue
		var indent := line.length() - line.strip_edges(true, false).length()
		if name != "" and not in_head and indent <= edge:
			out["\n".join(body) + "\n"] = name
			name = ""
		if in_head:
			in_head = not words.ends_with(":")
		elif name != "":
			body.append(line.substr(edge).strip_edges(false, true))
		elif words.begins_with("func ") or words.begins_with("static func "):
			name = words.get_slice("func ", 1).get_slice("(", 0)
			edge = indent
			in_head = not words.ends_with(":")
			body.clear()
	return out
