## The edges of loop_b: where the hedge is a wall, where the grass is, and how deep a car may go. Spots are the look
## sketch's tiles, which sit (1.55, 1.8) into the board. Expected values are worked out from the rule.
extends "res://tests/rally/rally_case.gd"

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")

const SHIFT := Vector2(1.55, 1.8)
const LEFT := -1.0
const RIGHT := 1.0


func _b() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


func _edges() -> RallyEdges:
	return RallyEdges.of(_b()) as RallyEdges


func _at(x: float, y: float) -> float:
	return _b().nearest_progress(x + SHIFT.x, y + SHIFT.y)


func _kind(side: float, progress: float) -> String:
	return RallyEdges.Kind.find_key(_edges().kind(side, progress))


func test_the_outer_side_is_wall_along_the_hedge_and_across_the_upper_right_gap() -> void:
	# The left straight, the top straight, the right side, the bottom right, and the gap between the runs.
	for spot: Vector2 in [Vector2(0, 4.2), Vector2(4.4, 0), Vector2(14.9, 5.4), Vector2(11, 8.4), Vector2(13.9, 2.7)]:
		eq(_kind(LEFT, _at(spot.x, spot.y)), "WALL", "left of %s" % spot)


func test_the_bottom_gap_and_the_notch_are_grass_on_the_outer_side() -> void:
	# Up the notch's right leg, along its top, down its left leg.
	for spot: Vector2 in [Vector2(7.2, 5.8), Vector2(5.5, 3.2), Vector2(3.8, 5.8)]:
		eq(_kind(LEFT, _at(spot.x, spot.y)), "GRASS", "left of %s" % spot)


func test_the_outer_grass_runs_from_about_tile_29_to_40_5() -> void:
	eq(_kind(LEFT, 28.0), "WALL", "tile 28")
	eq(_kind(LEFT, 30.0), "GRASS", "tile 30")
	eq(_kind(LEFT, 40.0), "GRASS", "tile 40")
	eq(_kind(LEFT, 41.5), "WALL", "tile 41.5")


func test_the_inner_side_is_grass_all_round() -> void:
	var walls := 0
	var s := 0.0
	while s < _b().length():
		walls += int(_edges().kind(RIGHT, s) != RallyEdges.Kind.GRASS)
		s += 0.5
	eq(walls, 0, "inner places that are not grass")


func test_the_depth_is_four_tenths_of_the_free_ground_at_most_0_45() -> void:
	# 0.4 x 0.5 = 0.2; 0.4 x 2 = 0.8, held at 0.45; no free ground, no depth.
	near(RallyEdges.depth_for(0.5, 0.0, 9.0), 0.2, 1e-6, "half a tile free")
	near(RallyEdges.depth_for(2.0, 0.0, 9.0), 0.45, 1e-6, "two tiles free")
	near(RallyEdges.depth_for(0.0, 0.0, 9.0), 0.0, 1e-6, "none free")


func test_an_inner_corner_is_at_most_0_3_deep() -> void:
	# A whole inner corner is 1, a straight 0.
	near(RallyEdges.depth_for(2.0, 1.0, 9.0), 0.3, 1e-6, "at the corner")
	# 0.4 x 0.5 = 0.2 is under the corner's 0.3 already.
	near(RallyEdges.depth_for(0.5, 1.0, 9.0), 0.2, 1e-6, "narrow corner")


func test_the_depth_goes_down_to_nothing_over_the_last_tile_before_a_wall() -> void:
	# 0.45 x 0.5 = 0.225.
	near(RallyEdges.depth_for(2.0, 0.0, 0.5), 0.225, 1e-6, "half a tile before")
	near(RallyEdges.depth_for(2.0, 0.0, 0.0), 0.0, 1e-6, "at the wall")


func test_the_places_of_loop_b_have_the_depths_of_the_rule() -> void:
	# Straight road with free ground: 0.45. The corner at the top left (1.9 bend) turns right: inner 0.3.
	near(_edges().depth(RIGHT, _at(0, 4.2)), 0.45, 1e-6, "left straight, inner")
	# The spline wavers a little on a straight, which counts as a very slight bend.
	near(_edges().depth(LEFT, _at(7.2, 5.8)), 0.45, 0.005, "notch leg")
	near(_edges().depth(RIGHT, _at(0.556, 0.556)), 0.3, 1e-6, "inner corner")
	near(_edges().depth(LEFT, _at(0, 4.2)), 0.0, 1e-6, "wall")


func test_the_grass_tapers_into_the_hedge_at_both_its_ends() -> void:
	# The hedge's runs end at the spot (7.9, 8.08) and start again at (3.09, 8.08); the grass lies between.
	var from := _at(7.9, 8.08)
	var to := _at(3.09, 8.08)
	for end: Array in [[from, 1.0], [to, -1.0]]:
		var progress: float = end[0]
		var inward: float = end[1]
		# 0.45 x 0.02 = 0.009.
		near(_edges().depth(LEFT, progress + inward * 0.02), 0.0, 0.03, "at %s" % progress)
		# Half a tile in, on the bend there (the outer side of it): 0.45 x 0.5 = 0.225.
		near(_edges().depth(LEFT, progress + inward * 0.5), 0.225, 0.03, "half a tile from %s" % progress)


func test_loop_a_has_no_soft_edges() -> void:
	check(RallyEdges.of(RallyTrack.by_id("loop_a")) == null, "loop_a keeps today's rule")
