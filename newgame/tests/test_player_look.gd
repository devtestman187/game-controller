## The one answer to "how does this player look": for now it follows from the seat, or from a car's color.
extends "res://tests/case.gd"

const PlayerLook := preload("res://scripts/player_look.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")

## By color: blue, orange, purple, teal, pink, yellow, red, green; the last two wear the cap and the bow again.
const HATS: Array[String] = ["ears", "antenna", "bow", "cap", "tuft", "party", "cap", "bow"]


func test_a_seat_has_its_own_color_and_that_colors_hat() -> void:
	for seat in range(1, 9):
		var look := PlayerLook.of_seat(seat)
		# Seats count from 1, colors from 0.
		eq([look.color, look.drawn_hat()], [seat - 1, HATS[seat - 1]], "seat %d" % seat)


func test_a_car_color_has_its_hat() -> void:
	for color in 8:
		var look := PlayerLook.of_color(color)
		eq([look.color, look.drawn_hat()], [color, HATS[color]], "color %d" % color)


func test_a_number_past_the_colors_wraps_to_a_look_that_exists() -> void:
	# 8 colors: 8 is the first again, -1 the last; seat 0 is one before seat 1, seat 9 is seat 1's.
	eq([PlayerLook.of_color(8).color, PlayerLook.of_color(-1).color], [0, 7], "colors")
	eq([PlayerLook.of_seat(0).color, PlayerLook.of_seat(9).color], [7, 0], "seats")


func test_the_ink_is_the_colors() -> void:
	eq(PlayerLook.of_seat(1).ink(), Color("#3494f3"), "seat 1 is blue")
	eq(PlayerLook.of_seat(3).ink(), Color("#8124bd"), "seat 3 is purple")


func test_a_cars_look_is_a_players_look() -> void:
	var car := CarLook.new("a", 1, "party", true)
	eq([car.id, car.color, car.hat, car.marked], ["a", 1, "party", true], "car")
	eq(car.ink(), Color("#f58703"), "orange")
