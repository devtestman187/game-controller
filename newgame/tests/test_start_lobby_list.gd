## What the TV reads before the join page stays small: the party's scene brings no race, shape or phone page in by
## preload; each is loaded by name at its first use. A failure names the chain that brings it.
extends "res://tests/case.gd"

## The pages of one game each, and what only they draw.
const NEVER: Array[String] = [
	"res://scripts/party/screens/rally_page.gd", "res://scripts/party/screens/shape_page.gd",
	"res://scripts/party/screens/phone_page.gd", "res://scripts/shape/shape_scene.gd",
	"res://scripts/race/race_world.gd", "res://scripts/race/race_party_view.gd",
	"res://scenes/race.tscn", "res://scenes/shape.tscn",
]

## Each path found, and the one that brought it first.
var _from: Dictionary[String, String] = {}


func test_the_partys_scene_brings_in_no_race_shape_or_phone_page() -> void:
	_walk("res://scenes/party.tscn", "")
	check(_from.has("res://scripts/party/screens/lobby_page.gd"), "the walk reaches the lobby")
	for path in NEVER:
		check(not _from.has(path), "brought in: " + _chain(path))


func _chain(path: String) -> String:
	var out := path
	var at := path
	while _from.get(at, "") != "":
		at = _from[at]
		out = at + " > " + out
	return out


# A preload is read with the script that names it; a script's dependencies do not list it.
func _walk(path: String, from: String) -> void:
	if _from.has(path) or not path.begins_with("res://"):
		return
	_from[path] = from
	for dependency in ResourceLoader.get_dependencies(path):
		_walk(dependency.get_slice("::", dependency.get_slice_count("::") - 1), path)
	if path.get_extension() == "gd":
		var preloads := RegEx.create_from_string("(?m)^[^#\\n]*\\bpreload\\(\"(res://[^\"]+)\"\\)")
		for found: RegExMatch in preloads.search_all(FileAccess.get_file_as_string(path)):
			_walk(found.get_string(1), path)
