## The list of games a party makes at Start: luck, no kind twice until all were played, the last one with places.
extends "res://tests/party_kinds_case.gd"

const Picker := preload("res://scripts/party/party_picker.gd")
const Save := preload("res://scripts/party/party_save.gd")

const SEEDS := 200


func test_two_kinds_take_turns_with_the_rally_first_and_last() -> void:
	for length: int in [3, 5, 7]:
		var want: Array[int] = []
		for i in length:
			want.append(RALLY if i % 2 == 0 else SHAPE)
		eq(_list([SHAPE, RALLY], 2, length, 1), want, "length %d" % length)


func test_with_two_kinds_the_last_one_has_places_also_when_it_is_the_second() -> void:
	_made_up(BALLOONS)
	_made_up(KITES, true)
	eq(_list([BALLOONS, KITES], 2, 3, 1), _ids([KITES, BALLOONS, KITES]), "kites last")


func test_one_kind_fills_the_list_and_no_chance_is_drawn() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var before := rng.state
	var list := Picker.list(_ids([RALLY]), _ids([]), 2, 5, rng)
	eq(list, _ids([RALLY, RALLY, RALLY, RALLY, RALLY]), "list")
	eq(rng.state, before, "chance left alone")


func test_games_allows_only_the_chosen_kinds_and_an_empty_choice_all() -> void:
	eq(_list([RALLY, SHAPE], 2, 3, 1, [SHAPE]), _ids([SHAPE, SHAPE, SHAPE]), "shape race only")
	eq(_list([RALLY, SHAPE], 2, 3, 1, [RALLY]), _ids([RALLY, RALLY, RALLY]), "rally only")
	eq(_list([RALLY, SHAPE], 2, 3, 1, [KITES]), _ids([RALLY, SHAPE, RALLY]), "nothing left of the choice")
	eq(_list([RALLY], 2, 3, 1, [SHAPE]), _ids([RALLY, RALLY, RALLY]), "choice not offered")


func test_a_kind_that_does_not_fit_the_players_is_left_out() -> void:
	_made_up(BALLOONS).most = 4
	eq(_list([RALLY, BALLOONS], 5, 3, 1), _ids([RALLY, RALLY, RALLY]), "five players")


func test_three_and_four_kinds_keep_every_rule_of_the_list() -> void:
	_made_up(BALLOONS)
	_made_up(KITES, true)
	for offered: Array in [[RALLY, SHAPE, BALLOONS], [RALLY, SHAPE, BALLOONS, KITES]]:
		for length: int in [3, 5, 7]:
			var firsts: Dictionary[int, bool] = {}
			var faults: Array[String] = []
			for seed_value in SEEDS:
				var list := _list(offered, 2, length, seed_value)
				firsts[list[0]] = true
				var fault := _fault(list, offered, length)
				if fault != "":
					faults.append("seed %d %s: %s" % [seed_value, list, fault])
			eq(faults.slice(0, 3), [] as Array[String], "%s of %d" % [offered, length])
			# With one kind that has places (the Rally, of three) and no more games than kinds, the Rally is the
			# last game and so never the first.
			var held_back := 1 if offered.size() == 3 and length == 3 else 0
			eq(firsts.size(), offered.size() - held_back, "luck: the first games of %s of %d" % [offered, length])


func test_the_same_chance_makes_the_same_list() -> void:
	_made_up(BALLOONS)
	for seed_value in 20:
		eq(_list([RALLY, SHAPE, BALLOONS], 2, 7, seed_value), _list([RALLY, SHAPE, BALLOONS], 2, 7, seed_value),
				"seed %d" % seed_value)


func test_start_writes_the_list_and_a_saved_party_goes_on_with_it() -> void:
	var party := _party(2, _ids([SHAPE, RALLY]))
	party.set_length(5)
	party.start()
	eq(party.kinds, _ids([RALLY, SHAPE, RALLY, SHAPE, RALLY]), "made at Start")
	var saved := Save.from_data(Save.to_data(party), RandomNumberGenerator.new())
	eq(saved.kinds, party.kinds, "after a restart")


func test_play_again_makes_a_new_list_from_what_is_offered() -> void:
	var party := _party(2, _ids([RALLY, SHAPE]))
	party.set_length(3)
	party.start()
	party.allowed = _ids([SHAPE])
	party.start()
	eq(party.kinds, _ids([SHAPE, SHAPE, SHAPE]), "second")
	party.allowed = _ids([])
	party.start()
	eq(party.kinds, _ids([RALLY, SHAPE, RALLY]), "third")


func _list(offered: Array, players: int, length: int, chance_seed: int, allowed: Array = []) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = chance_seed
	return Picker.list(_ids(offered), _ids(allowed), players, length, rng)


## The first rule the list breaks: its length, none twice until all were played (in each run of as many games as there
## are kinds), never twice in a row, the last one with places.
func _fault(list: Array[int], offered: Array, length: int) -> String:
	if list.size() != length:
		return "size"
	for start in range(0, length, offered.size()):
		var run := list.slice(start, start + offered.size())
		for kind: int in run:
			if run.count(kind) > 1:
				return "twice before all were played"
	for i in range(1, length):
		if list[i] == list[i - 1]:
			return "twice in a row"
	return "" if Kinds.has_places(list[-1]) else "last without places"
