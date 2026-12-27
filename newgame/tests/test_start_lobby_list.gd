## What the TV reads before the join page leaves out the phone's part: the party's scene brings it in by no preload,
## and it is loaded by name on a phone or tablet. A failure names the chain that brings it.
extends "res://tests/case.gd"

## A phone's side of a party: a TV never shows it.
const NEVER: Array[String] = [
	"res://scripts/party/screens/phone_gate.gd", "res://scripts/party/screens/phone_page.gd",
	"res://scripts/join/join_page.gd", "res://scenes/join.tscn",
]

## Each path found, and the one that brought it first.
var _from: Dictionary[String, String] = {}


func test_the_partys_scene_brings_in_no_phone_part() -> void:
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
