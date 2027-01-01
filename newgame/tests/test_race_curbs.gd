## The road's edge: red and white blocks in the bends, a white line with a blue band elsewhere.
extends "res://tests/case.gd"

const Curbs := preload("res://scripts/race/race_curbs.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const LoopB := preload("res://scripts/rally/rally_track_loop_b.gd")
const Map := preload("res://scripts/race/race_map.gd")

const RED := Color("#d63031")
const BLUE := Color("#2f6fd0")
## The curb's height; nothing else red or blue lies this low.
const HIGH := 0.05
## A block is half a tile long, a curb 0.15 wide, its white line 0.065.
const BLOCK := 0.5
const WIDE := 0.15
const LINE := 0.065


func _wide_track() -> RallyTrack:
	var out := RallyTrack.new("loop_b", LoopB.waypoints(), [], [], 0.0)
	out.road_width = 2.6
	return out


func _tracks() -> Array[RallyTrack]:
	return [RallyTrack.by_id("loop_b"), RallyTrack.by_id("loop_a"), _wide_track()]


# How long the curb's middle is between two progresses, measured in small steps.
func _length(track: RallyTrack, side: float, from: float, to: float) -> float:
	var lateral := side * (track.road_width / 2.0 + WIDE / 2.0)
	var steps := ceili((to - from) / 0.01)
	var sum := 0.0
	var at := Map.on_road(track, from, lateral, 0.0)
	for i in steps:
		var next := Map.on_road(track, from + (to - from) * (i + 1) / steps, lateral, 0.0)
		sum += at.distance_to(next)
		at = next
	return sum / Map.UNITS_PER_TILE


func test_every_block_is_half_a_tile_along_its_own_curb() -> void:
	for track in _tracks():
		for side: float in [-1.0, 1.0]:
			var plan := Curbs.new(track).layout(side)
			check(plan.blocks > 40, "%s %.1f: %d blocks" % [track.id, side, plan.blocks])
			eq(plan.blocks % 2, 0, "%s %.1f: an even number" % [track.id, side])
			eq(plan.edges.size(), plan.blocks + 1, "%s %.1f: boundaries" % [track.id, side])
			var lengths: Array[float] = []
			for k in maxi(0, plan.edges.size() - 1):
				lengths.append(_length(track, side, plan.edges[k], plan.edges[k + 1]))
			if lengths.is_empty():
				continue
			var shortest: float = lengths.min()
			var longest: float = lengths.max()
			check(longest <= shortest * 1.05 and shortest > 0.47 and longest < 0.53,
				"%s %.1f: blocks from %.3f to %.3f tiles" % [track.id, side, shortest, longest])
			check(is_equal_approx(plan.edges[0], 0.0) and absf(plan.edges[-1] - track.length()) < 0.001,
				"%s %.1f: closes on itself" % [track.id, side])


# The lengths of the runs of equal blocks round the closed side.
func _runs(bent: Array[bool]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in bent.size():
		if bent[i] == bent[i - 1]:
			continue
		var long := 1
		while bent[(i + long) % bent.size()] == bent[i]:
			long += 1
		out.append(Vector2i(long, 1 if bent[i] else 0))
	return out


func test_no_run_of_blocks_and_no_gap_is_shorter_than_four() -> void:
	for track in _tracks():
		for side: float in [-1.0, 1.0]:
			var runs := _runs(Curbs.new(track).layout(side).bent)
			check(runs.size() >= 2, "%s %.1f: both kinds" % [track.id, side])
			for run in runs:
				check(run.x >= 4, "%s %.1f: a %s of %d" % [track.id, side, "run" if run.y == 1 else "gap", run.x])


# Each run of blocks round the closed side as (first block, how many).
func _bent_runs(bent: Array[bool]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in bent.size():
		if not bent[i] or bent[i - 1]:
			continue
		var long := 1
		while bent[(i + long) % bent.size()]:
			long += 1
		out.append(Vector2i(i, long))
	return out


# A white block at a run's end lies beside the white line and reads as a longer white piece.
func test_every_run_of_blocks_is_odd_with_red_at_both_ends() -> void:
	for track in _tracks():
		for side: float in [-1.0, 1.0]:
			var plan := Curbs.new(track).layout(side)
			for run in _bent_runs(plan.bent):
				var what := "%s %.1f: the run at block %d" % [track.id, side, run.x]
				eq(run.y % 2, 1, "%s of %d is odd" % [what, run.y])
				var wrong := 0
				for i in run.y:
					wrong += 0 if plan.red[(run.x + i) % plan.blocks] == (i % 2 == 0) else 1
				eq(wrong, 0, "%s: blocks not red and white in turn from red" % what)


func test_a_red_block_is_drawn_at_each_end_of_every_run() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var curbs := Curbs.new(track)
	var drawn: Dictionary[String, bool] = {}
	for one in _triangles(track, RED):
		var spot: Vector2 = one[0]
		var side := signf(track.lateral_offset(spot.x, spot.y))
		var k := curbs.layout(side).edges.bsearch(track.nearest_progress(spot.x, spot.y), false) - 1
		drawn["%.0f %d" % [side, k]] = true
	for side: float in [-1.0, 1.0]:
		var plan := curbs.layout(side)
		for run in _bent_runs(plan.bent):
			for k: int in [run.x, (run.x + run.y - 1) % plan.blocks]:
				check(drawn.has("%.0f %d" % [side, k]), "side %.0f: block %d at a run's end is not red" % [side, k])


# Loop B's corners as authored (rally_track_loop_b.gd): driven clockwise, all turn right except the three at
# (10, 2.4), (7.2, 3.2) and (3.8, 3.2). The inside of a right turn is the right side, +1.
func test_the_inside_of_every_bend_has_blocks() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var curbs := Curbs.new(track)
	var sides: Array[float] = [1.0, 1.0, -1.0, 1.0, 1.0, 1.0, -1.0, -1.0, 1.0, 1.0]
	for i in LoopB.CORNERS.size():
		var corner := Vector2(LoopB.CORNERS[i].x, LoopB.CORNERS[i].y) + LoopB.SHIFT
		var at := track.nearest_progress(corner.x, corner.y)
		var plan := curbs.layout(sides[i])
		var k := plan.edges.bsearch(at, false) - 1
		check(k >= 0 and k < plan.bent.size() and plan.bent[k], "corner %d: no block inside it" % i)


# The middle of the bottom-left straight's way up to the line, spot (0, 4.4), has no bend within two tiles.
func test_a_long_straight_has_none() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var curbs := Curbs.new(track)
	var at := track.nearest_progress(1.55, 1.8 + 4.4)
	for side: float in [-1.0, 1.0]:
		var plan := curbs.layout(side)
		var k := plan.edges.bsearch(at, false) - 1
		check(k >= 0 and k < plan.bent.size() and not plan.bent[k], "%.1f: a block on the straight" % side)


# The road mesh's triangles of one color at the curb's height: [middle, area] in tiles.
func _triangles(track: RallyTrack, color: Color) -> Array[Array]:
	var root := Node3D.new()
	Scenery.new(Kit.new(), track).build(root)
	var out: Array[Array] = []
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		var arrays := mesh.surface_get_arrays(0)
		if arrays[Mesh.ARRAY_COLOR] == null:
			continue
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in range(0, points.size(), 3):
			var a := points[i]
			var b := points[i + 1]
			var c := points[i + 2]
			if colors[i].to_html(false) != color.to_html(false) or absf(a.y - HIGH) > 0.001 or absf(b.y - HIGH) > 0.001:
				continue
			var middle := (a + b + c) / 3.0 / Map.UNITS_PER_TILE
			var spot := Vector2(middle.x, middle.z) + Vector2(track.board_tiles) * 0.5
			var area := (b - a).cross(c - a).length() / 2.0 / Map.UNITS_PER_TILE / Map.UNITS_PER_TILE
			out.append([spot, area, [a.snappedf(0.001), b.snappedf(0.001), c.snappedf(0.001)]])
	root.free()
	return out


# The area of each patch of triangles that share corners: one red block each, as a white block lies between two.
func _patches(triangles: Array[Array]) -> Array[float]:
	var of_point: Dictionary[Vector3, int] = {}
	var parent: Array[int] = []
	var root_of := func(i: int) -> int:
		while parent[i] != i:
			i = parent[i]
		return i
	for i in triangles.size():
		parent.append(i)
		for p: Vector3 in triangles[i][2]:
			if of_point.has(p):
				parent[root_of.call(i)] = root_of.call(of_point[p])
			else:
				of_point[p] = i
	var areas: Dictionary[int, float] = {}
	for i in triangles.size():
		var at: int = root_of.call(i)
		areas[at] = areas.get(at, 0.0) + triangles[i][1]
	var out: Array[float] = []
	out.assign(areas.values())
	return out


# A ring's area is its width times its middle's length; the curb reaches 0.006 over the road's edge.
func test_the_red_blocks_drawn_are_all_alike_and_only_in_the_bends() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var curbs := Curbs.new(track)
	var triangles := _triangles(track, RED)
	var astray := 0
	for one in triangles:
		var spot: Vector2 = one[0]
		var plan := curbs.layout(signf(track.lateral_offset(spot.x, spot.y)))
		var at := track.nearest_progress(spot.x, spot.y)
		var near := false
		# A corner of a block at its end projects a hair into the next.
		for slip: float in [-0.08, 0.0, 0.08]:
			var k := plan.edges.bsearch(at + slip, false) - 1
			near = near or (k >= 0 and k < plan.bent.size() and plan.bent[k])
		astray += 0 if near else 1
	eq(astray, 0, "red triangles in no bend")
	var lengths := _patches(triangles).map(func(area: float) -> float: return area / (WIDE + 0.006))
	check(lengths.size() > 30, "red blocks: %d" % lengths.size())
	var off := lengths.filter(func(l: float) -> bool: return absf(l - BLOCK) > BLOCK * 0.05)
	eq(off.size(), 0, "blocks not half a tile long: %s" % [off.slice(0, 4)])


# The band is 0.15 - 0.065 wide and lies outside the line; its area is its width times its length.
func test_the_band_lies_outside_a_white_line_where_no_bend_is() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var curbs := Curbs.new(track)
	var area := 0.0
	var astray := 0
	for one in _triangles(track, BLUE):
		var spot: Vector2 = one[0]
		var lateral := track.lateral_offset(spot.x, spot.y)
		var plan := curbs.layout(signf(lateral))
		var at := track.nearest_progress(spot.x, spot.y)
		var out := absf(lateral) - track.road_width / 2.0
		var plain := false
		for slip: float in [-0.08, 0.0, 0.08]:
			var k := plan.edges.bsearch(at + slip, false) - 1
			plain = plain or (k >= 0 and k < plan.bent.size() and not plan.bent[k])
		astray += 0 if plain and out > LINE - 0.02 and out < WIDE + 0.005 else 1
		area += one[1]
	eq(astray, 0, "blue triangles in a bend or not outside the line")
	var want := 0.0
	for side: float in [-1.0, 1.0]:
		var plan := curbs.layout(side)
		for k in plan.bent.size():
			if not plan.bent[k]:
				want += (WIDE - LINE) * _length(track, side, plan.edges[k], plan.edges[k + 1])
	check(want > 1.0 and absf(area - want) < want * 0.1, "blue area %.2f, want about %.2f" % [area, want])


func test_nothing_of_the_curb_reaches_past_its_width() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	for color: Color in [RED, BLUE]:
		var triangles := _triangles(track, color)
		check(not triangles.is_empty(), "%s is drawn" % color.to_html(false))
		var astray := 0
		for one in triangles:
			var spot: Vector2 = one[0]
			var out := track.distance_to_centerline(spot.x, spot.y) - track.road_width / 2.0
			astray += 0 if out > -0.02 and out < WIDE + 0.005 else 1
		eq(astray, 0, "%s triangles off the curb" % color.to_html(false))
