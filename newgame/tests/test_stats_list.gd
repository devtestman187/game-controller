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

## The doc's headings for the lists that belong to no game, and the list each one stands for.
const OTHER_SECTIONS: Array[Array] = [
	["## Pages: seconds on each page", StatList.Other.PAGES],
	["## Scenes: shown and skipped", StatList.Other.SCENES],
	["## Each scene: shown and skipped", StatList.Other.SCENE],
	["## Start", StatList.Other.START],
	["## Joining", StatList.Other.JOIN],
	["## Each player: errors and fun", StatList.Other.PLAYER_MORE],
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


func test_the_fun_answer_is_sent_like_the_rest() -> void:
	check(StatList.other_keys(StatList.Other.PLAYER_MORE).has("fun"), "fun is listed with a player's errors")


func test_the_lists_that_belong_to_no_game_hold_the_expected_keys() -> void:
	var expected := {
		StatList.Other.PAGES: ["title", "lobby", "setup", "goal", "card", "results", "trophy", "town", "end", "pause"],
		StatList.Other.SCENES: ["podium", "trophy", "town", "end"],
		StatList.Other.SCENE: ["shown", "skipped"],
		StatList.Other.START: ["loadS", "firstGameS"],
		StatList.Other.JOIN: ["tries", "tookS", "failed"],
		StatList.Other.PLAYER_MORE: ["errors", "fun"],
	}
	for which: int in expected:
		eq(_sorted(StatList.other_keys(which)), _sorted(expected[which]), "list %d" % which)


func test_the_doc_holds_the_same_keys_as_the_list() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../docs/play-stats.md")
	var text := FileAccess.get_file_as_string(path)
	check(text != "", "docs/play-stats.md read")
	for section in SECTIONS:
		_check_doc(text, section[0], StatList.keys(section[1], section[2]))
	for section in OTHER_SECTIONS:
		_check_doc(text, section[0], StatList.other_keys(section[1]))


func _check_doc(text: String, heading: String, listed: Array[String]) -> void:
	var documented := _keys_under(text, heading)
	check(not documented.is_empty(), "keys under " + heading)
	eq(_sorted(documented), _sorted(listed), heading)


func _sorted(keys: Array) -> Array:
	var copy := keys.duplicate()
	copy.sort()
	return copy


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
