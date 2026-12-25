## One line of a roster: a player who gets a car in a race, whether or not their phone is here. Data only.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")

## The player's number, which finds their phone again.
var number: int
## Their seat on the link, which orders the cars.
var seat: int
## What they have so far: most points start in front.
var points: int
## The color and hat they picked.
var look: PlayerLook


## With no look named it follows from the seat.
func _init(of_number: int, of_seat: int, with_points: int, picked: PlayerLook = null) -> void:
	number = of_number
	seat = of_seat
	points = with_points
	look = picked if picked != null else PlayerLook.of_seat(of_seat)
