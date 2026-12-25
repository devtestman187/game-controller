## The game's limits have one home: seats at a party, cars in a race, players of a party today and the rules' step.
## The values are the spec's, written here by hand; the readers must agree with them, not the other way round.
extends "res://tests/case.gd"

const Limits := preload("res://scripts/limits.gd")
const Codec := preload("res://scripts/join/codec.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")


func test_a_party_has_eight_seats() -> void:
	eq(Limits.SEATS, 8, "seats at a party")


func test_a_race_has_four_cars() -> void:
	eq(Limits.RACE_CARS, 4, "cars in a race")


func test_a_party_has_four_players_today() -> void:
	eq(Limits.PARTY_PLAYERS, 4, "players of a party today")


func test_the_rules_step_is_one_sixtieth_of_a_second() -> void:
	eq(Limits.STEP_S, 1.0 / 60.0, "rules step in seconds")


## The messages take more than a race holds today: 8 cars and the colors 0 to 7.
func test_the_race_message_takes_eight_cars_and_eight_colors() -> void:
	eq([Codec.RACE_MAX_CARS, Codec.RACE_MAX_COLOR], [8, 7], "cars and last color of a race message")


## No two players have one color.
func test_there_is_a_color_for_every_seat() -> void:
	check(Limits.SEATS <= PlayerColors.COLORS.size(),
		"%d seats and %d colors" % [Limits.SEATS, PlayerColors.COLORS.size()])
