## What the flat signs of one lot show: plain data, one for each lot of the layout.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")

## A free lot has no sign at all.
var taken := false
var name := ""
## The player's color, an index into the player colors.
var color := 0
## The player's seat, 1 to 8.
var seat := 1
## What the player picked, on the gray head of an away player; empty for the seat's own.
var hat := ""
var animal := ""
var face := ""
var points := 0
## Rewards that have no room on the lot, for the "+2" sign.
var more := 0
var ready := false
var away := false


## Whose head an away card shows; its color does not matter there, as the head is gray.
func head_look() -> PlayerLook:
	var look := PlayerLook.of_seat(seat)
	if hat != "":
		look.hat = hat
	if animal != "":
		look.animal = animal
		look.face = face
	return look


static func of(called: String, seat_color: int, won_points: int) -> RefCounted:
	var out := new()
	out.taken = true
	out.name = called
	out.color = seat_color
	out.seat = seat_color + 1
	out.points = won_points
	return out
