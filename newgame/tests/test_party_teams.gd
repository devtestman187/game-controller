## Who plays with whom (party_teams.gd): dealt by luck from the party's seed, new partners each Shape Race, at most 2 a
## side with somebody on each, a trade when two players both ask, and "One team".
extends "res://tests/case.gd"

const Teams := preload("res://scripts/party/party_teams.gd")
const Result := preload("res://scripts/party/party_result.gd")

## Player numbers that are not seats, so that nothing can lean on 1, 2, 3, 4.
const FOUR: Array[int] = [3, 5, 9, 12]
const THREE: Array[int] = [3, 5, 9]
const TWO: Array[int] = [3, 5]
## Enough seeds that a fair deal shows every choice.
const SEEDS := 60


func _numbers(side: PackedInt32Array) -> Array[int]:
	var out: Array[int] = []
	for number in side:
		out.append(number)
	out.sort()
	return out


func _with(teams: Teams, side: int) -> Array[int]:
	return _numbers(teams.sides()[side])


func _partner(teams: Teams, number: int) -> int:
	for other in _with(teams, teams.side_of(number)):
		if other != number:
			return other
	return 0


## Who is alone on their side; 0 when nobody is.
func _alone(teams: Teams) -> int:
	for side: PackedInt32Array in teams.sides():
		if side.size() == 1:
			return side[0]
	return 0


func test_two_players_stand_one_against_one() -> void:
	for seed_value in 10:
		for race in 3:
			var teams := Teams.new(TWO, seed_value, race)
			eq(_with(teams, Teams.LEFT).size(), 1, "left, seed %d race %d" % [seed_value, race])
			eq(_with(teams, Teams.RIGHT).size(), 1, "right")
			eq(teams.side_of(3) + teams.side_of(5), 1, "one on each")


func test_three_players_are_two_against_one_and_everybody_is_alone_once_in_three() -> void:
	for seed_value in 10:
		var alone: Array[int] = []
		for race in 3:
			var teams := Teams.new(THREE, seed_value, race)
			eq(_with(teams, Teams.LEFT).size(), 2, "the pair, seed %d" % seed_value)
			eq(_with(teams, Teams.RIGHT).size(), 1, "the one")
			alone.append(_alone(teams))
		alone.sort()
		eq(alone, THREE, "alone once each, seed %d" % seed_value)


func test_four_players_get_three_different_partners_in_three_races() -> void:
	for seed_value in 10:
		var partners: Array[int] = []
		for race in 3:
			var teams := Teams.new(FOUR, seed_value, race)
			eq(_with(teams, Teams.LEFT).size(), 2, "two a side, seed %d" % seed_value)
			eq(_with(teams, Teams.RIGHT).size(), 2, "two a side")
			partners.append(_partner(teams, 3))
		partners.sort()
		eq(partners, [5, 9, 12] as Array[int], "partners of 3, seed %d" % seed_value)


func test_the_first_deal_is_by_luck_and_not_by_seat() -> void:
	var alone: Dictionary[int, bool] = {}
	var partners: Dictionary[int, bool] = {}
	var sides_of_first: Dictionary[int, bool] = {}
	for seed_value in SEEDS:
		alone[_alone(Teams.new(THREE, seed_value, 0))] = true
		partners[_partner(Teams.new(FOUR, seed_value, 0), 3)] = true
		sides_of_first[Teams.new(TWO, seed_value, 0).side_of(3)] = true
	eq(alone.size(), 3, "each of three is alone for some seed")
	eq(partners.size(), 3, "each of the others is the partner for some seed")
	eq(sides_of_first.size(), 2, "either side for some seed")


func test_the_same_seed_and_race_deal_the_same_sides() -> void:
	for race in 3:
		var one := Teams.new(FOUR, 77, race)
		var two := Teams.new(FOUR, 77, race)
		eq(one.sides(), two.sides(), "race %d" % race)


func test_more_than_four_are_dealt_to_sides_as_even_as_can_be() -> void:
	for spec: Array in [[5, 3, 2], [6, 3, 3], [8, 4, 4]]:
		var numbers: Array[int] = []
		for i in int(spec[0]):
			numbers.append(i + 1)
		var teams := Teams.new(numbers, 4, 0)
		eq(_with(teams, Teams.LEFT).size(), spec[1], "left of %d" % spec[0])
		eq(_with(teams, Teams.RIGHT).size(), spec[2], "right of %d" % spec[0])


func test_a_tap_on_a_side_with_room_moves_the_player() -> void:
	var teams := Teams.new(THREE, 1, 0)
	var mover: int = _with(teams, Teams.LEFT)[0]
	var stays: int = _with(teams, Teams.LEFT)[1]
	check(teams.tap(mover, Teams.RIGHT), "moved")
	eq(teams.side_of(mover), Teams.RIGHT, "over there")
	eq(_alone(teams), stays, "now the other one is alone")


func test_a_tap_on_a_full_side_moves_nobody() -> void:
	var teams := Teams.new(FOUR, 1, 0)
	var before := teams.sides()
	var asker: int = _with(teams, Teams.LEFT)[0]
	check(not teams.tap(asker, Teams.RIGHT), "refused")
	eq(teams.sides(), before, "nobody moved")


func test_two_players_who_both_tapped_trade_places() -> void:
	var teams := Teams.new(FOUR, 1, 0)
	var left := _with(teams, Teams.LEFT)
	var right := _with(teams, Teams.RIGHT)
	teams.tap(left[0], Teams.RIGHT)
	check(teams.tap(right[1], Teams.LEFT), "traded")
	eq(_with(teams, Teams.LEFT), _numbers(PackedInt32Array([left[1], right[1]])), "left")
	eq(_with(teams, Teams.RIGHT), _numbers(PackedInt32Array([left[0], right[0]])), "right")
	check(not teams.tap(left[1], Teams.RIGHT), "the old tap is used up")


func test_a_waiting_player_is_traded_even_when_the_other_side_has_room() -> void:
	var teams := Teams.new(THREE, 1, 0)
	var pair := _with(teams, Teams.LEFT)
	var one := _alone(teams)
	check(not teams.tap(one, Teams.LEFT), "the pair is full")
	check(teams.tap(pair[0], Teams.RIGHT), "traded")
	eq(_alone(teams), pair[0], "now alone")
	eq(_with(teams, Teams.LEFT), _numbers(PackedInt32Array([pair[1], one])), "left")


func test_each_side_keeps_somebody() -> void:
	var teams := Teams.new(TWO, 1, 0)
	var before := teams.sides()
	var was := teams.side_of(3)
	check(not teams.tap(3, 1 - was), "alone on a side, so it cannot empty")
	eq(teams.sides(), before, "nobody moved")
	check(teams.tap(5, 1 - teams.side_of(5)), "both asked, so they trade")
	eq(teams.side_of(3), 1 - was, "3 changed sides")


func test_a_tap_on_the_own_side_takes_the_wish_back() -> void:
	var teams := Teams.new(FOUR, 1, 0)
	var left := _with(teams, Teams.LEFT)
	var right := _with(teams, Teams.RIGHT)
	var before := teams.sides()
	teams.tap(left[0], Teams.RIGHT)
	teams.tap(left[0], Teams.LEFT)
	check(not teams.tap(right[0], Teams.LEFT), "nobody to trade with")
	eq(teams.sides(), before, "nobody moved")


func test_somebody_away_keeps_their_side() -> void:
	var teams := Teams.new(FOUR, 1, 0)
	var left := _with(teams, Teams.LEFT)
	var right := _with(teams, Teams.RIGHT)
	var before := teams.sides()
	teams.tap(left[0], Teams.RIGHT)
	teams.away(left[0])
	check(not teams.tap(right[0], Teams.LEFT), "no trade with somebody away")
	eq(teams.sides(), before, "nobody moved")


func test_a_tap_for_nobody_or_for_no_side_does_nothing() -> void:
	var teams := Teams.new(THREE, 1, 0)
	var before := teams.sides()
	check(not teams.tap(99, Teams.RIGHT), "no such player")
	check(not teams.tap(3, 2), "no such side")
	check(not teams.tap(3, -1), "no such side")
	eq(teams.side_of(99), Teams.NO_SIDE, "no side")
	eq(teams.sides(), before, "nobody moved")


func test_one_team_puts_everybody_on_one_side_and_nobody_changes() -> void:
	var teams := Teams.new(FOUR, 1, 0, true)
	eq(teams.sides().size(), 1, "one side")
	eq(_with(teams, 0), FOUR, "everybody")
	for number: int in FOUR:
		eq(teams.side_of(number), Teams.LEFT, "on it")
		check(not teams.tap(number, Teams.RIGHT), "no changing")
	eq(_with(teams, 0), FOUR, "still everybody")


func test_one_player_has_one_side() -> void:
	var one: Array[int] = [7]
	var teams := Teams.new(one, 1, 0)
	eq(teams.sides().size(), 1, "one side")
	eq(_with(teams, 0), one, "them")


func test_the_shape_races_played_come_from_the_games_played() -> void:
	var r := Result.Game.RALLY
	var s := Result.Game.SHAPE_RACE
	# The games so far of a party that takes turns, Rally first: after 0, 1, 2, 3, 4, 5 games 0, 0, 1, 1, 2, 2 races.
	var turns: Array[int] = [r, s]
	for spec: Array in [[0, 0], [1, 0], [2, 1], [3, 1], [4, 2], [5, 2]]:
		eq(Teams.races_played(turns, spec[0]), spec[1], "after %d games" % spec[0])
	# A list as long as the party, as a later kind will write it.
	var written: Array[int] = [r, s, s, r, s]
	eq(Teams.races_played(written, 3), 2, "two of the first three")
	var none: Array[int] = []
	eq(Teams.races_played(none, 3), 0, "no list")
