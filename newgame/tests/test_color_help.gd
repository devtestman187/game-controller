## The device's "Colorblind mode" choice: what the file holds, what counts while a host's set does, and the start.
extends "res://tests/case.gd"

const ColorHelp := preload("res://scripts/party/color_help.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const Start := preload("res://scripts/start.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")


func _write(text: String) -> void:
	var file := FileAccess.open(ColorHelp.default_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_off_when_nothing_was_saved() -> void:
	check(ColorHelp.default_path.begins_with(RunFolder.path + "/"), "tests keep off the player's file")
	eq(ColorHelp.saved(), 0, "no file")


func test_a_choice_is_saved_and_used_at_once() -> void:
	for set_number: int in [1, 2, 0]:
		eq(ColorHelp.choose(set_number), OK, "saving %d" % set_number)
		eq(ColorHelp.saved(), set_number, "read back")
		eq(PlayerColors.active(), set_number, "in use")


func test_a_broken_file_means_off() -> void:
	# The name of the case, then the file's text.
	for row: Array in [["junk", "not json"], ["empty", ""], ["a list", "[1]"], ["no set", '{"version":1}'],
			["words", '{"version":1,"set":"1"}'], ["a truth", '{"version":1,"set":true}'],
			["null", '{"version":1,"set":null}'], ["past the last", '{"version":1,"set":3}'],
			["below zero", '{"version":1,"set":-1}'], ["a fraction", '{"version":1,"set":1.5}'],
			["another version", '{"version":2,"set":1}']]:
		_write(row[1])
		eq(ColorHelp.saved(), 0, row[0])


func test_a_whole_number_in_the_file_counts() -> void:
	_write('{"version":1,"set":2}')
	eq(ColorHelp.saved(), 2, "blue-yellow")


func test_a_number_that_is_no_set_is_not_saved() -> void:
	ColorHelp.choose(2)
	for wrong: int in [-1, 3]:
		check(ColorHelp.choose(wrong) != OK, "%d refused" % wrong)
		eq(ColorHelp.saved(), 2, "kept after %d" % wrong)
		eq(PlayerColors.active(), 2, "still in use after %d" % wrong)


func test_the_hosts_set_counts_without_touching_the_file() -> void:
	ColorHelp.choose(1)
	var before := FileAccess.get_file_as_string(ColorHelp.default_path)
	ColorHelp.follow_host(2)
	eq(PlayerColors.active(), 2, "the host's set")
	eq(ColorHelp.saved(), 1, "the own choice")
	eq(FileAccess.get_file_as_string(ColorHelp.default_path), before, "the file")
	ColorHelp.follow_own()
	eq(PlayerColors.active(), 1, "its own again")


func test_a_hosts_number_that_is_no_set_means_everyones_colors() -> void:
	ColorHelp.choose(1)
	ColorHelp.follow_host(7)
	eq(PlayerColors.active(), 0, "as player_colors.gd takes it")


func test_an_own_choice_under_a_host_is_saved_but_waits() -> void:
	ColorHelp.follow_host(2)
	ColorHelp.choose(1)
	eq(ColorHelp.saved(), 1, "saved")
	eq(PlayerColors.active(), 2, "the host's colors stay")
	ColorHelp.apply_saved()
	eq(PlayerColors.active(), 2, "also when the saved one is applied")
	ColorHelp.follow_own()
	eq(PlayerColors.active(), 1, "used after leaving")


func test_the_game_starts_in_the_saved_colors() -> void:
	for set_number: int in [2, 0]:
		SavedJson.write(ColorHelp.default_path, 1, {"set": set_number})
		PlayerColors.use(1)
		var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
		page.args = PackedStringArray()
		page.results = SpeedResults.new(FakeResults.new())
		await mount(page, SIZES[0])
		eq(PlayerColors.active(), set_number, "the set after the start")
		unmount()
