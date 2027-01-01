## The list of play stats: every game has one, it says which keys a record may hold, and docs/play-stats.md says the
## same keys as the list.
extends "res://tests/case.gd"

const StatList := preload("res://scripts/stats/stat_list.gd")
const PartyResult := preload("res://scripts/party/party_result.gd")

## The doc's headings, one per list, and the game and part each stands for.
const SECTIONS: Array[Array] = [
	["## Rally: each player", PartyResult.Game.RALLY, StatList.Part.PLAYER],
	["## Rally: each round", PartyResult.Game.RALLY, StatList.Part.ROUND],
	["## Shape Race: each player", PartyResult.Game.SHAPE_RACE, StatList.Part.PLAYER],
	["## Shape Race: each round", PartyResult.Game.SHAPE_RACE, StatList.Part.ROUND],
	["## Touches: each player, each game", PartyResult.Game.RALLY, StatList.Part.TOUCH],
]


func test_every_game_has_a_player_a_round_and_a_touch_list() -> void:
	for game: int in PartyResult.Game.values():
		for part: int in StatList.Part.values():
			check(not StatList.keys(game, part).is_empty(), "game %d has list %d" % [game, part])


func test_a_listed_key_is_listed_for_its_game_only() -> void:
	var rally := PartyResult.Game.RALLY
	var shape := PartyResult.Game.SHAPE_RACE
	# From the briefs: gravel is the Rally's, wrong drops are Shape Race's, touches are both games'.
	eq(StatList.is_listed(rally, "gravelTrips"), true, "rally gravel")
	eq(StatList.is_listed(shape, "gravelTrips"), false, "shape gravel")
	eq(StatList.is_listed(shape, "wrong"), true, "shape wrong")
	eq(StatList.is_listed(rally, "wrong"), false, "rally wrong")
	eq(StatList.is_listed(rally, "touches"), true, "rally touches")
	eq(StatList.is_listed(shape, "touches"), true, "shape touches")
	eq(StatList.is_listed(rally, "leads"), true, "rally round key")
	eq(StatList.is_listed(shape, "leftS"), true, "shape round key")


func test_names_and_unknown_keys_are_not_listed() -> void:
	for game: int in PartyResult.Game.values():
		for key: String in ["name", "deviceName", "address", "colorblind", "wifi", ""]:
			eq(StatList.is_listed(game, key), false, "game %d key '%s'" % [game, key])
	eq(StatList.is_listed(99, "touches"), false, "a game that does not exist")


func test_the_fun_answer_is_not_sent() -> void:
	eq(StatList.SEND_FUN, false, "SEND_FUN")


func test_the_doc_holds_the_same_keys_as_the_list() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../docs/play-stats.md")
	var text := FileAccess.get_file_as_string(path)
	check(text != "", "docs/play-stats.md read")
	for section in SECTIONS:
		var heading: String = section[0]
		var game: int = section[1]
		var part: int = section[2]
		var documented := _keys_under(text, heading)
		var listed := StatList.keys(game, part)
		documented.sort()
		listed.sort()
		check(not documented.is_empty(), "keys under " + heading)
		eq(documented, listed, heading)


## The keys of the table rows ("| `key` | ...") between the heading and the next "## ".
func _keys_under(text: String, heading: String) -> Array[String]:
	var found: Array[String] = []
	var inside := false
	for line in text.replace("\r", "").split("\n"):
		if line.begins_with("## "):
			inside = line == heading
		elif inside and line.begins_with("| `"):
			found.append(line.get_slice("`", 1))
	return found
