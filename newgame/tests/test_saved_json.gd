## The versioned JSON file: written aside and renamed, read from the second file first with the first as a fallback,
## quiet about damage (the runner fails a test on any engine error).
extends "res://tests/case.gd"

const SavedJson := preload("res://scripts/party/saved_json.gd")

## Under the project and not user://, which some build shells cannot create; git ignores build/.
const FOLDER := "res://build/probe/party_save_test"
const PATH := FOLDER + "/party.json"
## The name the write goes to before the rename.
const SECOND := PATH + ".new"


func _clean() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for path: String in [PATH, SECOND]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _put(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	check(file != null, "the test can write " + path)
	if file != null:
		file.store_buffer(bytes)


func _put_text(path: String, text: String) -> void:
	_put(path, text.to_utf8_buffer())


func _read() -> Dictionary:
	return SavedJson.read(PATH, 2)


func test_what_is_written_is_read_and_no_second_file_stays() -> void:
	_clean()
	eq(SavedJson.write(PATH, 2, {"a": "Fox"}), OK, "written")
	eq(_read(), {"a": "Fox"}, "read")
	eq(FileAccess.file_exists(PATH), true, "first file")
	eq(FileAccess.file_exists(SECOND), false, "second file")
	_clean()


func test_a_later_write_replaces_the_file() -> void:
	_clean()
	SavedJson.write(PATH, 2, {"a": "Fox"})
	eq(SavedJson.write(PATH, 2, {"a": "Moon"}), OK, "written again")
	eq(_read(), {"a": "Moon"}, "read")
	_clean()


func test_the_version_is_written_into_the_file() -> void:
	_clean()
	SavedJson.write(PATH, 2, {"a": "Fox"})
	var held: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	eq(held, {"a": "Fox", "version": 2.0}, "file")
	_clean()


func test_names_with_accents_and_beyond_come_back() -> void:
	_clean()
	var data := {"Zoë": "José 😀 \" \\ \n \t"}
	SavedJson.write(PATH, 2, data)
	eq(_read(), data, "read")
	_clean()


func test_a_write_that_cannot_be_made_says_so() -> void:
	_clean()
	check(SavedJson.write(FOLDER + "/none/party.json", 2, {}) != OK, "an error comes back")


func test_a_write_that_fails_leaves_the_old_save() -> void:
	_clean()
	eq(SavedJson.write(PATH, 2, {"a": "Fox"}), OK, "the first write")
	# A folder where the second file goes: it cannot be opened.
	DirAccess.make_dir_absolute(SECOND)
	check(SavedJson.write(PATH, 2, {"a": "Moon"}) != OK, "the failure is told")
	DirAccess.remove_absolute(SECOND)
	eq(_read(), {"a": "Fox"}, "what was there")
	_clean()


func test_the_second_file_is_read_when_the_first_is_missing() -> void:
	_clean()
	_put_text(SECOND, '{"version":2,"a":"Fox"}')
	eq(_read(), {"a": "Fox"}, "read")
	_clean()


func test_the_second_file_is_read_when_the_first_is_broken() -> void:
	_clean()
	_put_text(SECOND, '{"version":2,"a":"Fox"}')
	_put_text(PATH, '{"version":2,"a":"Mo')
	eq(_read(), {"a": "Fox"}, "read")
	_clean()


## Changed when the order changed: a whole second file is the newer save, since a good write renames it away.
func test_a_whole_second_file_wins_over_the_first() -> void:
	_clean()
	_put_text(PATH, '{"version":2,"a":"Fox"}')
	_put_text(SECOND, '{"version":2,"a":"Moon"}')
	eq(_read(), {"a": "Moon"}, "read")
	_clean()


## The state left when a rename over the first file failed: the first file is the old save, the second the new one.
func test_when_a_rename_failed_the_newest_save_is_read() -> void:
	_clean()
	eq(SavedJson.write(PATH, 2, {"a": "Fox"}), OK, "first save written")
	_put_text(SECOND, '{"version":2,"a":"Moon"}')
	eq(_read(), {"a": "Moon"}, "read")
	_clean()


## Unlike other text files: a save that could not take its place is still the newest one. A folder with something in it
## stands where the first file goes.
func test_a_save_that_cannot_take_its_place_is_kept_beside_it() -> void:
	_clean()
	DirAccess.make_dir_recursive_absolute(PATH + "/inside")
	check(SavedJson.write(PATH, 2, {"a": "Moon"}) != OK, "the failure is told")
	eq(_read(), {"a": "Moon"}, "read")
	DirAccess.remove_absolute(PATH + "/inside")
	DirAccess.remove_absolute(PATH)
	_clean()


func test_the_first_file_is_read_when_the_second_is_broken() -> void:
	_clean()
	_put_text(PATH, '{"version":2,"a":"Fox"}')
	_put_text(SECOND, '{"version":2,"a":"Mo')
	eq(_read(), {"a": "Fox"}, "read")
	_clean()


func test_no_files_give_nothing() -> void:
	_clean()
	eq(_read(), {}, "read")


func test_damage_and_other_versions_give_nothing() -> void:
	var texts: Array[String] = [
		"", "{", "not json", "[1,2]", "2", "null", '"version"', "{}", '{"a":"Fox"}',
		'{"version":1,"a":"Fox"}', '{"version":3,"a":"Fox"}', '{"version":2.5,"a":"Fox"}',
		'{"version":"2","a":"Fox"}', '{"version":true,"a":"Fox"}',
		'{"version":2,"a":"\\u0000"}x', "[".repeat(5000),
	]
	for text in texts:
		_clean()
		_put_text(PATH, text)
		_put_text(SECOND, text)
		eq(_read(), {}, "read of " + text.left(40))
	_clean()


func test_bytes_that_are_not_text_give_nothing() -> void:
	var whole := '{"version":2,"a":"x"}'.to_ascii_buffer()
	for bad: int in [0, 1, 128, 195, 255]:
		_clean()
		var bytes := whole.duplicate()
		# The x inside the quotes, third from the end.
		bytes[bytes.size() - 3] = bad
		_put(PATH, bytes)
		eq(_read(), {}, "byte %d" % bad)
	_clean()


func test_a_file_far_too_big_to_be_a_save_gives_nothing() -> void:
	_clean()
	_put_text(PATH, '{"version":2,"a":"Fox"}' + " ".repeat(70000))
	eq(_read(), {}, "read")
	_clean()


func test_remove_takes_both_files() -> void:
	_clean()
	_put_text(PATH, '{"version":2,"a":"Fox"}')
	_put_text(SECOND, '{"version":2,"a":"Moon"}')
	eq(SavedJson.remove(PATH), OK, "removed")
	eq(FileAccess.file_exists(PATH), false, "first file")
	eq(FileAccess.file_exists(SECOND), false, "second file")
	eq(_read(), {}, "read")
	eq(SavedJson.remove(PATH), OK, "again, with nothing there")


## The parser logs a line for these instead of failing, so they are refused before it sees them.
func test_an_escaped_nul_or_half_a_pair_gives_nothing() -> void:
	for escape: String in ["\\u0000", "\\\\\\u0000", "\\ud800", "\\udc00x"]:
		_clean()
		_put_text(PATH, '{"version":2,"a":"%s"}' % escape)
		eq(_read(), {}, "read of " + escape)
	_clean()


func test_a_backslash_before_those_letters_is_only_text() -> void:
	_clean()
	var data := {"a": "\\u0000 \\ud800"}
	SavedJson.write(PATH, 2, data)
	eq(_read(), data, "read")
	_clean()
