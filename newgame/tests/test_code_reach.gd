## Every script and every function in scripts/ is there for the game, not for the tests only. Each check is proven on
## planted text.
extends "res://tests/case.gd"

const Reach := preload("res://tests/code_reach.gd")
const CodeText := preload("res://tests/code_text.gd")
const Known := preload("res://tests/known_habits.gd")
const PROJECT := "res://project.godot"
const SCENES := "res://scenes"


## What the game starts from: the project's own settings and every scene.
func _roots() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {PROJECT: FileAccess.get_file_as_string(PROJECT)}
	for file in DirAccess.get_files_at(SCENES):
		if file.ends_with(".tscn"):
			out[SCENES.path_join(file)] = FileAccess.get_file_as_string(SCENES.path_join(file))
	check(out.size() > 5, "scenes read: %d" % out.size())
	return out


func _small_game() -> Dictionary[String, String]:
	return {"res://scripts/page.gd": CodeText.planted("reach_page.gd.txt"),
		"res://scripts/used.gd": CodeText.planted("reach_used.gd.txt"),
		"res://scripts/alone.gd": "const Used := preload(\"res://scripts/used.gd\")\n"}


func test_every_script_is_reached_from_a_scene() -> void:
	var texts := CodeText.game().duplicate()
	var roots := _roots()
	texts.merge(roots)
	var seen := Reach.reached(roots.keys(), texts)
	check(seen.has("res://scripts/party/party_host.gd"), "the party's host is reached")
	var left: Array[String] = []
	for path in CodeText.game():
		if not seen.has(path):
			left.append(path)
	eq(Known.changes(left, Known.UNREACHED), [] as Array[String], "scripts nothing in the game reaches")


func test_a_script_is_reached_over_others_and_not_by_a_comment() -> void:
	var texts := _small_game()
	texts["page.tscn"] = "[ext_resource type=\"Script\" path=\"res://scripts/page.gd\" id=\"1\"]"
	var seen := Reach.reached(["page.tscn"] as Array[String], texts)
	eq(seen.keys(), ["page.tscn", "res://scripts/page.gd", "res://scripts/base.gd", "res://scripts/used.gd",
		"res://scripts/later.gd", "res://scripts/deeper.gd"], "reached")


func test_something_in_the_game_calls_every_function() -> void:
	var others := PackedStringArray()
	others.append_array(_roots().values())
	others.append_array(CodeText.read("res://tools").values())
	eq(Known.changes(Reach.uncalled(CodeText.game(), "\n".join(others)), Known.UNCALLED), [] as Array[String],
		"functions nothing in the game calls")


## A signal's function, one called by its name in a text, the engine's own and one a tool calls are all used.
func test_a_function_that_only_tests_or_nobody_calls_is_reported() -> void:
	eq(Reach.uncalled(_small_game(), "Used.of_a_tool()"),
		["res://scripts/page.gd only_tests", "res://scripts/used.gd nobody"] as Array[String], "uncalled")


func test_what_the_engine_calls_is_not_reported() -> void:
	var planted: Dictionary[String, String] = {"a.gd": CodeText.planted("reach_engine.gd.txt")}
	eq(Reach.uncalled(planted, ""), ["a.gd _readied"] as Array[String], "uncalled")
