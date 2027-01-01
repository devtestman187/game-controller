## The coding rules about what a script does, read from its text: where it saves, what it keeps, what it copies and how
## a test waits. Every check takes texts without comments (code_text.gd) and gives one line per case, path first.
extends RefCounted

const CodeText := preload("res://tests/code_text.gd")
## The one script that saves: beside the old file, then in its place.
const SAVES := "res://scripts/text_file.gd"

## Any of the engine's ways to open a file, with all that stands between its brackets.
static var _open := RegEx.create_from_string("FileAccess\\.open\\w*(\\((?:[^()]++|(?1))*\\))")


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
