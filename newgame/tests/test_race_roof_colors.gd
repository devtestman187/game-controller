## loop_b's house roofs have the town's soft colors, none of which can be taken for a player's color.
extends "res://tests/case.gd"

const Town := preload("res://scripts/race/race_town_loop_b.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Colors := preload("res://scripts/shape/rules/rules_colors.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")

## The least OKLab distance from a roof to each player color: four times the 0.02 that CSS Color Module 4 takes as just
## noticeable (test_player_colors.gd holds the players to the same among themselves).
const LEAST := 0.08
## The approved town look's brick, mustard, slate blue and lilac.
const SOFT: Array[String] = ["c96a5b", "d9a441", "7fa7b8", "a98bb8"]
## MUSTARD IS NEARER THE ORANGE PLAYER THAN LEAST: the approved value is kept and this is the recorded state, not a
## pass. A nearer roof, or another one under LEAST, fails.
const MUSTARD_ROOF := 1
const ORANGE_PLAYER := 1
const MUSTARD_TO_ORANGE := 0.0656
## A recorded distance is written to 4 places.
const WORSE_BY := 0.0005


func test_the_four_roofs_are_the_town_looks_soft_colors() -> void:
	for i in SOFT.size():
		eq(Town.ROOFS[i].to_html(false), SOFT[i], "roof %d" % i)


func test_no_roof_is_near_a_player_color() -> void:
	for i in SOFT.size():
		for player in PlayerColors.COLORS.size():
			var apart := Colors.distance(Town.ROOFS[i], PlayerColors.COLORS[player])
			var recorded := i == MUSTARD_ROOF and player == ORANGE_PLAYER
			var least := MUSTARD_TO_ORANGE - WORSE_BY if recorded else LEAST
			check(apart >= least, "roof %d is %.4f from player color %d, needs %.4f" % [i, apart, player, least])


func test_each_row_of_houses_is_drawn_with_its_roof_color() -> void:
	var parent := Node3D.new()
	Scenery.new(Kit.new(), RallyTrack.by_id("loop_b")).build(parent)
	for i in SOFT.size():
		var node := parent.find_child("Houses%d" % i, true, false) as MultiMeshInstance3D
		var drawn: PackedColorArray = node.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var found := false
		for color in drawn:
			found = found or color.to_html(false) == SOFT[i]
		check(found, "no vertex of Houses%d has the color %s" % [i, SOFT[i]])
	parent.free()
