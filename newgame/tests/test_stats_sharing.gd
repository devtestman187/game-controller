## The data-sharing file: the two answers (crash, stats) and the install id in one versioned file. A missing, damaged or
## half answer is not asked, never a yes. Every test uses its own path under build/probe, never the player's file.
extends "res://tests/case.gd"

const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

## Under the project and not user://; git ignores build/.
const FOLDER := "res://build/probe/stats_sharing_test"
const PATH := FOLDER + "/data_sharing.json"
const SECOND := PATH + SavedJson.SECOND_SUFFIX
const ID_LENGTH := 32
const VALID_ID := "0123456789abcdef0123456789abcdef"
const ID_PATTERN := "^[0-9a-f]{32}$"


func _clean() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for path: String in [PATH, SECOND]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		elif DirAccess.dir_exists_absolute(path):
			DirAccess.remove_absolute(path)


func _put_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	check(file != null, "the test can write " + path)
	if file != null:
		file.store_buffer(bytes)


func _put_text(path: String, text: String) -> void:
	_put_bytes(path, text.to_utf8_buffer())


func _sharing() -> SharingFile:
	return SharingFile.new(PATH)


func _is_id(text: String) -> bool:
	return text.length() == ID_LENGTH and RegEx.create_from_string(ID_PATTERN).search(text) != null


func test_a_missing_file_asks_nothing() -> void:
	_clean()
	var sharing := _sharing()
	eq(sharing.crash(), "", "crash is not asked")
	eq(sharing.stats(), "", "stats is not asked")
	eq(sharing.may_crash(), false, "crash may not")
	eq(sharing.may_stats(), false, "stats may not")
	_clean()


func test_damaged_bytes_ask_nothing() -> void:
	_clean()
	_put_bytes(PATH, PackedByteArray([123, 200, 255, 0, 34]))
	eq(_sharing().crash(), "", "crash is not asked")
	eq(_sharing().stats(), "", "stats is not asked")
	_clean()


func test_a_value_that_is_not_text_is_not_an_answer() -> void:
	_clean()
	_put_text(PATH, '{"version":1,"crash":true,"stats":1}')
	eq(_sharing().crash(), "", "crash true is not asked")
	eq(_sharing().stats(), "", "stats 1 is not asked")
	eq(_sharing().may_crash(), false, "crash true may not")
	_clean()


func test_only_the_exact_words_yes_and_no_are_answers() -> void:
	_clean()
	for text: String in ["Yes", "YES ", " yes", "y", "no "]:
		_put_text(PATH, '{"version":1,"crash":"%s"}' % text)
		eq(_sharing().crash(), "", "crash %s is not asked" % text)
		eq(_sharing().may_crash(), false, "crash %s may not" % text)
	_clean()


func test_one_answer_leaves_the_other_not_asked() -> void:
	_clean()
	_put_text(PATH, '{"version":1,"crash":"yes"}')
	eq(_sharing().crash(), "yes", "crash")
	eq(_sharing().stats(), "", "stats is not asked")
	eq(_sharing().may_stats(), false, "stats may not")
	_clean()


func test_another_version_asks_nothing() -> void:
	_clean()
	_put_text(PATH, '{"version":2,"crash":"yes","stats":"yes"}')
	eq(_sharing().crash(), "", "crash is not asked")
	eq(_sharing().stats(), "", "stats is not asked")
	_clean()


func test_a_damaged_second_file_hides_the_yes_in_the_first() -> void:
	_clean()
	_put_text(PATH, '{"version":1,"crash":"yes","stats":"yes"}')
	_put_bytes(SECOND, PackedByteArray([123, 200, 255]))
	eq(_sharing().crash(), "", "crash is not asked")
	eq(_sharing().stats(), "", "stats is not asked")
	_clean()


func test_a_whole_second_file_wins_over_the_first() -> void:
	_clean()
	_put_text(PATH, '{"version":1,"crash":"yes","stats":"yes"}')
	_put_text(SECOND, '{"version":1,"crash":"no"}')
	eq(_sharing().crash(), "no", "crash is the newer no")
	eq(_sharing().stats(), "", "stats is not in the newer file")
	_clean()


func test_answers_are_on_disk_and_keep_each_other() -> void:
	_clean()
	eq(_sharing().answer_crash(true), OK, "crash yes is written")
	eq(_sharing().answer_stats(false), OK, "stats no is written")
	eq(_sharing().crash(), "yes", "a new reader finds crash yes")
	eq(_sharing().stats(), "no", "a new reader finds stats no")
	eq(_sharing().may_crash(), true, "crash may")
	eq(_sharing().may_stats(), false, "stats may not")
	eq(_sharing().answer_crash(false), OK, "crash no is written")
	eq(_sharing().crash(), "no", "crash is now no")
	eq(_sharing().stats(), "no", "stats no is kept")
	_clean()


func test_an_answer_keeps_the_install_id() -> void:
	_clean()
	_put_text(PATH, '{"version":1,"install":"%s"}' % VALID_ID)
	eq(_sharing().answer_crash(true), OK, "crash yes is written")
	eq(_sharing().install(), VALID_ID, "the install id is kept")
	_clean()


func test_the_install_id_is_made_once_and_kept() -> void:
	_clean()
	var first := _sharing().install()
	check(_is_id(first), "the new id is 32 lowercase hex: " + first)
	eq(_sharing().install(), first, "the same id after a new reader")
	_clean()


func test_making_the_install_id_keeps_the_answers() -> void:
	_clean()
	_put_text(PATH, '{"version":1,"crash":"no","stats":"yes"}')
	check(_is_id(_sharing().install()), "the new id is 32 lowercase hex")
	eq(_sharing().crash(), "no", "crash is kept")
	eq(_sharing().stats(), "yes", "stats is kept")
	_clean()


func test_a_damaged_install_id_is_replaced() -> void:
	for bad: String in [
		"0123456789ABCDEF0123456789ABCDEF",
		"0123456789abcdef0123456789abcde",
		"0123456789abcdef0123456789abcdef0",
		"0123456789abcdef0123456789abcdeg",
	]:
		_clean()
		_put_text(PATH, '{"version":1,"install":"%s"}' % bad)
		var id := _sharing().install()
		check(_is_id(id) and id != bad, "a new id replaces %s: got %s" % [bad, id])
	_clean()


func test_an_adopted_install_id_is_kept() -> void:
	_clean()
	eq(_sharing().adopt_install(VALID_ID), OK, "the id is taken")
	eq(_sharing().install(), VALID_ID, "the id is the install id")
	_clean()


func test_a_bad_adopted_id_is_refused_and_nothing_changes() -> void:
	_clean()
	eq(_sharing().adopt_install(VALID_ID), OK, "the first id is taken")
	for bad: String in [
		"0123456789ABCDEF0123456789ABCDEF",
		"0123456789abcdef0123456789abcde",
		"0123456789abcdef0123456789abcdef0",
		"0123456789abcdef0123456789abcde ",
	]:
		eq(_sharing().adopt_install(bad), ERR_INVALID_PARAMETER, "refused: " + bad)
	eq(_sharing().install(), VALID_ID, "the install id is unchanged")
	_clean()


func test_a_no_that_cannot_be_saved_leaves_no_older_yes() -> void:
	_clean()
	_put_text(PATH, '{"version":1,"crash":"yes","stats":"yes"}')
	# A folder where the second file goes: the write cannot be made.
	DirAccess.make_dir_absolute(SECOND)
	check(_sharing().answer_crash(false) != OK, "the failure is told")
	DirAccess.remove_absolute(SECOND)
	eq(_sharing().crash(), "", "the older crash yes is gone")
	eq(_sharing().stats(), "", "the older stats yes is gone")
	eq(FileAccess.file_exists(PATH), false, "the first file is removed")
	_clean()
