## Every script keeps the coding rules about saving, keeping, copying and waiting, and each check is proven on planted
## text: the bad one is reported with its line, the good one is not.
extends "res://tests/case.gd"

const Habits := preload("res://tests/code_habits.gd")
const CodeText := preload("res://tests/code_text.gd")
const Known := preload("res://tests/known_habits.gd")


func test_comments_go_and_strings_and_line_numbers_stay() -> void:
	eq(CodeText.without_comments("a # b\n\"#c\" # d\n'\\'#'"), "a \n\"#c\" \n'\\'#'", "comments")
	eq(CodeText.without_strings("f(\"a\\\"b\", 'c')"), "f(\"\", \"\")", "strings")
	eq(CodeText.line_of("a\nb\nc", 4), 3, "line")


func test_a_file_is_written_by_text_file_only() -> void:
	var faults: Array[String] = []
	var code := CodeText.game()
	for path in code:
		faults.append_array(Habits.saving(path, code[path]))
	eq(faults, [] as Array[String], "scripts that save in their own way")
	# The check sees the one place that may.
	eq(Habits.saving("other.gd", code[Habits.SAVES]).size(), 1, "text_file.gd under another name")


func test_writing_and_an_unknown_way_to_open_are_reported() -> void:
	eq(Habits.saving("bad.gd", CodeText.planted("saving_bad.gd.txt")),
		["bad.gd:5", "bad.gd:10", "bad.gd:15", "bad.gd:19"] as Array[String], "bad")


func test_reading_is_no_saving() -> void:
	eq(Habits.saving("good.gd", CodeText.planted("saving_good.gd.txt")), [] as Array[String], "good")


func test_a_list_tells_what_is_new_and_what_is_gone() -> void:
	var known: Array[String] = ["a", "b"]
	eq(Known.changes(["b", "a"] as Array[String], known), [] as Array[String], "the same")
	eq(Known.changes(["a", "c"] as Array[String], known),
		["new: c", "gone, take it off the list: b"] as Array[String], "one new, one gone")
	eq(Known.changes(["a", "a", "b"] as Array[String], known), ["new: a"] as Array[String], "a second one")


func test_no_list_is_longer_than_on_the_first_day() -> void:
	var sizes := Known.sizes()
	eq(sizes.keys(), Known.MOST.keys(), "lists with a limit")
	eq(Known.over(sizes, Known.MOST), [] as Array[String], "lists that grew")


func test_a_list_that_grew_is_reported() -> void:
	eq(Known.over({"a": 3, "b": 2} as Dictionary[String, int], {"a": 2, "b": 2} as Dictionary[String, int]),
		["a: 3, at most 2"] as Array[String], "grown")


## Counts the errors: the runner takes one for a failed test, so it does not listen meanwhile.
class Heard extends Logger:
	var errors := 0

	func _log_error(..._what: Array) -> void:
		errors += 1


## Otherwise every check would pass a script it never saw.
func test_a_script_that_cannot_be_read_is_an_error() -> void:
	var heard := Heard.new()
	var runner: Logger = tree.get("_catcher")
	OS.remove_logger(runner)
	OS.add_logger(heard)
	CodeText.text_of("res://tests/no_such_script.gd")
	OS.remove_logger(heard)
	OS.add_logger(runner)
	check(heard.errors > 0, "no error was said")


## Who lets it go is written down for each: tests/kept_state.gd empties it, or the list says why nobody need.
func test_every_store_is_emptied_or_says_why_not() -> void:
	var found: Array[String] = []
	var code := CodeText.game()
	for path in code:
		found.append_array(Habits.stores(path, code[path]))
	check(found.size() > 50, "stores found: %d" % found.size())
	var emptied := Habits.emptied(CodeText.without_comments(FileAccess.get_file_as_string("res://tests/kept_state.gd")))
	check(emptied.size() > 20, "stores emptied: %d" % emptied.size())
	var left: Array[String] = []
	for store in found:
		if not emptied.has(store):
			left.append(store)
	eq(Known.changes(left, Known.NEED_NOT_BE_EMPTIED.keys()), [] as Array[String], "stores nobody empties")
	for store in Known.NEED_NOT_BE_EMPTIED:
		check(Known.NEED_NOT_BE_EMPTIED[store] != "", "a reason for " + store)


func test_what_holds_objects_or_grows_is_a_store() -> void:
	eq(Habits.stores("s.gd", CodeText.planted("stores.gd.txt")), ["s.gd by_name", "s.gd row", "s.gd mesh", "s.gd few",
		"s.gd listed", "s.gd packed", "s.gd found"] as Array[String], "stores")


func test_a_store_is_emptied_when_its_own_script_is_named() -> void:
	eq(Habits.emptied(CodeText.planted("kept_state.gd.txt")),
		["res://scripts/cups.gd _built", "res://scripts/toys.gd _built"] as Array[String], "named")


## A test waits for what it is about, not for a time. Tests, their bases and the measurements alike.
func test_a_wait_for_a_fixed_time_says_why() -> void:
	var found: Array[String] = []
	var texts := CodeText.read("res://tests")
	check(texts.size() > 500, "test scripts read: %d" % texts.size())
	for path in texts:
		for line in Habits.bare_waits(texts[path]):
			found.append(path)
	eq(Known.changes(found, Known.listed(Known.BARE_WAITS)), [] as Array[String], "waits without a reason")


func test_a_wait_without_a_reason_is_reported() -> void:
	eq(Habits.bare_waits(FileAccess.get_file_as_string(CodeText.PLANTED + "waits.gd.txt")), [5, 6, 18, 22] as Array[int],
		"waits")


func test_a_string_over_several_lines_does_not_shift_the_rest() -> void:
	var text := "var a := \"\"\"x\ny\nz\"\"\"\n# wait: a worker makes it.\nOS.delay_msec(5)\nOS.delay_msec(5)\n"
	eq(Habits.bare_waits(text), [6] as Array[int], "waits")


func test_a_list_with_numbers_names_each_path_that_often() -> void:
	eq(Known.listed({"a": 2, "b": 1} as Dictionary[String, int]), ["a", "a", "b"] as Array[String], "listed")


func test_no_script_has_a_copy_of_anothers_function() -> void:
	eq(Known.changes(Habits.copies(CodeText.game()), Known.COPIES), [] as Array[String], "copied functions")


## The same lines under another name or in a class are a copy. Five lines, other words in a string or the same lines
## twice in one script are none.
func test_six_same_lines_in_two_scripts_are_a_copy() -> void:
	var planted: Dictionary[String, String] = {
		"one.gd": CodeText.planted("copies_one.gd.txt"), "other.gd": CodeText.planted("copies_other.gd.txt")}
	eq(Habits.copies(planted), ["one.gd middle = other.gd center"] as Array[String], "copies")
	planted["third.gd"] = planted["one.gd"]
	eq(Habits.copies(planted).has("one.gd middle = other.gd center = third.gd middle"), true, "three of them")
