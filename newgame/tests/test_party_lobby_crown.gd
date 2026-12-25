## The lobby's town of houses: who joined has a house, a free place stays empty, and the big crown hangs in the sky.
extends "res://tests/case.gd"

const Gate := preload("res://scripts/party/screens/town_gate.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Town := preload("res://scripts/house/house_town.gd")
const TownState := preload("res://tests/town_state.gd")

const SCREEN := Vector2i(1280, 720)


func _town(crown: bool) -> Town:
	var party := Party.new([Result.Game.RALLY] as Array[int], RandomNumberGenerator.new())
	party.join(2, 1)
	party.player(1).name = "Ada"
	var gate := Gate.new()
	await mount(gate, SCREEN)
	gate.build(Gate.lots_of(party), 0.0, 0.0, Vector2.ZERO, crown)
	TownState.run(gate.view)
	var view: Node3D = gate.view
	return view as Town


func test_a_joined_player_has_a_house_and_a_free_place_stays_empty() -> void:
	var view: Town = await _town(false)
	check(view.house_of(1) != null and view.toy_of(1) != null, "seat 2's house and toy")
	eq([view.house_of(0), view.house_of(2)], [null, null], "free places")


func test_the_crown_hangs_only_where_it_is_asked_for() -> void:
	for crown: bool in [true, false]:
		var view: Town = await _town(crown)
		eq((view.get_node("Built/Surroundings/Crown") as Node3D).visible, crown, "crown %s" % crown)
