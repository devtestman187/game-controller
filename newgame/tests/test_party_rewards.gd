## Who gets which reward for one game. Players are numbers from 1; 0 is a computer car.
extends "res://tests/case.gd"

const Rewards := preload("res://scripts/party/party_rewards.gd")
const Result := preload("res://scripts/party/party_result.gd")


## The rewards of a result, each as its text, by player number.
func _won(result: Result) -> Dictionary:
	var texts := {}
	var won := Rewards.earned(result)
	for number: int in won:
		texts[number] = won[number].text()
	return texts


func _rally(places: Array[int], away: Array[int] = []) -> Result:
	var result := Result.new()
	result.kind = Result.Game.RALLY
	result.places = places
	result.away = away
	return result


func _shape(teams: Result.Teams, finished: bool, away: Array[int] = []) -> Result:
	var result := Result.new()
	result.kind = Result.Game.SHAPE_RACE
	result.teams = teams
	result.finished = finished
	result.away = away
	result.puzzle = "house"
	return result


## Players 1 and 2 against 3 and 4.
func _sides(winner: int, away: Array[int] = []) -> Result:
	var result := _shape(Result.Teams.SIDES, false, away)
	result.sides = [PackedInt32Array([1, 2]), PackedInt32Array([3, 4])]
	result.winner = winner
	return result


func test_the_player_in_place_1_of_a_rally_gets_the_cup_alone() -> void:
	eq(_won(_rally([2, 1, 0])), {2: "cup"}, "cup")


func test_the_best_player_behind_a_computer_car_gets_the_small_car() -> void:
	eq(_won(_rally([0, 0, 3, 1])), {3: "car"}, "car")


func test_an_away_first_player_moves_the_next_one_up_to_the_cup() -> void:
	eq(_won(_rally([1, 2, 3], [1])), {2: "cup"}, "cup")


func test_an_away_player_behind_a_computer_leaves_the_car_to_the_next() -> void:
	eq(_won(_rally([0, 1, 2], [1])), {2: "car"}, "car")


func test_a_computer_after_an_away_player_still_counts_as_ahead() -> void:
	eq(_won(_rally([1, 0, 2], [1])), {2: "car"}, "car")


func test_a_rally_with_everybody_away_gives_nothing() -> void:
	eq(_won(_rally([1, 0, 2], [1, 2])), {}, "none")


func test_a_finished_shape_race_alone_gives_the_statue_of_its_puzzle() -> void:
	var result := _shape(Result.Teams.NONE, true)
	result.places = [1]
	eq(_won(result), {1: "statue:house"}, "statue")


func test_a_finished_one_team_gives_everybody_a_statue() -> void:
	var result := _shape(Result.Teams.TOGETHER, true)
	result.sides = [PackedInt32Array([1, 2, 3])]
	eq(_won(result), {1: "statue:house", 2: "statue:house", 3: "statue:house"}, "statues")


func test_an_away_player_of_a_finished_team_gets_none() -> void:
	var result := _shape(Result.Teams.TOGETHER, true, [2])
	result.sides = [PackedInt32Array([1, 2])]
	eq(_won(result), {1: "statue:house"}, "statue")


func test_each_winner_of_the_teams_gets_a_statue() -> void:
	eq(_won(_sides(1)), {3: "statue:house", 4: "statue:house"}, "the second side")


func test_a_winner_who_went_away_gets_none() -> void:
	eq(_won(_sides(0, [1])), {2: "statue:house"}, "the one still here")


func test_a_draw_gives_nothing() -> void:
	eq(_won(_sides(Result.DRAW)), {}, "none")


func test_an_unfinished_puzzle_gives_nothing() -> void:
	var alone := _shape(Result.Teams.NONE, false)
	alone.places = [1]
	eq(_won(alone), {}, "alone")
	var team := _shape(Result.Teams.TOGETHER, false)
	team.sides = [PackedInt32Array([1, 2])]
	eq(_won(team), {}, "one team")


func test_a_skipped_game_gives_nothing() -> void:
	var result := _rally([1, 2])
	result.skipped = true
	eq(_won(result), {}, "none")


func test_a_rewards_text_comes_back_as_the_same_reward() -> void:
	for text: String in ["cup", "car", "statue:house"]:
		eq(Rewards.Reward.of_text(text).text(), text, "the text")
	var statue := Rewards.Reward.of_text("statue:house")
	eq([statue.kind, statue.puzzle], ["statue", "house"], "its parts")
