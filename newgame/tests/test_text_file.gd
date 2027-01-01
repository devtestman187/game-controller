## A small text file is written beside the old one and takes its place, so that a cut never leaves half a file.
extends "res://tests/case.gd"

const TextFile := preload("res://scripts/text_file.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const ResultsFile := preload("res://scripts/results_file.gd")


func _fresh() -> String:
	var path := run_path("text_file.json")
	for each: String in [path, path + ".new"]:
		DirAccess.remove_absolute(each)
	return path


func test_what_is_written_is_read_again() -> void:
	for file: TextFile in [GraphicsFile.new(_fresh()), ResultsFile.new(_fresh())]:
		DirAccess.remove_absolute(file.path)
		eq(file.read(), "", "nothing yet")
		file.write("{\"a\":1}")
		eq(file.read(), "{\"a\":1}", "the first text")
		# Shorter: nothing of the longer one is left behind it.
		file.write("{}")
		eq(file.read(), "{}", "the second text")
		eq(FileAccess.file_exists(file.path + ".new"), false, "no second file stays")


func test_a_write_that_fails_leaves_the_old_text() -> void:
	var path := _fresh()
	eq(TextFile.new(path).put("old"), OK, "the first write")
	# A folder where the second file goes: it cannot be opened.
	DirAccess.make_dir_absolute(path + ".new")
	check(TextFile.new(path).put("new") != OK, "the failure is told")
	eq(FileAccess.get_file_as_string(path), "old", "what was there")
	DirAccess.remove_absolute(path + ".new")


## The storage is full halfway through the text.
class Full extends "res://scripts/text_file.gd":
	func _fill(file: FileAccess, text: String) -> Error:
		file.store_string(text.left(2))
		return ERR_FILE_CANT_WRITE


func test_a_write_that_stops_halfway_leaves_the_old_text_and_no_second_file() -> void:
	var path := _fresh()
	eq(TextFile.new(path).put("old"), OK, "the first write")
	eq(Full.new(path).put("next"), ERR_FILE_CANT_WRITE, "the failure is told")
	eq(FileAccess.get_file_as_string(path), "old", "what was there")
	eq(FileAccess.file_exists(path + ".new"), false, "a second file stays")


func test_half_a_file_from_a_cut_is_not_read_and_not_in_the_way() -> void:
	var file := TextFile.new(_fresh())
	file.write("whole")
	var cut := FileAccess.open(file.path + ".new", FileAccess.WRITE)
	cut.store_string("ha")
	cut.close()
	eq(file.read(), "whole", "the old text")
	file.write("next")
	eq(file.read(), "next", "the next text")
