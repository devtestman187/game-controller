## Who picked which side, read out of the host's looks (team_sides.gd).
extends "res://tests/case.gd"

const Sides := preload("res://scripts/party/screens/team_sides.gd")
const Teams := preload("res://scripts/party/party_teams.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")


## One character a color: "0" is Left, "1" is Right, "-" is a free color; "2" and "3" are picks that are no side.
func test_each_color_has_the_side_its_player_picked() -> void:
	var looks := Message.looks(PlayerLook.new(1, "cap"), "--------", "01-23--1")
	var want: Array[int] = [Teams.LEFT, Teams.RIGHT, Teams.NO_SIDE, Teams.NO_SIDE, Teams.NO_SIDE, Teams.NO_SIDE,
			Teams.NO_SIDE, Teams.RIGHT]
	for color in want.size():
		eq(Sides.picked(looks, color), want[color], "color %d" % color)


func test_before_any_looks_nobody_has_a_side() -> void:
	eq(Sides.picked(null, 0), Teams.NO_SIDE, "no looks")
