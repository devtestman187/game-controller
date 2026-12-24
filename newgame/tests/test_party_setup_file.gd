## The host's choices file: 5 games when there is none or it is broken, else the last length chosen.
extends "res://tests/case.gd"

const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

const PATH := "res://build/probe/party_setup_file.json"


func _file() -> SetupFile:
	SavedJson.remove(PATH)
	var file := SetupFile.new()
	file.path = PATH
	return file


func _write(text: String) -> void:
	var out := FileAccess.open(PATH, FileAccess.WRITE)
	out.store_string(text)
	out.close()


func unmount() -> void:
	SavedJson.remove(PATH)
	super()


func test_no_file_means_five_games() -> void:
	eq(_file().length(), 5, "length")


func test_a_chosen_length_is_read_back_by_another_reader() -> void:
	var file := _file()
	for games: int in [3, 7, 5]:
		eq(file.set_length(games), OK, "written")
		var other := SetupFile.new()
		other.path = PATH
		eq(other.length(), games, "read")


func test_a_broken_file_or_a_wrong_value_means_five_games() -> void:
	var file := _file()
	for text: String in ["", "{", "[]", '{"version":1}', '{"version":1,"length":4}', '{"version":1,"length":"3"}',
			'{"version":1,"length":3.5}', '{"version":2,"length":3}']:
		_write(text)
		eq(file.length(), 5, "for " + text)


func test_a_length_that_is_not_offered_is_not_written() -> void:
	var file := _file()
	file.set_length(7)
	eq(file.set_length(4), ERR_INVALID_PARAMETER, "refused")
	eq(file.length(), 7, "the last one stays")


func test_writing_the_length_keeps_the_other_choices() -> void:
	var file := _file()
	SavedJson.write(PATH, 1, {"other": "kept"})
	file.set_length(3)
	eq(SavedJson.read(PATH, 1).get("other"), "kept", "other")
