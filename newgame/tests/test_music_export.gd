## The Android export and the iPhone pack carry what the music needs beside its sound files: the list of pieces and the
## credits. The sound files themselves are resources, which both take by themselves.
extends "res://tests/case.gd"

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


func test_the_credits_stand_beside_the_music_and_name_its_maker() -> void:
	var text := FileAccess.get_file_as_string("res://assets/music/CREDITS.md")
	check(text.contains("ACE Music"), "the model's name")
	check(text.contains("acemusic.ai"), "and where it is")
