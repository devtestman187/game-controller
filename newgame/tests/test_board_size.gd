## A board's width and height belong to its track: the road cells, the 3D world, the small map and the town follow them.
## The boards here are built by hand, wider than tall or taller than wide; loop_a's numbers are worked out from 14 by 14.
extends "res://tests/rally/rally_case.gd"

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")
const Map := preload("res://scripts/race/race_map.gd")
const HudMap := preload("res://scripts/race/race_hud_map.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")

## A rectangle from x 2 to 18 and y 2 to 8, a waypoint every 2 tiles; it starts at (4, 2) heading east.
const WIDE_POINTS: Array[Vector2] = [
	Vector2(4, 2), Vector2(6, 2), Vector2(8, 2), Vector2(10, 2), Vector2(12, 2), Vector2(14, 2), Vector2(16, 2),
	Vector2(18, 4), Vector2(18, 6), Vector2(16, 8), Vector2(14, 8), Vector2(12, 8), Vector2(10, 8), Vector2(8, 8),
	Vector2(6, 8), Vector2(4, 8), Vector2(2, 6), Vector2(2, 4),
]
## The map's side in these tests, so that a tile is a round number of pixels.
const MAP_SIDE_PX := 200.0


## The rectangle on a board of 20 by 10, or with x and y swapped on a board of 10 by 20.
func _track(tall: bool) -> RallyTrack:
	var points: Array[RallyVec] = []
	for p in WIDE_POINTS:
		points.append(RallyVec.new(p.y, p.x) if tall else RallyVec.new(p.x, p.y))
	var track: RallyTrack = RallyTrack.new("wide", points, [], [], 0.0)
	track.board_tiles = Vector2i(10, 20) if tall else Vector2i(20, 10)
	# The scenery builds the ramps' mesh, which needs at least one.
	track.ramps = [RampSpec.new(4.0, 1.0, 2.0)]
	return track


func _loop_a() -> RallyTrack:
	return RallyTrack.by_id("loop_a")


func _at(got: Vector3, want: Vector3, what: String) -> void:
	check(got.distance_to(want) < 0.001, "%s: got %s, want %s" % [what, got, want])


func _spot(got: Vector2, want: Vector2, what: String) -> void:
	check(got.distance_to(want) < 0.001, "%s: got %s, want %s" % [what, got, want])


func _map_with_car(track: RallyTrack, x: float, y: float) -> HudMap:
	var session := RaceSession.new(Options.new(), 1)
	session.sim.track = track
	session.sim.cars["you"].x = x
	session.sim.cars["you"].y = y
	var map := HudMap.new()
	map.size = Vector2.ONE * MAP_SIDE_PX
	map.show_cars(session)
	return map


func test_loop_a_keeps_its_board_of_14_by_14() -> void:
	eq(_loop_a().board_tiles, Vector2i(14, 14), "board")


func test_road_cells_reach_as_far_as_the_boards_width() -> void:
	# The right side is x = 18, so the cell from 17 to 18 (middle 17.5) lies 0.5 from it: road.
	var cells := _track(false).road_cells()
	check(cells.has(Vector2i(17, 5)), "cell (17, 5): got %s cells, want it among them" % cells.size())


func test_road_cells_reach_as_far_as_the_boards_height() -> void:
	var cells := _track(true).road_cells()
	check(cells.has(Vector2i(5, 17)), "cell (5, 17): got %s cells, want it among them" % cells.size())


func test_the_world_has_the_boards_middle_at_its_origin() -> void:
	# (13 - width / 2, 4 - height / 2) tiles, 3.2 units each.
	_at(Map.to_world(_track(false), 13.0, 4.0, 0.5), Vector3(9.6, 0.5, -3.2), "20 by 10")
	_at(Map.to_world(_track(true), 13.0, 4.0), Vector3(25.6, 0.0, -19.2), "10 by 20")
	_at(Map.to_world(_loop_a(), 13.0, 4.0),Vector3(19.2, 0.0, -9.6), "loop_a")


func test_a_place_on_the_road_is_put_on_its_tracks_board() -> void:
	# Progress 0 is the first waypoint (4, 2): (4 - 10, 2 - 5) tiles.
	_at(Map.on_road(_track(false), 0.0, 0.0, 0.0), Vector3(-19.2, 0.0, -9.6), "the start")


func test_the_small_map_fits_the_longer_side_and_centers_the_shorter() -> void:
	# A map not yet laid for a screen has the phone's 28 px heads, the own one 1.35 times that, 37.8 px, and no margin
	# round its box, so the board keeps half the own head, 18.9 px, off every side: 162.2 px of the 200. For 20 tiles
	# that is 8.11 px a tile; the 10 tiles the other way, 81.1 px, start 59.45 px in. The car is at (4, 2):
	# (18.9 + 4 * 8.11, 59.45 + 2 * 8.11).
	var wide := _map_with_car(_track(false), 4.0, 2.0)
	_spot(wide.dot_at("you"), Vector2(51.34, 75.67), "20 by 10")
	wide.free()
	# (59.45 + 4 * 8.11, 18.9 + 2 * 8.11).
	var tall := _map_with_car(_track(true), 4.0, 2.0)
	_spot(tall.dot_at("you"), Vector2(91.89, 35.12), "10 by 20")
	tall.free()
	# loop_a: (3.5, 7) of 14 is a quarter and a half of the 162.2 px: (18.9 + 40.55, 18.9 + 81.1).
	var today := _map_with_car(_loop_a(), 3.5, 7.0)
	_spot(today.dot_at("you"), Vector2(59.45, 100.0), "loop_a")
	today.free()


func test_the_small_maps_line_is_half_the_roads_width_to_scale() -> void:
	# 2 tiles of road at 10 px a tile, halved.
	var wide := _map_with_car(_track(false), 4.0, 2.0)
	near(wide.road_px(), 10.0, 0.001, "20 by 10")
	wide.free()
	# 200 * 2 / 14 / 2 = 14.2857.
	var today := _map_with_car(_loop_a(), 3.5, 7.0)
	near(today.road_px(), 14.2857, 0.001, "loop_a")
	today.free()


func _furthest_spots(track: RallyTrack) -> Vector2:
	var scenery := Scenery.new(Kit.new(), track)
	var parent := Node3D.new()
	scenery.build(parent)
	var most := Vector2.ZERO
	for spot in scenery.spots:
		most = most.max(spot)
	parent.free()
	return most


func test_the_town_reaches_past_the_boards_width_and_height() -> void:
	# Lots start at -2.5, every 1.7, up to 2.5 past the board, each moved at most 0.3.
	# Width 20: int(25 / 1.7) = 14, so the last lot is at 14 * 1.7 - 2.5 = 21.3.
	# Height 10: int(15 / 1.7) = 8, so the last lot is at 8 * 1.7 - 2.5 = 11.1.
	var most := _furthest_spots(_track(false))
	near(most.x, 21.3, 0.3, "furthest lot across")
	near(most.y, 11.1, 0.3, "furthest lot down")


func test_loop_as_town_keeps_todays_lots() -> void:
	# Board 14: int(19 / 1.7) = 11, so the last lot is at 11 * 1.7 - 2.5 = 16.2, both ways.
	var most := _furthest_spots(_loop_a())
	near(most.x, 16.2, 0.3, "furthest lot across")
	near(most.y, 16.2, 0.3, "furthest lot down")
