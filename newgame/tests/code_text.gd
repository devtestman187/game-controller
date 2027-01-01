## The scripts' texts as the checks of the coding rules read them: every file once, without its comments or its strings.
extends RefCounted

const Rules := preload("res://tests/code_rules.gd")
## A probe of whoever runs this project; git does not know it.
const PROBE := "test_zz"
const PLANTED := "res://tests/fixtures/rules/"
## The game has about 650 scripts.
const GAME_LEAST := 500
const STRING := "\"\"\"[\\s\\S]*?\"\"\"|\"(?:\\\\.|[^\"\\\\\\n])*\"|'(?:\\\\.|[^'\\\\\\n])*'"

static var _comment := RegEx.create_from_string("(" + STRING + ")|#[^\\n]*")
static var _string := RegEx.create_from_string(STRING)
static var _game: Dictionary[String, String] = {}


## Path and text of every script under the folder, as it stands in the file.
static func read(folder: String) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	for path in Rules.scripts(folder):
		if not path.get_file().begins_with(PROBE):
			out[path] = text_of(path)
	return out


## An empty text is an error: every check would pass it unseen.
static func text_of(path: String) -> String:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		push_error("nothing read from " + path)
	return text.replace("\r", "")


## The game's own scripts without comments, read once a run. A test that finds none there has nothing to check.
static func game() -> Dictionary[String, String]:
	if _game.is_empty():
		_game = read("res://scripts")
		for path in _game:
			_game[path] = without_comments(_game[path])
		if _game.size() < GAME_LEAST:
			push_error("only %d scripts read" % _game.size())
	return _game


## A planted script without comments. The files end in .gd.txt, so that Godot does not load them.
static func planted(file: String) -> String:
	return without_comments(text_of(PLANTED + file))


## The lines keep their numbers; what strings hold stays, a "#" in one too.
static func without_comments(text: String) -> String:
	return _comment.sub(text, "$1", true) if text.contains("#") else text


## Of a text without comments: every string is an empty one. The lines keep their numbers, after a string over several
## lines too.
static func without_strings(text: String) -> String:
	if not text.contains("\"\"\"") and not text.contains("'''"):
		return _string.sub(text, "\"\"", true)
	var out := PackedStringArray()
	var from := 0
	for found in _string.search_all(text):
		out.append(text.substr(from, found.get_start() - from) + "\"\"" + "\n".repeat(found.get_string().count("\n")))
		from = found.get_end()
	out.append(text.substr(from))
	return "".join(out)


static func line_of(text: String, at: int) -> int:
	return text.left(at).count("\n") + 1
