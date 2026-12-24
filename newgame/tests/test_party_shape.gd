## The result of a Shape Race for one player, and what the party's table gives for it.
extends "res://tests/case.gd"

const PartyShape := preload("res://scripts/party/party_shape.gd")
const Points := preload("res://scripts/party/party_points.gd")
const Result := preload("res://scripts/party/party_result.gd")


func test_a_finished_puzzle_gives_3_points() -> void:
	var result := PartyShape.result(7, true)
	eq([result.kind, result.teams], [Result.Game.SHAPE_RACE, Result.Teams.NONE], "a Shape Race for one")
	eq(result.places, [7] as Array[int], "the player")
	eq(result.finished, true, "finished")
	eq(Points.gains(result, false), {7: 3} as Dictionary[int, int], "points")


func test_an_unfinished_puzzle_gives_1_point() -> void:
	var result := PartyShape.result(7, false)
	eq(result.finished, false, "not finished")
	eq(Points.gains(result, false), {7: 1} as Dictionary[int, int], "points")
