## The race's choices on this device: what was chosen is read again, and a cut in the middle of a save keeps the choices
## from before it.
extends "res://tests/case.gd"

const RaceFile := preload("res://scripts/race/race_file.gd")

const BEFORE := "{\"laps\": 3}"
const AFTER := "{\"laps\": 5, \"car_size\": 1.2}"


## A file whose save is cut off in the middle.
class Cut extends RaceFile:
	func _fill(file: FileAccess, text: String) -> Error:
		super(file, text.left(text.length() / 2))
		return ERR_FILE_CANT_WRITE


func _path() -> String:
	var path := run_path("race_choices.json")
	for left: String in [path, path + ".new"]:
		DirAccess.remove_absolute(left)
	return path


func test_what_is_written_is_read_again_and_no_file_is_empty() -> void:
	var path := _path()
	eq(RaceFile.new(path).read(), "", "no file yet")
	RaceFile.new(path).write(BEFORE)
	RaceFile.new(path).write(AFTER)
	eq(RaceFile.new(path).read(), AFTER, "the last save")


func test_a_save_cut_in_the_middle_keeps_the_choices_before_it() -> void:
	var path := _path()
	RaceFile.new(path).write(BEFORE)
	Cut.new(path)._replace(AFTER)  # write() would report the cut, which the runner takes for a failure.
	eq(RaceFile.new(path).read(), BEFORE, "the choices after the cut")
	RaceFile.new(path).write(AFTER)
	eq(RaceFile.new(path).read(), AFTER, "the next save")
