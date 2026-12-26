## Whole parties with a Shape Race to the end page: 1 to 4 phones, 3, 5 and 7 games, Rally and Shape Race in turns,
## new partners each time, one alone by turns among three, and "One team" with no page to pick sides.
extends "res://tests/party_shape_whole_case.gd"

const RALLY := Result.Game.RALLY
const SHAPE := Result.Game.SHAPE_RACE
## The Rally's points by place, the places being the party's player order.
const PLACES: Array[int] = [3, 2, 1, 1]

## Points by player number, added up by the spec's table.
var _total: Dictionary[int, int] = {}
## For each Shape Race: the sides in the party's player order.
var _races: Array[PackedInt32Array] = []


func test_1_phone_3_games() -> void:
	await _party(1, 3)


func test_2_phones_5_games() -> void:
	await _party(2, 5)


func test_3_phones_7_games_each_is_alone_once() -> void:
	await _party(3, 7)
	var alone: Array[int] = []
	for sides: PackedInt32Array in _races:
		eq([sides.count(0), sides.count(1)].count(1), 1, "2 against 1: %s" % sides)
		alone.append(sides.find(0) if sides.count(0) == 1 else sides.find(1))
	alone.sort()
	eq(alone, [0, 1, 2] as Array[int], "alone by turns")


func test_4_phones_7_games_new_partners_each_time() -> void:
	await _party(4, 7)
	var partners: Array[int] = []
	for sides: PackedInt32Array in _races:
		eq([sides.count(0), sides.count(1)], [2, 2], "2 against 2")
		for i in range(1, 4):
			if sides[i] == sides[0]:
				partners.append(i)
	partners.sort()
	eq(partners, [1, 2, 3] as Array[int], "the first player plays once with each other one")


func test_4_phones_with_one_team_5_games() -> void:
	await _party(4, 5, true)


func _party(count: int, length: int, one_team := false) -> void:
	SetupFile.new().set_one_team(one_team)
	await open_party(count)
	check(page.host.party_host.set_length(length), "%d games" % length)
	start_party()
	eq(party().length, length, "games")
	var want: Array[int] = []
	for i in length:
		want.append(RALLY if i % 2 == 0 else SHAPE)
	eq(party().kinds, want, "Rally and Shape Race take turns")
	_total.clear()
	for player in party().players:
		_total[player.number] = 0
	go(GOAL_PICTURES)
	screen(Asks.What.NEXT)
	for game in length:
		var last := game == length - 1
		if want[game] == RALLY:
			_rally(last)
		else:
			_shape(count, one_team)
		if not last:
			past_results(Party.Phase.BOARD)
			screen(Asks.What.NEXT)
	_to_end(count)
	SetupFile.new().set_one_team(false)


func _rally(last: bool) -> void:
	shows(["card"], ["card"], "at a Rally's card")
	rally_to_results()
	shows(["rally", "results"], ["results"], "at a Rally's results")
	for i in party().players.size():
		_total[party().players[i].number] += PLACES[i] * (2 if last else 1)


func _shape(count: int, one_team: bool) -> void:
	var picking := count > 1 and not one_team
	eq(party().phase, Party.Phase.TEAMS if picking else Party.Phase.CARD, "the sides' page or the card")
	if picking:
		shows(["teams"], ["teams"], "picking sides")
		_races.append(party().sides.duplicate())
		all_ready()
	shows(["card"], ["card"], "at a Shape Race's card")
	to_match()
	shows(["shape"], ["game", "hand"], "in a Shape Race")
	eq(game_match().boards.size(), 2 if picking else 1, "boards")
	match_to_results()
	shows(["shape", "results"], ["results"], "at its results")
	# Nothing placed when the time ran out: a draw between sides is 2 each, one board not finished 1 each.
	var each := 2 if picking else 1
	for player in party().players:
		eq(party().gains.get(player.number), each, "points of player %d" % player.number)
		_total[player.number] += each


func _to_end(count: int) -> void:
	past_results(Party.Phase.END)
	for i in count:
		var player := player_at(i)
		eq(player.points, _total[player.number], "points of phone %d at the end" % i)
		eq(player.entries.size(), party().length, "a floor for every game")
