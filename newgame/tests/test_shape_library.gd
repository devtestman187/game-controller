## The puzzle library of today's Shape Race, copied unchanged: every file, every puzzle in the index, the template.
extends "res://tests/case.gd"

const Loader := preload("res://scripts/shape/shape_loader.gd")

const CR := 13
const LF := 10
## 18 puzzles, the template, the schema and the index.
const FILE_COUNT := 21
## Puzzle id and its piece count, in the order of today's index.json, counted by hand in each file.
const LIBRARY: Array[Array] = [
	["house", 4], ["rocket", 5], ["tree", 4], ["sun", 4], ["fish", 5], ["snowman", 5],
	["boat", 8], ["car", 9], ["robot", 9], ["train", 9], ["castle", 9], ["butterfly", 8],
	["dragon", 10], ["windmill", 11], ["lighthouse", 11], ["dinosaur", 10], ["tractor", 10], ["tower", 10],
]


## The originals sit beside the project folder, so this needs a checkout of the repository.
func _originals() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../packages/puzzle_game/puzzles").simplify_path()


func _json_names(dir: String) -> Array[String]:
	var names: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".json"):
			names.append(file)
	names.sort()
	return names


## Git checks text out with CRLF on some machines and LF on others; the stored file has LF.
func _stored_bytes(path: String) -> PackedByteArray:
	var bytes := FileAccess.get_file_as_bytes(path)
	var out := PackedByteArray()
	for i in bytes.size():
		if bytes[i] != CR or i + 1 >= bytes.size() or bytes[i + 1] != LF:
			out.append(bytes[i])
	return out


func test_every_original_file_has_a_copy_with_the_same_bytes() -> void:
	var names := _json_names(_originals())
	eq(names.size(), FILE_COUNT, "original files")
	eq(_json_names(Loader.DATA_DIR), names, "copied files")
	for file in names:
		var want := _stored_bytes(_originals().path_join(file))
		var got := _stored_bytes(Loader.DATA_DIR + file)
		check(not want.is_empty() and got == want, "%s: got %d bytes, want %d equal bytes" % [file, got.size(), want.size()])


func test_the_loader_lists_the_18_puzzles_of_the_index() -> void:
	var want: Array[String] = []
	for entry in LIBRARY:
		want.append(entry[0])
	var loader := Loader.new()
	eq(loader.library_ids(), want, "ids")
	eq(loader.error, "", "error")


func test_every_puzzle_in_the_library_loads_with_all_its_pieces() -> void:
	for entry in LIBRARY:
		var id: String = entry[0]
		var loader := Loader.new()
		var puzzle := loader.load_puzzle(id)
		eq(loader.error, "", id + " error")
		eq(0 if puzzle == null else puzzle.pieces.size(), entry[1], id + " piece count")


## The template is what a new puzzle starts from: not in the index, so never offered, but itself a valid puzzle
## under the id "template".
func test_the_template_is_not_offered_and_is_a_valid_puzzle() -> void:
	var loader := Loader.new()
	var ids := loader.library_ids()
	eq(ids.size(), LIBRARY.size(), "library size")
	check(not ids.has("template") and not ids.has("_template"), "the template is not offered")
	var puzzle := loader.parse(FileAccess.get_file_as_string(Loader.DATA_DIR + "_template.json"), "template")
	eq(loader.error, "", "error")
	eq(0 if puzzle == null else puzzle.pieces.size(), 4, "template piece count")


func test_a_broken_index_is_named() -> void:
	for text: String in ["[]", "{}", "{\"puzzles\": []}", "{\"puzzles\": [\"a\", 2]}", "{\"puzzles\": [\"\"]}"]:
		var loader := Loader.new()
		eq(loader.parse_index(text), [] as Array[String], text + " ids")
		eq(loader.error, "index: want a list of puzzle ids under \"puzzles\"", text + " error")


## The words of today's level_header.dart. A newer file may hold fields this build does not know, so the format
## is judged first.
func test_a_newer_format_is_refused_in_todays_words() -> void:
	var loader := Loader.new()
	check(loader.parse("{\"format\": 2, \"new field\": 1}", "tiny") == null, "no puzzle")
	eq(loader.error,
		"This puzzle is format 2; this build reads format 1. Update the app, or save the puzzle in format 1.", "error")
