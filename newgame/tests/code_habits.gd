## The coding rules about what a script does, read from its text: where it saves, what it keeps, what it copies and how
## a test waits. Every check takes texts without comments (code_text.gd) and gives one line per case, path first.
extends RefCounted

const CodeText := preload("res://tests/code_text.gd")
## The one script that saves: beside the old file, then in its place.
const SAVES := "res://scripts/text_file.gd"
## Types that hold one value and never grow. A Callable is a way to make something, not what was made.
const PLAIN: Array[String] = ["bool", "int", "float", "String", "StringName", "NodePath", "Vector2", "Vector2i",
	"Vector3", "Vector3i", "Vector4", "Rect2", "Color", "Basis", "Transform2D", "Transform3D", "Callable"]

## Any of the engine's ways to open a file, with all that stands between its brackets.
static var _open := RegEx.create_from_string("FileAccess\\.open\\w*(\\((?:[^()]++|(?1))*\\))")
static var _static := RegEx.create_from_string("(?m)^[ \\t]*static var (\\w+)([^\\n]*)$")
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
