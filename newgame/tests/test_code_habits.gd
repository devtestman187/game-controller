## Every script keeps the coding rules about saving, keeping, copying and waiting, and each check is proven on planted
## text: the bad one is reported with its line, the good one is not.
extends "res://tests/case.gd"

const Habits := preload("res://tests/code_habits.gd")
const CodeText := preload("res://tests/code_text.gd")
const PLANTED := "res://tests/fixtures/rules/"

## Read once for all tests of this file: path and text without comments.
static var _game: Dictionary[String, String] = {}


func _scripts() -> Dictionary[String, String]:
	if _game.is_empty():
		_game = CodeText.read("res://scripts")
		for path in _game:
			_game[path] = CodeText.without_comments(_game[path])
	check(_game.size() > 500, "scripts read: %d" % _game.size())
	return _game


func _planted(fixture: String) -> String:
	var text := FileAccess.get_file_as_string(PLANTED + fixture).replace("\r", "")
	check(text != "", "planted file read: " + fixture)
	return CodeText.without_comments(text)


func test_comments_go_and_strings_and_line_numbers_stay() -> void:
	eq(CodeText.without_comments("a # b\n\"#c\" # d\n'\\'#'"), "a \n\"#c\" \n'\\'#'", "comments")
	eq(CodeText.without_strings("f(\"a\\\"b\", 'c')"), "f(\"\", \"\")", "strings")
	eq(CodeText.line_of("a\nb\nc", 4), 3, "line")


func test_a_file_is_written_by_text_file_only() -> void:
	var faults: Array[String] = []
	var code := _scripts()
	for path in code:
		faults.append_array(Habits.saving(path, code[path]))
	eq(faults, [] as Array[String], "scripts that save in their own way")
	# The check sees the one place that may.
	eq(Habits.saving("other.gd", code[Habits.SAVES]).size(), 1, "text_file.gd under another name")


func test_writing_and_an_unknown_way_to_open_are_reported() -> void:
	eq(Habits.saving("bad.gd", _planted("saving_bad.gd.txt")),
		["bad.gd:5", "bad.gd:10", "bad.gd:15", "bad.gd:19"] as Array[String], "bad")


func test_reading_is_no_saving() -> void:
	eq(Habits.saving("good.gd", _planted("saving_good.gd.txt")), [] as Array[String], "good")
