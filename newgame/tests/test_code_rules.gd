## The coding rules' limits hold in every script of the project, and the checker is proven on planted text: one over
## each limit is reported, exactly at the limit is not.
extends "res://tests/case.gd"

const Rules := preload("res://tests/code_rules.gd")
## The planted scripts end in .gd.txt so Godot does not load them and the project scan does not read them.
const PLANTED := "res://tests/fixtures/rules/"
const WARNINGS: Array[String] = ["untyped_declaration", "unsafe_property_access", "unsafe_method_access",
	"unsafe_cast", "unused_variable", "unused_parameter", "shadowed_variable"]


func _planted(fixture: String, is_test := false) -> Array[String]:
	var text := FileAccess.get_file_as_string(PLANTED + fixture)
	check(text != "", "planted file read: " + fixture)
	return Rules.check_text(fixture, text, is_test)


func test_every_script_is_within_the_limits() -> void:
	var files := Rules.scripts("res://")
	for path: String in ["res://scripts/speed_log.gd", "res://tests/run.gd"]:
		check(files.has(path), "the scan reads " + path)
	var faults: Array[String] = []
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		faults.append_array(Rules.check_text(path, text, path.begins_with("res://tests/")))
	eq(faults, [] as Array[String], "code rules")


## The speed trials' files bring the race's rules with them. speed_kit.gd is no trial: it is the game's own material kit.
func test_no_party_script_reads_a_speed_trials_file() -> void:
	var faults: Array[String] = []
	for path in Rules.scripts("res://scripts/party"):
		var text := FileAccess.get_file_as_string(path).replace("res://scripts/speed_kit.gd", "")
		if text.contains("\"res://scripts/speed_"):
			faults.append(path)
	eq(faults, [] as Array[String], "party scripts that read a speed trial")


func test_a_function_of_40_lines_and_5_parameters_passes() -> void:
	eq(_planted("at_limit.gd.txt"), [] as Array[String], "at the limits")


func test_a_function_of_41_lines_is_reported() -> void:
	eq(_planted("long_function.gd.txt"),
		["long_function.gd.txt:4 too_long: 41 lines, limit 40"] as Array[String], "41 lines")


func test_6_parameters_are_reported() -> void:
	eq(_planted("six_parameters.gd.txt"),
		["six_parameters.gd.txt:4 wide: 6 parameters, limit 5"] as Array[String], "6 parameters")


func test_a_missing_type_is_reported() -> void:
	eq(_planted("untyped.gd.txt"), [
		"untyped.gd.txt:4 bare_parameter: parameter b has no type",
		"untyped.gd.txt:8 bare_return: no return type",
	] as Array[String], "missing types")


func test_a_script_may_have_400_lines_and_no_more() -> void:
	eq(Rules.check_text("a.gd", "#\n".repeat(400), false), [] as Array[String], "400 lines")
	eq(Rules.check_text("a.gd", "#\n".repeat(401), false),
		["a.gd:401 file: 401 lines, limit 400"] as Array[String], "401 lines")


func test_a_test_file_may_have_500_lines_and_no_more() -> void:
	eq(Rules.check_text("t.gd", "#\n".repeat(500), true), [] as Array[String], "500 lines")
	eq(Rules.check_text("t.gd", "#\n".repeat(501), true),
		["t.gd:501 file: 501 lines, limit 500"] as Array[String], "501 lines")


func test_walks_skips_hidden_folders_and_the_build_folder_at_the_root() -> void:
	eq(Rules.walks("res://build"), false, "res://build")
	eq(Rules.walks("res://.godot"), false, "res://.godot")
	eq(Rules.walks("res://scripts"), true, "res://scripts")
	eq(Rules.walks("res://sub/build"), true, "res://sub/build")


func test_the_scan_reads_no_probe_under_the_root_build_folder() -> void:
	var probes: Array[String] = []
	for path: String in Rules.scripts("res://"):
		if path.begins_with("res://build/"):
			probes.append(path)
	eq(probes, [] as Array[String], "probes under res://build")


func test_the_typed_code_warnings_are_errors() -> void:
	for warning in WARNINGS:
		# 2 is "error" in the engine's warning levels.
		eq(ProjectSettings.get_setting("debug/gdscript/warnings/" + warning), 2, warning)
