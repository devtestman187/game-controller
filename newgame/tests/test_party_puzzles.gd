## The next puzzle of a party's Shape Race when a puzzle file is broken or missing, and when nothing is offered.
extends "res://tests/case.gd"

const Puzzles := preload("res://scripts/party/party_puzzles.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const FILES := "res://tests/shape_files/"
## Draws enough that each of three listed puzzles would come up.
const DRAWS := 30


## A library that lists boat (no file), house (a broken file) and windmill (good, level hard).
func _library() -> Loader:
	var folder := run_path("party_puzzles") + "/"
	DirAccess.make_dir_recursive_absolute(folder)
	_write(folder + Loader.INDEX_FILE, JSON.stringify({"puzzles": ["boat", "house", "windmill"]}))
	for id: String in ["house", "windmill"]:
		_write(folder + id + ".json", FileAccess.get_file_as_string(FILES + id + ".json"))
	var loader := Loader.new()
	loader.data_dir = folder
	return loader


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


# Every puzzle picked in DRAWS goes of one generator.
func _picked(choice: String, last: String, loader: Loader) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var out: Array[String] = []
	for i in DRAWS:
		var id := Puzzles.pick(choice, last, rng, loader)
		if not out.has(id):
			out.append(id)
	return out


func test_mixed_offers_only_the_puzzles_that_load() -> void:
	eq(_picked("mixed", "", _library()), ["windmill"], "mixed")


func test_a_level_passes_over_the_puzzles_that_do_not_load() -> void:
	eq(_picked("hard", "", _library()), ["windmill"], "hard")


func test_with_only_the_last_puzzle_left_it_is_played_again() -> void:
	eq(_picked("hard", "windmill", _library()), ["windmill"], "the only one that loads")


func test_a_level_with_no_puzzle_gives_the_first_of_the_game() -> void:
	eq(_picked("easy", "", _library()), ["house"], "no easy puzzle loads")


func test_an_empty_library_gives_the_first_of_the_game() -> void:
	var loader := Loader.new()
	loader.data_dir = run_path("party_puzzles_none") + "/"
	eq(_picked("mixed", "", loader), ["house"], "no index")
