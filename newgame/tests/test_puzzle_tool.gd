## The puzzle tool's new and check, on a small library copied under build/, never on the real data.
extends "res://tests/case.gd"

const Cli := preload("res://tools/puzzle_cli.gd")
const Models := preload("res://scripts/shape/shape_models.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Colors := preload("res://scripts/shape/rules/rules_colors.gd")
const DATA := "res://data/shape/"
const FinishedModels := preload("res://scripts/shape/shape_finished_models.gd")
const NOTE := "note: no finished model of their own, a plain one is made from the pieces: "
## Under build/, which git ignores.
const DIR := "res://build/puzzle-tool-test"
const TEMPLATE := """{
  "id": "template",
  "name": "Template",
  "level": "easy",
  "notes": "kept",
  "pieces": []
}
"""
## Its own zoom: the picture plus 1 unit is 42 wide and the tray 44, so 464.038 px / 86 = 5.396 px per unit (as in
## test_shape_fit.gd). Diameter 4 x 5.396 / (160 / 25.4 px per mm) = 3.43 mm; the search stops just under, at 3.4.
const TINY := """{"id": "tiny", "name": "Tiny", "level": "easy", "pieces": [
{"id": "base", "shape": {"rect": [40, 24]}, "color": "blue", "at": [40, 40]},
{"id": "dot", "shape": {"circle": 2}, "color": "green", "at": [40, 26]}]}"""

var _out: Array[String] = []


func _write(name: String, text: String) -> void:
	var file := FileAccess.open(DIR.path_join(name), FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read(name: String) -> String:
	return FileAccess.get_file_as_string(DIR.path_join(name))


func _fresh(files: Dictionary[String, String]) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(old))
	for name: String in files:
		_write(name, files[name])


## Levels only are read by new, so these three hold nothing else.
func _three_levels() -> void:
	_fresh({"_template.json": TEMPLATE, "index.json": "{\"puzzles\": [\"a\", \"b\", \"c\"]}\n",
		"a.json": "{\"level\": \"easy\"}", "b.json": "{\"level\": \"medium\"}", "c.json": "{\"level\": \"hard\"}"})


## tree and tower pass every rule (the pinned library test). The copies are named plaintree and plaintower: tree and
## tower now have finished models, so under their own ids they would not be noted as missing one. Each copy's id is
## rewritten to match its file name, as TINY does with "stray".
func _clean_library(extra: Dictionary[String, String], listed: Array[String]) -> void:
	var files: Dictionary[String, String] = {}
	for id: String in ["tree", "tower"]:
		var text := FileAccess.get_file_as_string(DATA + id + ".json")
		files["plain" + id + ".json"] = text.replace("\"id\": \"" + id + "\"", "\"id\": \"plain" + id + "\"")
	files.merge(extra)
	files["index.json"] = JSON.stringify({"puzzles": ["plaintree", "plaintower"] + listed})
	_fresh(files)


func _run(args: Array[String]) -> int:
	_out.clear()
	return Cli.run(PackedStringArray(args), DIR, _out)


func _said(part: String) -> bool:
	return _out.any(func(line: String) -> bool: return line.contains(part))


func test_new_copies_the_template_with_id_name_and_level() -> void:
	_three_levels()
	eq(_run(["new", "cat-face", "--level", "medium"]), 0, "exit")
	eq(_read("cat-face.json"), TEMPLATE.replace("\"template\"", "\"cat-face\"")
		.replace("\"Template\"", "\"Cat Face\"").replace("\"easy\"", "\"medium\""), "file")
	check(_said("after the last medium puzzle in index.json."), "says where: %s" % [_out])


func test_new_takes_a_name() -> void:
	_three_levels()
	eq(_run(["new", "owl", "--level=hard", "--name=Night Owl"]), 0, "exit")
	check(_read("owl.json").contains("\"name\": \"Night Owl\""), "name: " + _read("owl.json"))


func test_new_lists_the_id_after_the_last_of_its_level() -> void:
	_three_levels()
	eq(_run(["new", "d", "--level", "easy"]), 0, "exit")
	eq(_read("index.json"), "{\"puzzles\": [\"a\", \"d\", \"b\", \"c\"]}\n", "index")


func test_new_refuses_a_bad_id() -> void:
	_three_levels()
	eq(_run(["new", "Cat", "--level", "easy"]), 1, "exit")
	check(_said("\"Cat\" is not a puzzle id: use lower case letters, digits and hyphens, like \"cat-face\""),
		"words: %s" % [_out])
	eq(DirAccess.get_files_at(DIR).size(), 5, "nothing written")


func test_new_refuses_a_used_id() -> void:
	_three_levels()
	eq(_run(["new", "b", "--level", "easy"]), 1, "exit")
	check(_said("puzzle b already exists: "), "words: %s" % [_out])
	eq(_read("b.json"), "{\"level\": \"medium\"}", "file kept")


func test_new_refuses_an_id_the_index_already_lists() -> void:
	_three_levels()
	_write("index.json", "{\"puzzles\": [\"gone\"]}\n")
	eq(_run(["new", "gone", "--level", "easy"]), 1, "exit")
	check(_said("index.json already lists \"gone\""), "words: %s" % [_out])
	check(not FileAccess.file_exists(DIR.path_join("gone.json")), "no file")


func test_new_wants_a_known_level() -> void:
	_three_levels()
	eq(_run(["new", "d"]), 64, "no level: exit")
	check(_said("A new puzzle needs --level easy, --level medium or --level hard."), "words: %s" % [_out])
	eq(_run(["new", "d", "--level", "huge"]), 1, "wrong level: exit")
	check(_said("\"huge\" is not a level: use easy or medium or hard"), "words: %s" % [_out])
	eq(_run(["new", "d", "--size", "2"]), 64, "unknown argument: exit")
	check(not FileAccess.file_exists(DIR.path_join("d.json")), "no file")


func test_check_passes_a_clean_library() -> void:
	_clean_library({}, [])
	eq(_run(["check"]), 0, "exit: %s" % [_out])
	eq(_out, [NOTE + "plaintree, plaintower", "PASS: 2 puzzles, no issues"] as Array[String], "lines")


func test_check_of_one_id_notes_only_its_missing_model() -> void:
	_clean_library({}, [])
	eq(_run(["check", "plaintower"]), 0, "exit")
	eq(_out, [NOTE + "plaintower", "PASS: plaintower, no issues"] as Array[String], "lines")


func test_a_puzzle_with_a_model_is_not_noted() -> void:
	eq(FinishedModels.missing(["windmill", "no such puzzle"]), ["no such puzzle"] as Array[String], "without a model")


func test_check_prints_a_size_issue_and_fails() -> void:
	_clean_library({"tiny.json": TINY}, ["tiny"])
	eq(_run(["check"]), 1, "exit")
	check(_said("tiny/dot: 3.4"), "size: %s" % [_out])


func test_check_prints_load_errors_and_goes_on() -> void:
	_clean_library({"broken.json": "{", "odd.json": TINY.replace("\"tiny\"", "\"odd\"").replace("\"name\"", "\"nom\""),
		"tiny.json": TINY}, ["broken", "odd", "tiny"])
	eq(_run(["check"]), 1, "exit")
	check(_said("broken: file: not a JSON object"), "bad JSON: %s" % [_out])
	check(_said("odd: nom: unknown field"), "unknown field: %s" % [_out])
	check(_said("tiny/dot: 3.4"), "the next puzzle is still checked")


func test_check_reports_an_unlisted_file() -> void:
	_clean_library({"stray.json": TINY.replace("\"tiny\"", "\"stray\"")}, [])
	eq(_run(["check"]), 1, "exit")
	check(_said("puzzles/stray.json is not listed in index.json."), "words: %s" % [_out])


func test_check_of_one_id_leaves_out_the_others() -> void:
	_clean_library({"tiny.json": TINY, "broken.json": "{"}, ["tiny", "broken"])
	eq(_run(["check", "plaintree"]), 0, "clean one: %s" % [_out])
	eq(_run(["check", "tiny"]), 1, "tiny one")
	check(_said("tiny/dot: 3.4") and not _said("broken"), "only its own: %s" % [_out])
	eq(_run(["check", "broken"]), 1, "broken one")


func test_check_of_an_unknown_id_says_where_to_look() -> void:
	_clean_library({}, [])
	eq(_run(["check", "nope"]), 2, "exit")
	# Named from the repository's root, as a person would open it.
	var shown := "newgame/build/puzzle-tool-test"
	check(_said("No puzzle at %s/nope.json (see the list in %s/index.json)." % [shown, shown]), "words: %s" % [_out])


func test_check_fails_on_a_broken_index() -> void:
	_clean_library({}, [])
	_write("index.json", "[]")
	eq(_run(["check"]), 1, "exit")
	check(_said("index: want a list of puzzle ids"), "words: %s" % [_out])


func test_wrong_arguments_print_the_usage() -> void:
	_clean_library({}, [])
	eq(_run(["check", "plaintree", "plaintower"]), 2, "two ids")
	eq(_run(["frob"]), 2, "unknown command")
	eq(_run([]), 2, "nothing")
	check(_said("usage:"), "usage")


func test_the_board_can_be_drawn_in_the_night_color() -> void:
	var mesh := Models.board_mesh(Puzzle.new(), StandardMaterial3D.new(), Colors.NIGHT_STAND_IN)
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var want := Colors.NIGHT_STAND_IN
	check(colors.size() > 0 and Array(colors).all(func(c: Color) -> bool:
		return absf(c.r - want.r) + absf(c.g - want.g) + absf(c.b - want.b) < 0.02),
		"plate %s, want %s" % [colors[0], want])
