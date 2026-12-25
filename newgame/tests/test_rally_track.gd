## The loop's geometry, ported case by case from packages/rally_game/test/rally_track_test.dart. Positions are in tiles,
## y grows down.
extends "res://tests/rally/rally_case.gd"

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")


func _track() -> RallyTrack:
	return RallyTrack.by_id("loop_a")


func _dist(a: RallyVec, b: RallyVec) -> float:
	return sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y))


## Heading change from a to b in radians; positive turns right on screen.
func _turn(a: RallyVec, b: RallyVec) -> float:
	return atan2(a.x * b.y - a.y * b.x, a.x * b.x + a.y * b.y)


func test_the_track_is_found_by_its_id() -> void:
	eq(_track().id, "loop_a", "id")
	check(RallyTrack.by_id("loop_a") == _track(), "the same object each time")
	check(RallyTrack.by_id("nope") == null, "an unknown id gives nothing")
	eq(_track().board_tiles, Vector2i(14, 14), "board")
	near(_track().road_width, 2.0, 0.0, "road width")


func test_the_loop_passes_every_waypoint_and_wraps_without_a_gap() -> void:
	var track := _track()
	check(track.waypoints.size() >= 8, "at least 8 waypoints: %d" % track.waypoints.size())
	for w in track.waypoints:
		near(track.distance_to_centerline(w.x, w.y), 0.0, 1e-6, "waypoint %s %s" % [w.x, w.y])
	check(_dist(track.point_at(track.length() - 1e-6), track.point_at(0.0)) < 1e-4, "closed")
	var s := 0.0
	var jumps := 0
	while s < track.length():
		var d := _dist(track.point_at(s), track.point_at(s + 0.05))
		if d < 0.04 or d > 0.05 + 1e-9:
			jumps += 1
		s += 0.05
	eq(jumps, 0, "jumps along the loop")


func test_the_first_waypoint_is_the_start_of_progress() -> void:
	# The first authored point is (1.70, 3.70).
	near(_track().point_at(0.0).x, 1.7, 1e-9, "x")
	near(_track().point_at(0.0).y, 3.7, 1e-9, "y")


func test_the_loop_is_34_to_40_tiles_long() -> void:
	check(_track().length() >= 34.0 and _track().length() <= 40.0, "length: got %s" % _track().length())


func test_no_bend_is_tighter_than_1_6_tiles() -> void:
	var track := _track()
	var smallest := INF
	var s := 0.0
	while s < track.length():
		var a := track.point_at(s - 0.3)
		var b := track.point_at(s)
		var c := track.point_at(s + 0.3)
		var cross := absf((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x))
		if cross >= 1e-12:
			smallest = minf(smallest, _dist(a, b) * _dist(b, c) * _dist(c, a) / (2.0 * cross))
		s += 0.05
	check(smallest >= 1.6 and smallest < INF, "smallest radius: got %s, want >= 1.6" % smallest)


func test_the_heading_is_a_unit_vector_that_turns_smoothly() -> void:
	var track := _track()
	var s := 0.0
	var bad := 0
	while s < track.length():
		var t := track.tangent_at(s)
		# At radius 1.6 the heading turns at most 0.05 / 1.6 = 0.031 rad per 0.05 tile.
		if absf(sqrt(t.x * t.x + t.y * t.y) - 1.0) > 1e-9 or absf(_turn(t, track.tangent_at(s + 0.05))) >= 0.05:
			bad += 1
		s += 0.05
	check(track.length() > 0.0, "a loop to walk")
	eq(bad, 0, "bad headings")


func test_the_heading_points_the_way_the_road_goes() -> void:
	var track := _track()
	var s := 0.0
	var bad := 0
	while s < track.length():
		var a := track.point_at(s - 0.05)
		var b := track.point_at(s + 0.05)
		var d := _dist(a, b)
		if d == 0.0 or absf(_turn(RallyVec.new((b.x - a.x) / d, (b.y - a.y) / d), track.tangent_at(s))) >= 0.05:
			bad += 1
		s += 0.4
	eq(bad, 0, "headings off the road")
	# The cars wait on the left straight, heading north; the top straight runs east.
	near(track.tangent_at(track.length() - 1.0).x, 0.0, 1e-6, "left straight x")
	near(track.tangent_at(track.length() - 1.0).y, -1.0, 1e-6, "left straight y")
	near(track.tangent_at(3.9).x, 1.0, 1e-3, "top straight x")
	near(track.tangent_at(3.9).y, 0.0, 0.05, "top straight y")


## The start (1.70, 3.70) ends the left straight, heading all but north: 0.001 short of it is 0.001 further south, and
## the road's right there is east.
func test_a_progress_just_under_zero_is_just_behind_the_start() -> void:
	var track := _track()
	var behind := track.point_at(-0.001)
	near(behind.x, 1.7, 1e-4, "x")
	near(behind.y, 3.701, 1e-5, "y")
	check(track.tangent_at(-0.001).y < -0.99, "heading north: %s" % track.tangent_at(-0.001).y)
	var beside := track.point_beside(-0.001, 0.5)
	near(_dist(beside, behind), 0.5, 1e-9, "half a tile beside")
	check(beside.x > 2.1, "to the east: %s" % beside.x)


func test_progress_wraps_at_zero_and_one_length() -> void:
	var track := _track()
	var length := track.length()
	for pair: Array in [[length, 0.0], [-1.5, length - 1.5]]:
		var a: float = pair[0]
		var b: float = pair[1]
		near(track.point_at(a).x, track.point_at(b).x, 1e-9, "x at %s" % a)
		near(track.point_at(a).y, track.point_at(b).y, 1e-9, "y at %s" % a)
	check(length > 0.0, "a loop to wrap")


func test_the_nearest_progress_of_a_point_on_the_loop_is_its_progress() -> void:
	var track := _track()
	var length := track.length()
	var worst := 0.0
	for i in 400:
		var p := length * i / 400.0 + 0.013
		var q := track.point_at(p)
		var diff := absf(track.nearest_progress(q.x, q.y) - p)
		worst = maxf(worst, minf(diff, length - diff))
	check(length > 0.0, "a loop to walk")
	near(worst, 0.0, 1e-6, "worst round trip")


func test_progress_is_arc_length() -> void:
	var track := _track()
	var last := -1.0
	var s := 0.0
	var backward := 0
	while s < track.length() - 0.1:
		var q := track.point_at(s)
		var back := track.nearest_progress(q.x, q.y)
		if back <= last:
			backward += 1
		last = back
		s += 0.1
	eq(backward, 0, "steps where progress did not grow")
	s = 0.0
	while s < track.length():
		near(_dist(track.point_at(s), track.point_at(s + 0.1)), 0.1, 0.002, "0.1 tile at %s" % s)
		s += 0.5


func test_the_whole_road_stays_on_the_board() -> void:
	var track := _track()
	var half := track.road_width / 2.0
	var s := 0.0
	var outside := 0
	while s < track.length():
		for side: float in [-1.0, 1.0]:
			var p := track.point_beside(s, half * side)
			if p.x < 0.0 or p.x > 14.0 or p.y < 0.0 or p.y > 14.0:
				outside += 1
		s += 0.05
	check(s > 0.0, "a loop to walk")
	eq(outside, 0, "edge points off the board")


func test_a_point_is_on_the_road_or_off_it() -> void:
	var track := _track()
	for i in 50:
		var q := track.point_at(track.length() * i / 50.0)
		check(track.is_on_road(q.x, q.y), "centerline point %d is road" % i)
	# Three tiles above the top straight, and the middle of the board.
	check(not track.is_on_road(4.0, 1.7 - 3.0), "above the board's road")
	check(not track.is_on_road(6.5, 6.5), "the middle")


func test_the_side_offset_is_positive_to_the_right_of_the_heading() -> void:
	# The top straight heads east along y = 1.7, so right of it is +y.
	near(_track().lateral_offset(4.0, 1.7), 0.0, 0.02, "on the line")
	near(_track().lateral_offset(4.0, 2.2), 0.5, 0.02, "right of it")
	near(_track().lateral_offset(4.0, 1.2), -0.5, 0.02, "left of it")


func test_the_road_cells_are_the_tiles_the_road_covers() -> void:
	var cells := _track().road_cells()
	check(cells.size() >= 40 and cells.size() <= 110, "cell count: got %d, want 40 to 110" % cells.size())
	var seen: Dictionary[Vector2i, bool] = {}
	for c in cells:
		seen[c] = true
		check(_track().is_on_road(c.x + 0.5, c.y + 0.5), "cell %s is road" % c)
	eq(seen.size(), cells.size(), "no cell twice")
	check(seen.has(Vector2i(4, 1)) and seen.has(Vector2i(4, 2)), "the top straight's cells")
	check(not seen.has(Vector2i(6, 6)), "the middle")


# _cum (a sample's arc length) and _segment_of are read straight: no public call says which sample answered.
func test_a_progress_belongs_to_the_sample_it_has_reached() -> void:
	var track := _track()
	var samples := track._cum.size() - 1
	var wrong := 0
	for k in samples:
		var from: float = track._cum[k]
		var to: float = track._cum[k + 1]
		# Segment k holds its own start and everything short of the next one's.
		for p: float in [from, (from + to) / 2.0, to - 1e-9]:
			if track._segment_of(p) != k:
				wrong += 1
	eq(wrong, 0, "progresses answered by another sample")
	eq(track._segment_of(track.length()), samples - 1, "the full length stays in the last segment")
