## The party's points tables, each worked out by hand from the plan's "Rules".
extends "res://tests/case.gd"

const Look := preload("res://scripts/party/party_look.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Points := preload("res://scripts/party/party_points.gd")
const Result := preload("res://scripts/party/party_result.gd")


func _rally(places: Array[int], away: Array[int] = []) -> Result:
	var result := Result.new()
	result.places = places
	result.away = away
	return result


func _shape_alone(number: int, finished: bool) -> Result:
	var result := Result.new()
	result.kind = Result.Game.SHAPE_RACE
	result.places = [number]
	result.finished = finished
	return result


## Players 1 and 2 against players 3 and 4.
func _sides(winner: int) -> Result:
	var result := Result.new()
	result.kind = Result.Game.SHAPE_RACE
	result.teams = Result.Teams.SIDES
	result.sides = [PackedInt32Array([1, 2]), PackedInt32Array([3, 4])]
	result.winner = winner
	return result


func _together(finished: bool) -> Result:
	var result := Result.new()
	result.kind = Result.Game.SHAPE_RACE
	result.teams = Result.Teams.TOGETHER
	result.sides = [PackedInt32Array([1, 2, 3])]
	result.finished = finished
	return result


func _players(points: Array[int]) -> Array[Player]:
	var players: Array[Player] = []
	for i in points.size():
		var player := Player.new()
		player.number = i + 1
		player.points = points[i]
		players.append(player)
	return players


func _points_of(players: Array[Player]) -> Array[int]:
	var points: Array[int] = []
	for player in players:
		points.append(player.points)
	return points


func test_a_new_look_is_blue_with_the_ears() -> void:
	var look := Look.new()
	eq([look.color, look.animal, look.hat], [0, "bear", "none"], "color, animal and hat")


func test_rally_places_give_3_2_1_1() -> void:
	eq(Points.gains(_rally([4, 2, 3, 1]), false), {4: 3, 2: 2, 3: 1, 1: 1}, "four phones")


func test_computer_cars_take_places_and_keep_no_points() -> void:
	# Alone and second of four: the computer car in front took the 3.
	eq(Points.gains(_rally([0, 1, 0, 0]), false), {1: 2}, "second alone")
	eq(Points.gains(_rally([0, 0, 0, 1]), false), {1: 1}, "fourth alone")


func test_places_5_to_8_give_1() -> void:
	eq(Points.gains(_rally([1, 2, 3, 4, 5, 6, 7, 8]), false),
		{1: 3, 2: 2, 3: 1, 4: 1, 5: 1, 6: 1, 7: 1, 8: 1}, "eight players")


func test_one_player_alone_in_a_game_gets_the_first_place_points() -> void:
	eq(Points.gains(_rally([1]), false), {1: 3}, "one player")


func test_shape_race_alone_gives_3_if_finished_else_1() -> void:
	eq(Points.gains(_shape_alone(1, true), false), {1: 3}, "finished")
	eq(Points.gains(_shape_alone(1, false), false), {1: 1}, "time up")


func test_the_winning_side_gets_3_each_and_the_other_1_each() -> void:
	eq(Points.gains(_sides(0), false), {1: 3, 2: 3, 3: 1, 4: 1}, "first side wins")
	eq(Points.gains(_sides(1), false), {1: 1, 2: 1, 3: 3, 4: 3}, "second side wins")


func test_a_draw_gives_2_each() -> void:
	eq(Points.gains(_sides(Result.DRAW), false), {1: 2, 2: 2, 3: 2, 4: 2}, "draw")


func test_one_team_together_gets_3_each_or_1_each() -> void:
	eq(Points.gains(_together(true), false), {1: 3, 2: 3, 3: 3}, "finished")
	eq(Points.gains(_together(false), false), {1: 1, 2: 1, 3: 1}, "not finished")


func test_the_last_game_counts_double_in_rally() -> void:
	# 3, 2, 1, 1 doubled.
	eq(Points.gains(_rally([1, 2, 3, 4]), true), {1: 6, 2: 4, 3: 2, 4: 2}, "rally")
	eq(Points.gains(_rally([0, 1]), true), {1: 4}, "behind a computer")
	eq(Points.gains(_rally([1, 2, 3, 4, 5]), true), {1: 6, 2: 4, 3: 2, 4: 2, 5: 2}, "fifth")


func test_the_last_game_counts_double_in_shape_race() -> void:
	eq(Points.gains(_shape_alone(1, true), true), {1: 6}, "alone, finished")
	eq(Points.gains(_shape_alone(1, false), true), {1: 2}, "alone, time up")
	eq(Points.gains(_sides(0), true), {1: 6, 2: 6, 3: 2, 4: 2}, "sides")
	eq(Points.gains(_sides(Result.DRAW), true), {1: 4, 2: 4, 3: 4, 4: 4}, "draw")
	eq(Points.gains(_together(true), true), {1: 6, 2: 6, 3: 6}, "together, finished")
	eq(Points.gains(_together(false), true), {1: 2, 2: 2, 3: 2}, "together, not finished")


func test_away_gets_1_and_the_players_behind_move_up() -> void:
	# Player 1 came in first but away: 2 is first, 3 second, 4 third.
	eq(Points.gains(_rally([1, 2, 3, 4], [1]), false), {1: 1, 2: 3, 3: 2, 4: 1}, "winner away")
	# A computer car keeps its place while the away player before it leaves theirs.
	eq(Points.gains(_rally([2, 0, 1], [2]), false), {2: 1, 1: 2}, "behind a computer")


func test_away_gets_2_in_the_last_game() -> void:
	eq(Points.gains(_rally([1, 2], [1]), true), {1: 2, 2: 6}, "rally")


func test_away_gets_1_in_shape_race_and_team_games() -> void:
	var alone := _shape_alone(1, true)
	alone.away = [1]
	eq(Points.gains(alone, false), {1: 1}, "alone")
	var sides := _sides(0)
	sides.away = [2]
	eq(Points.gains(sides, false), {1: 3, 2: 1, 3: 1, 4: 1}, "winning side")
	var draw := _sides(Result.DRAW)
	draw.away = [3]
	eq(Points.gains(draw, false), {1: 2, 2: 2, 3: 1, 4: 2}, "draw")
	var together := _together(true)
	together.away = [1]
	eq(Points.gains(together, false), {1: 1, 2: 3, 3: 3}, "together")


func test_a_player_gone_after_the_finish_keeps_place_and_points() -> void:
	# The result does not list them as away, whatever their phone does later.
	var players := _players([0, 0])
	players[0].here = false
	players[1].here = true
	Points.award(players, _rally([1, 2]), false)
	eq(_points_of(players), [3, 2] as Array[int], "place kept")


func test_a_skipped_game_gives_nobody_anything() -> void:
	var result := _rally([1, 2], [2])
	result.skipped = true
	var players := _players([5, 4])
	eq(Points.award(players, result, true), {}, "gains")
	eq(_points_of(players), [5, 4] as Array[int], "points")


func test_award_adds_to_the_points_already_there() -> void:
	var players := _players([5, 4, 7])
	# 2 wins and 1 is second; 3 is in the party and named nowhere, so gets the 1 star's point.
	eq(Points.award(players, _rally([2, 1]), false), {2: 3, 1: 2, 3: 1}, "gains")
	eq(_points_of(players), [7, 7, 8] as Array[int], "5+2, 4+3, 7+1")


func test_the_most_points_is_champion() -> void:
	eq(Points.champions(_players([4, 9, 8])), [2] as Array[int], "one champion")
	eq(Points.champions(_players([0])), [] as Array[int], "one player, no points")
	eq(Points.champions(_players([0, 0, 0])), [] as Array[int], "nobody above 0")
	eq(Points.champions(_players([0, 1])), [2] as Array[int], "one point is enough")


func test_equal_points_share_the_win() -> void:
	eq(Points.champions(_players([9, 3, 9])), [1, 3] as Array[int], "two of three")
	eq(Points.champions(_players([2, 2, 2, 2, 2, 2, 2, 2])),
		[1, 2, 3, 4, 5, 6, 7, 8] as Array[int], "all eight")
