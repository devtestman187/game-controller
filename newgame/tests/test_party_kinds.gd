## The table of kinds, and what follows from it: prize words and which end of a game gives a cup.
extends "res://tests/party_kinds_case.gd"

const Points := preload("res://scripts/party/party_points.gd")
const Rewards := preload("res://scripts/party/party_rewards.gd")
const Games := preload("res://scripts/party/party_games.gd")
const HostServer := preload("res://scripts/join/host_server.gd")


func test_the_table_has_rally_and_shape_race_as_the_plan_names_them() -> void:
	var rally := Kinds.row(RALLY)
	var shape := Kinds.row(SHAPE)
	eq(Kinds.table.size(), 2, "rows")
	eq([rally.title, shape.title], ["Rally", "Shape Race"], "names")
	# A party's own cap (4 today) is the host's; each game is written for every seat.
	eq([rally.fewest, rally.most, shape.fewest, shape.most], [1, 8, 1, 8], "players")
	eq([rally.teams, shape.teams], [false, true], "teams")
	eq([rally.places, shape.places], [true, false], "places")
	eq([rally.head_start, shape.head_start], [0, 0], "head start")
	check(Kinds.row(7) == null, "an unknown id has no row")


func test_with_phones_and_alone_both_games_are_offered() -> void:
	eq(Kinds.offered(true), _ids([RALLY, SHAPE]), "with phones")
	eq(Kinds.offered(false), _ids([RALLY, SHAPE]), "alone")


func test_a_kind_fits_from_its_fewest_to_its_most_players() -> void:
	var row := _made_up(BALLOONS)
	row.fewest = 2
	row.most = 4
	eq([Kinds.fits(BALLOONS, 1), Kinds.fits(BALLOONS, 2), Kinds.fits(BALLOONS, 4), Kinds.fits(BALLOONS, 5)],
			[false, true, true, false], "two to four")
	eq([Kinds.fits(RALLY, 8), Kinds.fits(RALLY, 9), Kinds.fits(7, 2)], [true, false, false], "rally, unknown")


func test_a_floor_takes_the_prize_word_of_the_result_else_of_its_kind() -> void:
	_made_up(BALLOONS)
	var result := Result.new()
	eq(Kinds.prize_word(result), "", "a Rally")
	result.kind = BALLOONS as Result.Game
	eq(Kinds.prize_word(result), "balloon", "the kind's")
	result.puzzle = "kite"
	eq(Kinds.prize_word(result), "kite", "the result's")


func test_a_kind_without_places_gives_its_winners_a_statue_of_its_prize() -> void:
	_made_up(BALLOONS)
	var result := Result.new()
	result.kind = BALLOONS as Result.Game
	result.teams = Result.Teams.SIDES
	result.sides = [PackedInt32Array([1]), PackedInt32Array([2])]
	result.winner = 1
	var party := _party(2)
	Points.award(party.players, result, false)
	Rewards.give(party.players, result)
	# The winning side 3 stars, the other 1 (plan section 3).
	eq(_entries(party), ["balloon1", "balloon3"], "floors")
	eq(_rewards(party), [[], ["statue:balloon"]], "statues")


func test_a_kind_with_places_scores_by_place_and_gives_a_cup() -> void:
	_made_up(KITES, true)
	var result := Result.new()
	result.kind = KITES as Result.Game
	result.places = [2, 1]
	var party := _party(2)
	Points.award(party.players, result, false)
	Rewards.give(party.players, result)
	# First 3 points, second 2.
	eq(_points(party), [2, 3], "points")
	eq(_rewards(party), [[], ["cup"]], "cup")


## The party would wait for ever for a game that nobody runs; one a page plays is that page's to start and to end.
func test_a_kind_nobody_can_play_is_passed_over_and_one_a_page_plays_is_not() -> void:
	_made_up(BALLOONS)
	for page_played: Array[int] in [_ids([]), _ids([BALLOONS])]:
		var server := HostServer.new()
		var games := Games.new(server, RandomNumberGenerator.new(), page_played)
		var party := _party(1, [BALLOONS])
		_ask(party, Party.SCREEN, Asks.What.START)
		party.step(CARD_MS)
		games.follow(party)
		var passed_over := page_played.is_empty()
		eq(party.phase, Party.Phase.BOARD if passed_over else Party.Phase.GAME, "left to a page: %s" % [page_played])
		eq(party.games_played, int(passed_over), "games played")
		games.close()
		server.free()


func _entries(party: Party) -> Array:
	return party.players.map(func(player: Player) -> String: return player.entries[-1].text())


func _rewards(party: Party) -> Array:
	return party.players.map(func(player: Player) -> Array:
		return player.rewards.map(func(reward: RefCounted) -> String: return str(reward.call("text"))))
