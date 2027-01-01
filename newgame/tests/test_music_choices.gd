## The list of pieces and what is chosen from it: the loop point, the pieces of each game, stepping through them and
## "Off", the loudness steps, and the saved file.
extends "res://tests/case.gd"

const MusicList := preload("res://scripts/sound/music_list.gd")
const Choices := preload("res://scripts/sound/music_choices.gd")

## In the helper's format. Of rally-a the file is 39.888 s long, so 0.500426 s follow the loop's end: a copy of what
## follows its start.
const LIST := """[
 {"file": "rally-a.ogg", "game": "rally", "name": "Big", "seconds": 39.888,
  "loop_start_s": 9.395011, "loop_end_s": 39.387574, "bpm": 128.0},
 {"file": "dance-c.ogg", "game": "both", "name": "Dance", "seconds": 20.0, "loop_start_s": 2.0, "loop_end_s": 19.5},
 {"file": "shape-a.ogg", "game": "shape", "name": "Marimba", "seconds": 30.0, "loop_start_s": 4.0},
 {"file": "rally-b.ogg", "game": "rally", "name": "Funk", "seconds": 30.0, "loop_start_s": 7.0, "loop_end_s": 29.5}
]"""


func _list() -> MusicList:
	return MusicList.from_text(LIST, "res://somewhere")


func _choices() -> Choices:
	return Choices.load_from(run_path("music_choices.json"))


## 9.395011 + (39.888 - 39.387574) = 9.895437: looping the file's end to there is the loop the helper cut.
func test_a_piece_loops_as_far_behind_its_start_as_the_file_runs_past_the_loop_end() -> void:
	var piece := _list().by_file("rally-a.ogg")
	check(piece != null, "found")
	if piece != null:
		check(absf(piece.loop_at_s - 9.895437) < 0.000001, "loop at %f" % piece.loop_at_s)
		eq(piece.title, "Big", "name")


func test_without_a_loop_end_the_loop_is_at_its_start() -> void:
	var piece := _list().by_file("shape-a.ogg")
	check(piece != null and absf(piece.loop_at_s - 4.0) < 0.000001, "at the start")


func test_a_game_has_its_own_pieces_in_the_list_s_order() -> void:
	var titles: Array[String] = []
	for piece in _list().of_game("rally"):
		titles.append(piece.title)
	eq(titles, ["Big", "Funk"] as Array[String], "rally")
	eq(_list().of_game("shape").size(), 1, "shape")


func test_a_piece_lies_in_the_list_s_folder() -> void:
	var list := _list()
	eq(list.path_of(list.by_file("dance-c.ogg")), "res://somewhere/dance-c.ogg", "path")


func test_broken_text_and_wrong_entries_give_no_pieces_from_them() -> void:
	eq(MusicList.from_text("", "res://x").pieces.size(), 0, "empty")
	eq(MusicList.from_text("{\"a\": 1}", "res://x").pieces.size(), 0, "no array")
	var mixed := MusicList.from_text("[3, {\"name\": \"no file\"}, {\"file\": \"a.ogg\"}]", "res://x")
	eq(mixed.pieces.size(), 1, "only the whole one")


func test_at_first_the_loudness_is_60_and_each_game_has_its_first_piece() -> void:
	var choices := _choices()
	eq(choices.volume, 60, "loudness")
	eq(choices.shown("volume", _list()), "60%", "shown")
	eq(choices.shown("rally", _list()), "1 Big", "rally")
	eq(choices.shown("shape", _list()), "1 Marimba", "shape")


func test_stepping_goes_through_the_pieces_then_off_and_stops_at_the_ends() -> void:
	var choices := _choices()
	var seen: Array[String] = []
	for i in 4:
		seen.append(choices.shown("rally", _list()))
		choices.step("rally", 1, _list())
	eq(seen, ["1 Big", "2 Funk", "Off", "Off"] as Array[String], "up")
	check(choices.piece_for("rally", _list()) == null, "off plays nothing")
	for i in 5:
		choices.step("rally", -1, _list())
	eq(choices.shown("rally", _list()), "1 Big", "down to the first")
	eq(choices.shown("shape", _list()), "1 Marimba", "the other game is untouched")


func test_the_loudness_goes_from_off_to_100_in_steps_of_20() -> void:
	var choices := _choices()
	for i in 7:
		choices.step("volume", -1, _list())
	eq(choices.volume, 0, "lowest")
	eq(choices.shown("volume", _list()), "Off", "shown")
	var seen: Array[int] = []
	for i in 6:
		choices.step("volume", 1, _list())
		seen.append(choices.volume)
	eq(seen, [20, 40, 60, 80, 100, 100] as Array[int], "up")


func test_the_choices_are_there_at_the_next_start() -> void:
	var path := run_path("music_kept.json")
	var choices: Choices = Choices.load_from(path)
	choices.step("rally", 1, _list())
	choices.step("volume", 1, _list())
	choices.step("shape", 1, _list())
	eq(choices.save(), OK, "saved")
	var again := Choices.load_from(path)
	eq(again.volume, 80, "loudness")
	eq(again.shown("rally", _list()), "2 Funk", "rally")
	eq(again.shown("shape", _list()), "Off", "shape")


func test_a_saved_piece_that_is_gone_or_a_strange_loudness_gives_the_first_ones() -> void:
	var path := run_path("music_strange.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{\"version\": 1, \"volume\": 55, \"rally\": \"gone.ogg\", \"shape\": 7}")
	file.close()
	var choices: Choices = Choices.load_from(path)
	eq(choices.volume, 60, "loudness")
	eq(choices.shown("rally", _list()), "1 Big", "rally")
	eq(choices.shown("shape", _list()), "1 Marimba", "shape")


func test_the_voices_are_on_at_first_and_stay_off_once_saved_off() -> void:
	var path := run_path("music_voices.json")
	NetSavedJson.remove(path)
	var choices: Choices = Choices.load_from(path)
	eq(choices.voices, true, "on at first")
	choices.voices = false
	eq(choices.save(), OK, "saved")
	eq(Choices.load_from(path).voices, false, "off at the next start")


func test_with_no_pieces_a_game_shows_off() -> void:
	var none := MusicList.from_text("[]", "res://x")
	eq(_choices().shown("rally", none), "Off", "shown")
