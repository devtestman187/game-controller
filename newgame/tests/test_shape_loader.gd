## A wrong or missing field gives an error that names it. Each test breaks one field of a small valid puzzle.
extends "res://tests/case.gd"

const Loader := preload("res://scripts/shape/shape_loader.gd")
## Puzzle files for the fallback tests: house.json is broken, boat.json is missing, windmill.json is good.
const FILES := "res://tests/shape_files/"


func _good() -> Dictionary:
	return {"id": "tiny", "name": "Tiny", "level": "easy", "pieces": [
		{"id": "a", "shape": {"circle": 5}, "color": "red", "at": [10, 20]},
		{"id": "b", "shape": {"rect": [4, 6]}, "color": "#112233", "at": [30, 40]},
	]}


func _piece(data: Dictionary, index: int) -> Dictionary:
	var pieces: Array = data["pieces"]
	return pieces[index]


func _rejects(data: Variant, want: String) -> void:
	var loader := Loader.new()
	var puzzle := loader.parse(JSON.stringify(data), "tiny")
	eq(loader.error, want, "error")
	check(puzzle == null, want + ": a broken file gives no puzzle")


func _rejects_piece(key: String, value: Variant, want: String) -> void:
	var data := _good()
	_piece(data, 1)[key] = value
	_rejects(data, want)


func test_the_small_puzzle_is_valid() -> void:
	var loader := Loader.new()
	var puzzle := loader.parse(JSON.stringify(_good()), "tiny")
	eq(loader.error, "", "error")
	check(puzzle != null and puzzle.pieces.size() == 2, "two pieces")


func test_every_optional_field_is_accepted() -> void:
	var data := _good()
	data.merge({"$schema": "puzzle.schema.json", "format": 1, "notes": "a note"})
	_piece(data, 0).merge({"kind": "dot", "angle": 45, "rotated": true, "big": true})
	var loader := Loader.new()
	var puzzle := loader.parse(JSON.stringify(data), "tiny")
	eq(loader.error, "", "error")
	check(puzzle != null and puzzle.pieces[0].kind == "dot", "kind read")


## puzzle.schema.json sets no least length on these two.
func test_empty_notes_and_schema_are_accepted() -> void:
	var data := _good()
	data.merge({"$schema": "", "notes": ""})
	var loader := Loader.new()
	var puzzle := loader.parse(JSON.stringify(data), "tiny")
	eq(loader.error, "", "error")
	check(puzzle != null, "puzzle")


func test_text_that_is_not_an_object_is_refused() -> void:
	_rejects([1], "file: not a JSON object")
	var loader := Loader.new()
	check(loader.parse("{\"id\": ", "tiny") == null, "half a file gives no puzzle")
	eq(loader.error, "file: not a JSON object", "half a file")


func test_a_file_that_is_not_there_is_named() -> void:
	var loader := Loader.new()
	check(loader.load_puzzle("nothing") == null, "no puzzle")
	eq(loader.error, "file: cannot read res://data/shape/nothing.json", "error")


func test_each_missing_puzzle_field_is_named() -> void:
	for key: String in ["id", "name", "level", "pieces"]:
		var data := _good()
		data.erase(key)
		_rejects(data, key + ": missing")


func test_each_missing_piece_field_is_named() -> void:
	for key: String in ["id", "shape", "color", "at"]:
		var data := _good()
		_piece(data, 1).erase(key)
		_rejects(data, "pieces[1].%s: missing" % key)


func test_wrong_puzzle_fields_are_named() -> void:
	var cases: Array[Array] = [
		["id", 3, "id: want text"],
		["id", "other", "id: want \"tiny\""],
		["name", "", "name: want text"],
		["level", "huge", "level: want easy, medium or hard"],
		["format", 2, "This puzzle is format 2; this build reads format 1. Update the app, or save the puzzle in format 1."],
		["format", "1", "format: want 1"],
		["notes", 4, "notes: want text"],
		["pieces", [], "pieces: want a list of at least 1 piece"],
		["pieces", "a", "pieces: want a list of at least 1 piece"],
		["pieces", [7], "pieces[0]: want an object"],
		["colour", "red", "colour: unknown field"],
	]
	for case: Array in cases:
		var data := _good()
		var key: String = case[0]
		data[key] = case[1]
		var want: String = case[2]
		_rejects(data, want)


func test_wrong_piece_fields_are_named() -> void:
	_rejects_piece("id", "", "pieces[1].id: want text")
	_rejects_piece("id", "a", "pieces[1].id: already used")
	_rejects_piece("kind", 2, "pieces[1].kind: want text")
	_rejects_piece("color", "pink", "pieces[1].color: want a color name or \"#RRGGBB\"")
	_rejects_piece("color", "#12", "pieces[1].color: want a color name or \"#RRGGBB\"")
	_rejects_piece("at", [1], "pieces[1].at: want [x, y]")
	_rejects_piece("at", [1, "2"], "pieces[1].at: want [x, y]")
	_rejects_piece("angle", "90", "pieces[1].angle: want a number")
	_rejects_piece("rotated", 1, "pieces[1].rotated: want true or false")
	_rejects_piece("big", "yes", "pieces[1].big: want true or false")
	_rejects_piece("size", 3, "pieces[1].size: unknown field")


func test_wrong_shapes_are_named() -> void:
	var one := "pieces[1].shape: want exactly one of circle, rect, regular or polygon"
	_rejects_piece("shape", 3, one)
	_rejects_piece("shape", {}, one)
	_rejects_piece("shape", {"circle": 1, "rect": [1, 1]}, one)
	_rejects_piece("shape", {"star": 5}, one)
	_rejects_piece("shape", {"circle": 0}, "pieces[1].shape.circle: want a radius above 0")
	_rejects_piece("shape", {"rect": [4, 0]}, "pieces[1].shape.rect: want [width, height] above 0")
	_rejects_piece("shape", {"rect": [4]}, "pieces[1].shape.rect: want [width, height] above 0")
	var regular := "pieces[1].shape.regular: want [corners, radius], 3 or more corners and a radius above 0"
	_rejects_piece("shape", {"regular": [2, 5]}, regular)
	_rejects_piece("shape", {"regular": [3.5, 5]}, regular)
	_rejects_piece("shape", {"regular": [3, 0]}, regular)
	var polygon := "pieces[1].shape.polygon: want 3 or more [x, y] corners"
	_rejects_piece("shape", {"polygon": [[0, 0], [1, 0]]}, polygon)
	_rejects_piece("shape", {"polygon": [[0, 0], [1, 0], [1]]}, polygon)


func test_a_missing_puzzle_file_gives_no_puzzle_and_names_it() -> void:
	var loader := Loader.new()
	loader.data_dir = FILES
	check(loader.load_puzzle("boat") == null, "no puzzle")
	eq(loader.error, "file: cannot read res://tests/shape_files/boat.json", "error")


func test_a_broken_puzzle_file_gives_no_puzzle() -> void:
	var loader := Loader.new()
	loader.data_dir = FILES
	check(loader.load_puzzle("house") == null, "no puzzle")
	eq(loader.error, "file: not a JSON object", "error")


func test_a_good_puzzle_file_loads_from_the_data_dir() -> void:
	var loader := Loader.new()
	loader.data_dir = FILES
	var puzzle := loader.load_puzzle("windmill")
	eq(loader.error, "", "error")
	check(puzzle != null and puzzle.pieces.size() == 2, "two pieces")


## house is broken and boat is missing, so the next good one in PUZZLE_IDS order is windmill.
func test_the_next_good_puzzle_is_taken_when_one_fails() -> void:
	var loader := Loader.new()
	loader.data_dir = FILES
	var puzzle := loader.load_next("house")
	check(puzzle != null and puzzle.id == "windmill", "house falls back to windmill")
	puzzle = loader.load_next("boat")
	check(puzzle != null and puzzle.id == "windmill", "boat falls back to windmill")


func test_no_puzzle_is_taken_when_none_loads() -> void:
	var loader := Loader.new()
	loader.data_dir = FILES + "none/"
	check(loader.load_next("house") == null, "no puzzle, and the search ends")


## Every puzzle of the library, not only the three the choice page offers. The ids are read from index.json itself.
func test_every_puzzle_of_the_library_loads() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/shape/index.json"))
	var ids: Array[String] = []
	ids.assign(index["puzzles"])
	check(ids.size() > Loader.PUZZLE_IDS.size(), "the library holds more than the three")
	var loader := Loader.new()
	eq(loader.library_ids(), ids, "ids in index order")
	for id in ids:
		var puzzle := loader.load_puzzle(id)
		eq(loader.error, "", id + " error")
		check(puzzle != null and puzzle.id == id, id + " loads")
