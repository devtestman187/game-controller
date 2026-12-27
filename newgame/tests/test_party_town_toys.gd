## The big screen's town follows a player's animal and face, also when nothing else about them changes.
extends "res://tests/case.gd"

const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const Party := preload("res://scripts/party/party.gd")
const PlayerLook := preload("res://scripts/player_look.gd")


func test_another_animal_or_face_alone_changes_the_town() -> void:
	for changed: Array in [["cat", "smile"], ["bear", "wink"]]:
		var kinds: Array[int] = [0]
		var party := Party.new(kinds, RandomNumberGenerator.new())
		var player := party.join(1, 1)
		player.look.dress(PlayerLook.new(0, "bow", "bear", "smile"))
		var gate := TownGate.new()
		await mount(gate, SIZES[0])
		gate.build(TownGate.lots_of(party), 0.0, 0.0)
		check(not gate.would_change(TownGate.lots_of(party), 0.0, 0.0, Vector2.ZERO), "the same lots change nothing")
		player.look.dress(PlayerLook.new(0, "bow", changed[0], changed[1]))
		check(gate.would_change(TownGate.lots_of(party), 0.0, 0.0, Vector2.ZERO), "%s is built" % [changed])
		unmount()
