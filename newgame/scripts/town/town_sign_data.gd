## What the flat signs of one lot show: plain data, one for each lot of the layout.
extends RefCounted

## A free lot has no sign at all.
var taken := false
var name := ""
## The player's color, an index into the player colors.
var color := 0
## The player's seat, 1 to 8, which picks the away sign's head.
var seat := 1
var points := 0
## Rewards that have no room on the lot, for the "+2" sign.
var more := 0
var ready := false
## Every player tied for the lead has it.
var leads := false
var away := false


static func of(called: String, seat_color: int, won_points: int) -> RefCounted:
	var out := new()
	out.taken = true
	out.name = called
	out.color = seat_color
	out.seat = seat_color + 1
	out.points = won_points
	return out
