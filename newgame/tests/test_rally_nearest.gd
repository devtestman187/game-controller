## The fast nearest-point search against the plain scan of every segment: the same bits, never "about the same".
extends "res://tests/rally/rally_case.gd"

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Nearest := preload("res://scripts/rally/rally_nearest.gd")

const SEED := 20261221
## Random points reach this far: past the 14-tile board and past the grid on every side.
const WIDE_FROM_TILES := -5.0
const WIDE_TO_TILES := 19.0


## What the plain scan says, segment by segment in order, the first of equals winning. This is the reference.
func _full_scan(x: float, y: float) -> PackedFloat64Array:
	var all := _distances(x, y)
	var best := PackedFloat64Array([0.0, 0.0, INF])
	for i in all.size() / 2:
		if all[2 * i + 1] < best[2]:
			best = PackedFloat64Array([i, all[2 * i], all[2 * i + 1]])
	return best


## [fraction, distance] of every segment.
func _distances(x: float, y: float) -> PackedFloat64Array:
	var px := _px()
	var py := _py()
	var out := PackedFloat64Array()
	for i in px.size():
		var j := (i + 1) % px.size()
		var dx := px[j] - px[i]
		var dy := py[j] - py[i]
		var t := clampf(((x - px[i]) * dx + (y - py[i]) * dy) / (dx * dx + dy * dy), 0.0, 1.0)
		var qx := px[i] + dx * t
		var qy := py[i] + dy * t
		out.append(t)
		out.append(sqrt((x - qx) * (x - qx) + (y - qy) * (y - qy)))
	return out


func _px() -> PackedFloat64Array:
	return (RallyTrack.by_id("loop_a") as RallyTrack)._px


func _py() -> PackedFloat64Array:
	return (RallyTrack.by_id("loop_a") as RallyTrack)._py


func _search() -> Nearest:
	return Nearest.new(_px(), _py())


## Asks every point [x0, y0, x1, y1, ...] and reports how many answers differ, with the first of them.
func _same(search: Nearest, points: PackedFloat64Array, what: String) -> void:
	var wrong := 0
	var first := ""
	for i in points.size() / 2:
		var x := points[2 * i]
		var y := points[2 * i + 1]
		var got := search.find(x, y)
		var want := _full_scan(x, y)
		if got != want:
			wrong += 1
			if first == "":
				first = "at (%s, %s) got %s, want %s" % [x, y, got, want]
	check(points.size() > 0 and wrong == 0, "%s: %d of %d differ, %s" % [what, wrong, points.size() / 2, first])


func _random_points(count: int, from: float, to: float) -> PackedFloat64Array:
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var out := PackedFloat64Array()
	for i in 2 * count:
		out.append(random.randf_range(from, to))
	return out


func test_random_points_over_the_board_and_beyond_match_the_full_scan() -> void:
	var points := _random_points(4000, WIDE_FROM_TILES, WIDE_TO_TILES)
	points.append_array(PackedFloat64Array([0.0, 0.0, -0.0, -0.0, 7.0, 7.0, 500.0, -500.0, NAN, 3.0, 3.0, NAN]))
	_same(_search(), points, "random")


func test_sample_joints_and_points_square_off_them_match_the_full_scan() -> void:
	var px := _px()
	var py := _py()
	var points := PackedFloat64Array()
	for i in px.size():
		var before := (i - 1 + px.size()) % px.size()
		var after := (i + 1) % px.size()
		var across := Vector2(py[after] - py[before], px[before] - px[after]).normalized()
		points.append_array(PackedFloat64Array([px[i], py[i], px[i] + 1e-12, py[i], px[i], py[i] - 1e-12]))
		for off: float in [-3.0, -1.5, -1.0, -0.3, 0.3, 1.0, 1.5, 3.0]:
			points.append_array(PackedFloat64Array([px[i] + across.x * off, py[i] + across.y * off]))
	_same(_search(), points, "joints")


func test_points_on_cell_borders_and_grid_edges_match_the_full_scan() -> void:
	var search := _search()
	var points := PackedFloat64Array()
	for i in maxi(search.columns, search.rows) + 1:
		var x := search.from_x + mini(i, search.columns) * Nearest.CELL_TILES
		var y := search.from_y + mini(i, search.rows) * Nearest.CELL_TILES
		for k in 24:
			var other := -2.0 + k * 0.75
			for nudge: float in [-1e-12, 0.0, 1e-12]:
				points.append_array(PackedFloat64Array([x + nudge, other, other, y + nudge]))
		points.append_array(PackedFloat64Array([x, y, x, search.from_y, search.to_x, y]))
	_same(search, points, "borders")


func test_points_as_near_to_two_segments_match_the_full_scan() -> void:
	# Halving the line between two points with different nearest segments ends where the two are equally near.
	var ends := _random_points(600, -1.0, 15.0)
	var points := PackedFloat64Array()
	for pair in 300:
		var a := Vector2(ends[4 * pair], ends[4 * pair + 1])
		var b := Vector2(ends[4 * pair + 2], ends[4 * pair + 3])
		var ax := float(a.x)
		var ay := float(a.y)
		var bx := float(b.x)
		var by := float(b.y)
		var first := _full_scan(ax, ay)[0]
		for halving in 40:
			var mx := (ax + bx) / 2.0
			var my := (ay + by) / 2.0
			if _full_scan(mx, my)[0] == first:
				ax = mx
				ay = my
			else:
				bx = mx
				by = my
		points.append_array(PackedFloat64Array([ax, ay, bx, by]))
	_same(_search(), points, "equally near")


func test_the_points_include_exact_ties_between_segments() -> void:
	# Outside a bend both neighbors stop at their shared sample, so their distances are the same number.
	var px := _px()
	var py := _py()
	var points := PackedFloat64Array()
	for i in px.size():
		var before := (i - 1 + px.size()) % px.size()
		var after := (i + 1) % px.size()
		var across := Vector2(py[after] - py[before], px[before] - px[after]).normalized()
		for off: float in [-1.5, -1.0, 1.0, 1.5]:
			var x := px[i] + across.x * off
			var y := py[i] + across.y * off
			var all := _distances(x, y)
			var best := _full_scan(x, y)[2]
			var holders := 0
			for s in px.size():
				holders += 1 if all[2 * s + 1] == best else 0
			if holders > 1:
				points.append_array(PackedFloat64Array([x, y]))
	check(points.size() / 2 >= 20, "ties found: got %d, want at least 20" % (points.size() / 2))
	_same(_search(), points, "exact ties")


func test_the_memory_never_gives_another_points_answer() -> void:
	var search := _search()
	var some := _random_points(3 * Nearest.MEMORY, 0.0, 14.0)
	var points := PackedFloat64Array()
	for round_at in 4:
		for i in some.size() / 2:
			var x := some[2 * i]
			var y := some[2 * i + 1]
			# The point, the same x with another y, the same y with another x, swapped, and a hair away.
			points.append_array(PackedFloat64Array([x, y, x, y + 2.0, x + 2.0, y, y, x, x + 1e-12, y, x, y]))
			points.append_array(PackedFloat64Array([some[2 * (i / 2)], some[2 * (i / 2) + 1]]))
	_same(search, points, "memory")


func test_a_repeated_question_looks_at_no_segment() -> void:
	var search := _search()
	var first := search.find(4.0, 2.0)
	search.find(9.0, 12.0)
	eq(search.find(4.0, 2.0), _full_scan(4.0, 2.0), "the remembered answer")
	eq(search.looked, 0, "segments looked at")
	eq(first, _full_scan(4.0, 2.0), "the first answer is left as it was")


func test_the_memory_is_small_and_forgets_the_oldest() -> void:
	var search := _search()
	search.find(4.0, 2.0)
	for i in Nearest.MEMORY:
		search.find(4.0 + 0.01 * (i + 1), 2.0)
	search.find(4.0, 2.0)
	check(search.looked > 0, "a point %d questions old is looked up again" % Nearest.MEMORY)


func test_the_grid_looks_at_a_small_part_of_the_segments_on_the_road() -> void:
	var track := RallyTrack.by_id("loop_a") as RallyTrack
	var search := _search()
	var segments := _px().size()
	var total := 0
	var fewest := segments
	for i in 500:
		var q := track.point_beside(track.length() * i / 500.0, 0.9 * sin(i))
		search.find(q.x, q.y)
		total += search.looked
		fewest = mini(fewest, search.looked)
	check(fewest >= 1, "each new point is measured: got %d" % fewest)
	check(total / 500 <= segments / 5, "average looked at: got %d of %d" % [total / 500, segments])


func test_a_point_outside_the_grid_takes_every_segment() -> void:
	var search := _search()
	search.find(search.from_x - 0.5, 3.0)
	eq(search.looked, _px().size(), "left of the grid")
	search.find(3.0, search.to_y)
	eq(search.looked, _px().size(), "on the far edge")


func test_the_track_asks_through_the_search() -> void:
	var track := RallyTrack.by_id("loop_a") as RallyTrack
	track.nearest_progress(5.0, 2.0)
	check(track._search.looked > 0, "a new question is measured: got %d" % track._search.looked)
	eq(track.distance_to_centerline(5.0, 2.0), _full_scan(5.0, 2.0)[2], "distance")
	eq(track._search.looked, 0, "segments looked at for the second question")


## The plain scan of the polyline (px, py), skipping zero-length segments: they have no direction, so no answer is one.
func _scan_of(px: PackedFloat64Array, py: PackedFloat64Array, x: float, y: float) -> PackedFloat64Array:
	var best := PackedFloat64Array([0.0, 0.0, INF])
	for i in px.size():
		var j := (i + 1) % px.size()
		var dx := px[j] - px[i]
		var dy := py[j] - py[i]
		if dx == 0.0 and dy == 0.0:
			continue
		var t := clampf(((x - px[i]) * dx + (y - py[i]) * dy) / (dx * dx + dy * dy), 0.0, 1.0)
		var qx := px[i] + dx * t
		var qy := py[i] + dy * t
		var distance := sqrt((x - qx) * (x - qx) + (y - qy) * (y - qy))
		if distance < best[2]:
			best = PackedFloat64Array([i, t, distance])
	return best


## Asks each point of a polyline other than loop_a and reports answers that differ and answers that looked at nothing.
func _same_on(search: Nearest, px: PackedFloat64Array, py: PackedFloat64Array, points: PackedFloat64Array,
		what: String) -> void:
	var wrong := 0
	var empty := 0
	var first := ""
	for i in points.size() / 2:
		var x := points[2 * i]
		var y := points[2 * i + 1]
		var got := search.find(x, y)
		var want := _scan_of(px, py, x, y)
		if search.looked < 1:
			empty += 1
		if got != want:
			wrong += 1
			if first == "":
				first = "at (%s, %s) got %s, want %s" % [x, y, got, want]
	check(points.size() > 0 and wrong == 0 and empty == 0,
		"%s: %d differ, %d look at no segment, %s" % [what, wrong, empty, first])


func test_a_doubled_track_point_answers_in_every_cell() -> void:
	# A square 4 tiles wide, with the corner (2, 2) listed twice at the closing seam, so the zero-length segment is the
	# last one of the list (the case where a NaN distance is the last one a minimum sees).
	var px := PackedFloat64Array([2.0, 6.0, 6.0, 2.0, 2.0])
	var py := PackedFloat64Array([2.0, 2.0, 6.0, 6.0, 2.0])
	var search := Nearest.new(px, py)
	# By hand: (4, 1) is 1 tile above the middle of the top side, segment 0 at fraction 0.5.
	eq(search.find(4.0, 1.0), PackedFloat64Array([0.0, 0.5, 1.0]), "the top side, by hand")
	var points := PackedFloat64Array()
	for row in search.rows:
		for column in search.columns:
			points.append(search.from_x + (column + 0.5) * Nearest.CELL_TILES)
			points.append(search.from_y + (row + 0.5) * Nearest.CELL_TILES)
	_same_on(search, px, py, points, "every cell of a doubled track")


func test_ten_points_far_outside_on_every_side_match_the_full_scan() -> void:
	var points := PackedFloat64Array([-40.0, 3.0, 60.0, 3.0, 3.0, -40.0, 3.0, 60.0, -40.0, -40.0,
		60.0, 60.0, -40.0, 60.0, 60.0, -40.0, -1000.0, 0.5, 0.5, 1000.0])
	_same(_search(), points, "far outside")


func test_the_same_places_asked_twice_in_mixed_order_match_the_full_scan() -> void:
	# 20 places, more than the memory holds. Order: all forward, then every 7th (7 and 20 share no factor), then back.
	var some := _random_points(20, 0.0, 14.0)
	var order: Array[int] = []
	for i in 20:
		order.append(i)
	for i in 20:
		order.append(i * 7 % 20)
	for i in 20:
		order.append(19 - i)
	for i in 20:
		order.append(i)
	var points := PackedFloat64Array()
	for i in order:
		points.append(some[2 * i])
		points.append(some[2 * i + 1])
	_same(_search(), points, "mixed order")


func test_the_wide_boards_right_side_looks_at_few_segments() -> void:
	var track := RallyTrack.by_id("loop_b") as RallyTrack
	var search := Nearest.new(track._px, track._py)
	var segments := track._px.size()
	var asked := 0
	var most := 0
	var points := PackedFloat64Array()
	for i in 2000:
		var q := track.point_beside(track.length() * i / 2000.0, 0.9 * sin(i))
		if q.x < 16.0:
			continue
		asked += 1
		search.find(q.x, q.y)
		most = maxi(most, search.looked)
		points.append_array(PackedFloat64Array([q.x, q.y]))
	check(asked >= 50, "road points right of x 16: got %d, want at least 50" % asked)
	check(most <= segments / 5, "most looked at right of x 16: got %d of %d" % [most, segments])
	_same_on(Nearest.new(track._px, track._py), track._px, track._py, points, "right of x 16")


# loop_a's samples are about 0.25 tile apart and its road is 2 wide: a move of 0.02 tile has a handful of segments that
# can be closest on it, where a cell of the grid lists many more.
func test_a_short_move_has_few_segments_to_take() -> void:
	var search := _search()
	var track := RallyTrack.by_id("loop_a") as RallyTrack
	var q := track.point_beside(3.5, -0.9)
	var among := search.along(q.x, q.y, q.x + 0.012, q.y - 0.016)
	check(among.size() >= 1 and among.size() <= 4, "segments for the move: got %d, want 1 to 4" % among.size())
	search.narrow(q.x, q.y, q.x + 0.012, q.y - 0.016)
	search.find(q.x + 0.006, q.y - 0.008)
	eq(search.looked, among.size(), "segments looked at on the move")
	search.widen()
	search.find(q.x + 0.003, q.y - 0.004)
	check(search.looked > among.size(), "widened again: looked at %d" % search.looked)


func test_the_segments_of_a_move_answer_all_its_points_as_the_full_scan_does() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var wrong := 0
	var asked := 0
	for move in 400:
		# Short moves as the rules make them, and every fourth one long: over several cells and off the grid.
		var reach := 3.0 if move % 4 == 0 else 0.25
		var from := Vector2(random.randf_range(WIDE_FROM_TILES, WIDE_TO_TILES),
				random.randf_range(WIDE_FROM_TILES, WIDE_TO_TILES))
		if move % 2 == 0:
			from = Vector2(random.randf_range(1.0, 13.0), random.randf_range(1.0, 7.0))
		var way := Vector2(random.randf_range(-reach, reach), random.randf_range(-reach, reach))
		# Fresh each move: a remembered answer would hide a short list.
		var search := _search()
		search.narrow(from.x, from.y, from.x + way.x, from.y + way.y)
		for step in 9:
			var x := from.x + way.x * step / 8.0
			var y := from.y + way.y * step / 8.0
			asked += 1
			if search.find(x, y) != _full_scan(x, y):
				wrong += 1
	check(asked == 3600 and wrong == 0, "%d of %d answers differ" % [wrong, asked])


# A rectangle from (20, 20) to (30, 24), a point every half tile: the grid runs from (18, 18) to (32, 26).
func test_the_grid_reaches_2_tiles_past_the_tracks_own_points_on_every_side() -> void:
	var px := PackedFloat64Array()
	var py := PackedFloat64Array()
	for i in 20:
		px.append(20.0 + 0.5 * i)
		py.append(20.0)
	for i in 8:
		px.append(30.0)
		py.append(20.0 + 0.5 * i)
	for i in 20:
		px.append(30.0 - 0.5 * i)
		py.append(24.0)
	for i in 8:
		px.append(20.0)
		py.append(24.0 - 0.5 * i)
	var search := Nearest.new(px, py)
	for inside: Vector2 in [Vector2(18.1, 22.0), Vector2(31.9, 22.0), Vector2(25.0, 18.1), Vector2(25.0, 25.9)]:
		search.find(inside.x, inside.y)
		check(search.looked < px.size(), "%s is on the grid: looked at %d" % [inside, search.looked])
	for outside: Vector2 in [Vector2(17.9, 22.0), Vector2(32.1, 22.0), Vector2(25.0, 17.9), Vector2(25.0, 26.1)]:
		search.find(outside.x, outside.y)
		eq(search.looked, px.size(), "%s is off the grid" % outside)
