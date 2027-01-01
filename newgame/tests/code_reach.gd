## The coding rule that nothing in scripts/ is there for the tests only: what the game's pages reach, and what nothing in
## the game calls. Every check takes texts without comments (code_text.gd), by path.
extends RefCounted

## What the engine calls by itself.
const ENGINE_CALLS: Array[String] = ["_init", "_ready", "_process", "_physics_process", "_enter_tree", "_exit_tree",
	"_notification", "_input", "_unhandled_input", "_gui_input", "_draw", "_to_string", "_get_minimum_size", "_has_point"]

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
	for each in made:
		if left[each[1]] == 0 and not ENGINE_CALLS.has(each[1]):
			out.append(" ".join(each))
	return out
