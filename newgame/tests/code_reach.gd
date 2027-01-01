## The coding rule that nothing in scripts/ is there for the tests only: what the game's pages reach, and what nothing in
## the game calls. Every check takes texts without comments (code_text.gd), by path.
extends RefCounted

## What the engine calls by itself on every object; what it calls on its own classes it lists itself (_engine_calls()).
const OBJECT_CALLS: Array[String] = ["_init", "_static_init", "_notification", "_set", "_get", "_get_property_list",
	"_validate_property", "_property_can_revert", "_property_get_revert", "_to_string", "_iter_init", "_iter_next",
	"_iter_get"]

static var _named := RegEx.create_from_string("\"(res://[^\"]+)\"")
static var _function := RegEx.create_from_string("(?m)^[ \\t]*(?:static )?func (\\w+)\\(")
static var _between_words := RegEx.create_from_string("\\W+")


## Every path that `roots` name, straight or over others, and the roots.
static func reached(roots: Array[String], texts: Dictionary[String, String]) -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	for root in roots:
		out[root] = true
	var open := roots.duplicate()
	while not open.is_empty():
		var text: String = texts.get(open.pop_front(), "")
		for path in paths_in(text):
			if not out.has(path):
				out[path] = true
				open.append(path)
	return out


## Every file the text names in a string, as often as it does.
static func paths_in(text: String) -> Array[String]:
	var out: Array[String] = []
	for found in _named.search_all(text):
		out.append(found.get_string(1))
	return out


## Functions of `code` that neither it nor `others` (more text that may call) name again: "<path> <function>". Two of
## the same name count as called when one is: this misses some, and reports none that is used.
static func uncalled(code: Dictionary[String, String], others: String) -> Array[String]:
	# How often a name stands anywhere, less how often it is a function's own.
	var left: Dictionary[String, int] = {}
	var made: Array[PackedStringArray] = []
	for path in code:
		for found in _function.search_all(code[path]):
			var name := found.get_string(1)
			left[name] = left.get(name, 0) - 1
			made.append(PackedStringArray([path, name]))
	for text: String in code.values() + [others]:
		for word in _between_words.sub(text, " ", true).split(" ", false):
			if left.has(word):
				left[word] += 1
	var out: Array[String] = []
	var engine := _engine_calls()
	for each in made:
		if left[each[1]] == 0 and not engine.has(each[1]):
			out.append(" ".join(each))
	return out


## Every function a script may have for the engine to call, whatever it extends.
static func _engine_calls() -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	for name in OBJECT_CALLS:
		out[name] = true
	for kind in ClassDB.get_class_list():
		for method: Dictionary in ClassDB.class_get_method_list(kind, true):
			var flags: int = method.flags
			if flags & METHOD_FLAG_VIRTUAL != 0:
				out[str(method.name)] = true
	return out
