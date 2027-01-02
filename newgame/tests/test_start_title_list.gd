## What the app reads before the title takes a press stays small: nothing of the party's pages, the race or Shape Race
## is brought in on the way. A failure names the chain that brings it.
extends "res://tests/case.gd"

const TitleList := preload("res://scripts/title/title_list.gd")

## Of the party, what the title page itself shows, and the player colors.
const PARTY_ALLOWED: Array[String] = [
	"res://scripts/party/screens/title_page.gd", "res://scripts/party/screens/party_parts.gd",
	"res://scripts/party/screens/player_heads.gd", "res://scripts/party/color_help.gd",
	"res://scripts/party/saved_json.gd", "res://scripts/party/party_names.gd",
	# The title's own way from button to button, which every menu shares: 1 KB.
	"res://scripts/party/screens/party_focus.gd",
	# Two small records that a toy's place names.
	"res://scripts/party/party_reward.gd", "res://scripts/party/party_entry.gd",
]
## Pages and games, wherever they lie.
const NEVER := "/scripts/rally/|/race/race_(world|scene|party_view)|/shape/shape_(scene|reveal|view)|_page\\.gd$"
## The scripts the title brings in by preload, in bytes: 445 KB measured (a TV reads about 180 KB a second). It was 471
## while the saved look was in join_party.gd, which brings in all that checks a message. The loading screen's four
## animal faces are nine scripts, about 31 KB. What only the toys, the drivers and a cup car's
## head need (about 78 KB) is not among them: title_ahead.gd reads it on a thread while the street is built. On a PC,
## mobile renderer 1920x1080, five runs each against the version before the animals: first picture 385 ms against 407,
## title 1,852 ms after it against 1,938 (medians).
const MOST_BYTES := 460 * 1024

## Each path found, and the one that brought it first.
var _from: Dictionary[String, String] = {}


func test_the_way_to_the_title_and_a_press_brings_in_no_page_or_game() -> void:
	_walk("res://scenes/start.tscn", "")
	for path in TitleList.PATHS:
		_walk(path, "title_list")
	check(_from.has(TitleList.FRONT), "the front is on the list")
	check(not _from.has("res://scripts/join/codec.gd"), "codec.gd is not brought in")
	check(not _from.has("res://scripts/join/join_party.gd"), "join_party.gd is not brought in")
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
