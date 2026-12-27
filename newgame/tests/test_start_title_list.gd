## What the app reads before the title takes a press stays small: nothing of the party's pages, the race or Shape Race
## is brought in on the way. A failure names the chain that brings it.
extends "res://tests/case.gd"

const TitleList := preload("res://scripts/title/title_list.gd")

## Of the party, what the title page itself shows, and the player colors.
const PARTY_ALLOWED: Array[String] = [
	"res://scripts/party/screens/title_page.gd", "res://scripts/party/screens/party_parts.gd",
	"res://scripts/party/screens/player_heads.gd", "res://scripts/party/color_help.gd",
	"res://scripts/party/saved_json.gd", "res://scripts/party/party_names.gd",
	# Two small records that a toy's place names.
	"res://scripts/party/party_reward.gd", "res://scripts/party/party_entry.gd",
]
## Pages and games, wherever they lie.
const NEVER := "/scripts/rally/|/race/race_(world|scene|party_view)|/shape/shape_(scene|reveal|view)|_page\\.gd$"
## The scripts the title brings in, in bytes; a TV reads about 180 KB a second. 420 KB until the loading screen's four
## faces became the animal heads: their painter is nine scripts, about 31 KB where the old face was 8, and a face needs
## all of it but the hats. On a PC the first picture came about 50 ms later for it (three runs each, 262 to 309 ms).
const MOST_BYTES := 450 * 1024

## Each path found, and the one that brought it first.
var _from: Dictionary[String, String] = {}


func test_the_way_to_the_title_and_a_press_brings_in_no_page_or_game() -> void:
	_walk("res://scenes/start.tscn", "")
	for path in TitleList.PATHS:
		_walk(path, "title_list")
	check(_from.has(TitleList.FRONT), "the front is on the list")
	var never := RegEx.create_from_string(NEVER)
	var bytes := 0
	for path: String in _from:
		var party := path.begins_with("res://scripts/party/") or path == "res://scenes/party.tscn"
		var page := never.search(path) != null and path != "res://scripts/party/screens/title_page.gd"
		var scene := path.ends_with(".tscn") and path != "res://scenes/start.tscn"
		check(not (page or scene or (party and not PARTY_ALLOWED.has(path))), "brought in: " + _chain(path))
		if path.ends_with(".gd"):
			bytes += FileAccess.get_file_as_bytes(path).size()
	check(bytes <= MOST_BYTES, "%d KB of scripts, at most %d" % [bytes / 1024, MOST_BYTES / 1024])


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
