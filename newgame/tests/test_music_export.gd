## The Android export and the iPhone pack carry what the music needs beside its sound files: the list of pieces and the
## credits. The sound files themselves are resources, which both take by themselves.
extends "res://tests/case.gd"

const MusicList := preload("res://scripts/sound/music_list.gd")

const PRESETS := "res://export_presets.cfg"


func test_both_exports_carry_the_music_list_and_the_credits() -> void:
	var presets := ConfigFile.new()
	eq(presets.load(PRESETS), OK, "read")
	for section: String in ["preset.0", "preset.1"]:
		var filter: String = presets.get_value(section, "include_filter", "")
		var kept := filter.split(",")
		for file: String in ["assets/music/list.json", "assets/music/CREDITS.md"]:
			check(kept.has(file), "%s carries %s" % [presets.get_value(section, "name", ""), file])
		eq(presets.get_value(section, "export_filter", ""), "all_resources", "the sound files go with all the rest")


## All music at most 16.5 MB, and every file the list names is there.
func test_all_music_is_at_most_16_5_mb_and_listed_files_are_there() -> void:
	var folder := "res://assets/music"
	var total := 0
	var names: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".ogg"):
			total += FileAccess.open(folder.path_join(file), FileAccess.READ).get_length()
			names.append(file)
	check(total <= 16500000, "all music: %d bytes" % total)
	var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("list.json")))
	var listed: Array[String] = []
	for entry: Dictionary in list:
		listed.append(entry["file"])
		if entry.has("busy"):
			listed.append(entry["busy"]["file"])
	for file in listed:
		check(names.has(file), "listed, and there: " + file)
	for file: String in ["town-1.ogg", "calm-1.ogg", "shape-1-drums.ogg", "shape-2-drums.ogg", "shape-3-drums.ogg"]:
		check(listed.has(file), "in the list: " + file)


## Played side by side from the start, so a layer is as long as its piece to the sample (1/44100 s).
func test_every_shape_race_piece_has_a_drum_layer_of_its_own_length() -> void:
	var list := MusicList.from_text(FileAccess.get_file_as_string("res://assets/music/list.json"), "res://assets/music")
	var pieces := list.of_game("shape")
	eq(pieces.size(), 3, "pieces")
	for piece in pieces:
		check(piece.layer != null, piece.file + " has a layer")
		if piece.layer != null:
			var whole := load(list.path_of(piece)) as AudioStream
			var drums := load(list.folder.path_join(piece.layer.file)) as AudioStream
			var apart := absf(whole.get_length() - drums.get_length())
			check(apart < 1.0 / 44100.0, "%s: %f s apart" % [piece.file, apart])


func test_the_credits_stand_beside_the_music_and_name_its_maker() -> void:
	var text := FileAccess.get_file_as_string("res://assets/music/CREDITS.md")
	check(text.contains("ACE Music"), "the model's name")
	check(text.contains("acemusic.ai"), "and where it is")
