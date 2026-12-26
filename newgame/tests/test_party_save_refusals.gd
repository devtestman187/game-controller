## A save that was changed or damaged gives no party. Each case changes one thing in a save that is believed.
extends "res://tests/party_case.gd"

const Save := preload("res://scripts/party/party_save.gd")
const PartyChecks := preload("res://scripts/join/party_checks.gd")


## A believed save: two players, numbers and seats 1 and 2, three games, none played.
func _good() -> Dictionary:
	var players: Array = []
	for i: int in [1, 2]:
		players.append({
			"number": i, "seat": i, "name": "Ace",
			"parts": {"color": 0, "hat": "ears"},
			"points": 0, "secret_hash": "", "rewards": [], "entries": [],
		})
	return {"length": 3, "turn": 1, "kinds": [0], "played": 0, "highest": 2, "players": players}


func _believed(data: Dictionary) -> bool:
	return Save.from_data(data, RandomNumberGenerator.new()) != null


## Each value in turn in place of the good one, at the path of keys and indices; none may be believed.
func _refuse(path: Array, values: Array) -> void:
	check(_believed(_good()), "the unchanged save is believed")
	for value: Variant in values:
		var data := _good()
		var holder: Variant = data
		for step: Variant in path.slice(0, -1):
			holder = holder[step]
		holder[path.back()] = value
		check(not _believed(data), "%s = %s is refused" % [path, var_to_str(value)])


func _accept(path: Array, values: Array) -> void:
	for value: Variant in values:
		var data := _good()
		var holder: Variant = data
		for step: Variant in path.slice(0, -1):
			holder = holder[step]
		holder[path.back()] = value
		check(_believed(data), "%s = %s is believed" % [path, var_to_str(value)])


func test_length_is_3_5_or_7() -> void:
	_accept(["length"], [3.0, 5, 7])
	_refuse(["length"], [0, 4, 8, -3, 3.5, "3", true, null, [3], INF, NAN])


func test_turn_is_a_whole_number_from_0() -> void:
	_accept(["turn"], [0, 1000000000])
	_refuse(["turn"], [-1, 1000000001, 1.5, 1e30, "1", false, null])


func test_kinds_are_1_to_7_games_the_party_knows() -> void:
	_accept(["kinds"], [[1], [1.0, 0.0], [0, 1, 0, 1, 0, 1, 0]])
	_refuse(["kinds"], [[], [2], [-1], [0.5], ["0"], [0, null], [0, 0, 0, 0, 0, 0, 0, 0], 0, {}, null])


func test_played_is_0_to_the_length() -> void:
	_accept(["played"], [0, 3])
	_refuse(["played"], [-1, 4, 0.5, "0", null])


func test_highest_number_is_at_least_every_players() -> void:
	_accept(["highest"], [2, 9])
	_refuse(["highest"], [1, 0, -1, 2.5, "2", null, 1000001])


func test_there_are_1_to_8_players() -> void:
	var nine: Array = []
	for i in range(1, 10):
		var player: Dictionary = _good()["players"][0]
		player["number"] = i
		player["seat"] = mini(i, 8)
		nine.append(player)
	var data := _good()
	data["highest"] = 9
	data["players"] = nine.slice(0, 8)
	check(_believed(data), "eight are believed")
	data["players"] = nine
	check(not _believed(data), "nine are refused")
	_refuse(["players"], [[], {}, null, "Ace", [null], [1]])


func test_two_players_never_share_a_number_or_a_seat() -> void:
	_refuse(["players", 1, "number"], [1])
	_refuse(["players", 1, "seat"], [1])


func test_a_players_number_and_seat_are_in_range() -> void:
	_refuse(["players", 0, "number"], [0, -1, 3, 1.5, "1", null])
	_accept(["players", 0, "seat"], [8])
	_refuse(["players", 0, "seat"], [0, 9, -1, 1.5, "1", null])


func test_a_name_is_a_string_of_at_most_10() -> void:
	_accept(["players", 0, "name"], ["", "W".repeat(10)])
	_refuse(["players", 0, "name"], ["W".repeat(11), 5, null, ["Ace"]])


## The good save with this many games played; each player is given as [entries, points].
func _holding(played: int, first: Array, second: Array, length := 3) -> Dictionary:
	var data := _good()
	data["length"] = length
	data["played"] = played
	var sides := [first, second]
	for i in sides.size():
		data["players"][i]["entries"] = sides[i][0]
		data["players"][i]["points"] = sides[i][1]
	return data


## Points are the stars of the entries; the most seven games give is 6x3 + 2x3 = 24.
func test_points_are_a_whole_number_of_the_entries_stars() -> void:
	_accept(["players", 0, "points"], [0.0])
	_refuse(["players", 0, "points"], [-1, 1, 901, 999, 1000, 2.5, "2", null])
	var most: Array = ["-3", "-3", "-3", "-3", "-3", "-3", "-3x"]
	var data := _holding(7, [most, 24], [most, 24], 7)
	data["players"][0]["points"] = 24.0
	check(_believed(data), "24 points of seven games are believed")


func test_an_entry_text_has_its_form() -> void:
	# The longest puzzle id is 12 letters.
	for text: String in ["-1", "-3x", "a1", "lighthouse3", "rocket3x", "box2", "abcdefghijkl2"]:
		check(PartyChecks.is_entry(text), "%s is an entry" % text)
	for text: String in ["", "-", "1", "x", "3x", "-0", "-4", "-33", "house", "house0", "House3", "house3X",
			"house3xx", "--3", "ho use3", "abcdefghijklm2", "cup"]:
		check(not PartyChecks.is_entry(text), "'%s' is no entry" % text)


func test_entries_are_a_list_of_entry_texts() -> void:
	check(_believed(_holding(1, [["-3"], 3], [["house2"], 2])), "one game each is believed")
	for value: Variant in ["-3", [3], [null], ["-4"], ["cup"], {}, null]:
		check(not _believed(_holding(1, [value, 3], [["-2"], 2])), "%s is refused" % var_to_str(value))


func test_there_are_no_more_entries_than_games_played() -> void:
	var two := [["-1", "-1"], 2]
	check(_believed(_holding(2, two, two)), "two of two games")
	check(not _believed(_holding(1, two, two)), "two of one game")


func test_every_player_has_as_many_entries() -> void:
	# Fewer entries than games: a skipped game.
	var one := [["-2"], 2]
	check(_believed(_holding(2, [["-1"], 1], one)), "one each")
	check(not _believed(_holding(2, [["-1", "-1"], 2], one)), "two and one")
	check(not _believed(_holding(2, [[], 0], one)), "none and one")


func test_the_points_are_the_sum_of_the_stars() -> void:
	var high := ["-3", "house2"]
	var low := ["-1", "house2"]
	check(_believed(_holding(2, [high, 5], [low, 3])), "3+2 and 1+2")
	check(not _believed(_holding(2, [high, 4], [low, 3])), "one too few")
	check(not _believed(_holding(2, [high, 5], [low, 4])), "the second's one too many")
	# 1 + 1 + 2x2 = 6.
	var doubled := ["-1", "-1", "-2x"]
	check(_believed(_holding(3, [doubled, 6], [doubled, 6])), "a double counts twice")
	check(not _believed(_holding(3, [doubled, 4], [doubled, 4])), "a double counted once")


func test_only_the_last_game_of_a_whole_party_is_double() -> void:
	var last := [["-1", "-2x"], 5]
	check(_believed(_holding(3, last, last)), "the last one, after a skip")
	check(not _believed(_holding(2, last, last)), "a game still to play")
	var early := [["-2x", "-1"], 5]
	check(not _believed(_holding(3, early, early)), "not the last entry")
	var twice := [["-1x", "-2x"], 6]
	check(not _believed(_holding(3, twice, twice)), "two doubles")
	check(not _believed(_holding(3, last, [["-1", "-2"], 3])), "double for one player only")


func test_the_secret_hash_is_empty_or_64_lowercase_hex() -> void:
	_accept(["players", 0, "secret_hash"], ["", "0123456789abcdef".repeat(4)])
	var short := "a".repeat(63)
	_refuse(["players", 0, "secret_hash"], [short, short + "aa", short + "A", short + "g", short + " ", 0, null])


## There are 8 colors, 0 to 7, which a save must have right. A hat, animal or face that is missing or that nobody can
## have (the cap worn to the side is a camera's, not a player's) falls back and refuses nothing.
func test_a_look_needs_one_of_the_colors_and_takes_any_hat() -> void:
	_accept(["players", 0, "parts", "color"], [0, 7.0])
	_refuse(["players", 0, "parts", "color"], [-1, 8, 0.5, "0", null])
	_accept(["players", 0, "parts", "hat"], ["ears", "none", "antenna", "bow", "cap", "tuft", "party"])
	_accept(["players", 0, "parts", "hat"], ["", "Ears", "cap_side", "crown", 0, null, ["ears"]])
	_accept(["players", 0, "parts", "animal"], ["lion", "", "horse", 3, null])
	_accept(["players", 0, "parts", "face"], ["angel", "", "frown", 3, null])
	_refuse(["players", 0, "parts"], [[], null, {}])


func test_a_missing_or_an_extra_field_is_refused() -> void:
	check(_believed(_good()), "the unchanged save is believed")
	for key: String in _good():
		var data := _good()
		data.erase(key)
		check(not _believed(data), "without " + key)
	var player: Dictionary = _good()["players"][0]
	for key: String in player:
		var data := _good()
		var holder: Dictionary = data["players"][0]
		holder.erase(key)
		check(not _believed(data), "player without " + key)
	_refuse(["more"], [1])
	_refuse(["players", 0, "more"], [1])
	_refuse(["players", 0, "parts", "more"], [1])
