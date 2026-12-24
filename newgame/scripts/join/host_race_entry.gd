## One line of a roster: a player who gets a car in a race, whether or not their phone is here. Data only.
extends RefCounted

## The player's number, which finds their phone again.
var number: int
## Their seat on the link, which orders the cars.
var seat: int
## What they have so far: most points start in front.
var points: int


func _init(of_number: int, of_seat: int, with_points: int) -> void:
	number = of_number
	seat = of_seat
	points = with_points
