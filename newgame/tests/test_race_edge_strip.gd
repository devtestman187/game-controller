## loop_b's ground beside the road, as drawn: worn earth out to where a car's outer wheels can reach (half the road,
## the rule's depth and half the car's width), none at a wall, and the hedge across the upper right gap.
extends "res://tests/case.gd"

const Strip := preload("res://scripts/race/race_edge_strip.gd")
const Town := preload("res://scripts/race/race_town_loop_b.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const LoopB := preload("res://scripts/rally/rally_track_loop_b.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## A tile is 3.2 units and loop_b's board 18 by 12 tiles.
const UNITS := 3.2
const MIDDLE := Vector2(9.0, 6.0)
## The drawn car's half width: the wheels' middle 0.97 units out and half their 0.45 width, at the race's 1.15,
## (0.97 + 0.225) * 1.15 / 3.2 = 0.43 tiles.
const CAR_HALF := 0.43
## The road is 2 tiles wide.
const ROAD_HALF := 1.0
## The edge is ragged by less than this, inward and outward.
const INSIDE := 0.05
const OUTSIDE := 0.09
## Places this far apart along the road count as different stretches of it.
const STRETCH_APART := 1.5
const OUTER := -1.0
const INNER := 1.0
## In units: the earth's height, the specks' (the tufts stand higher and lower than both).
const EARTH_Y := 0.012
const SPECK_Y := 0.018
## The earth's band is made of triangles with a side as wide as the band (over 1.3 units); a crumb's sides are under
## its diameter, 0.32.
const CRUMB_SIDE_UNITS := 0.6
## The road's curb ends this far from its middle: half the road and 0.15.
const CURB_OUT := 1.15
## The drawn edge may be this far from the rule's.
const EDGE_WITHIN := 0.03


func _track() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


func _at(spot: Vector2) -> float:
	var tile := spot + LoopB.SHIFT
	return _track().nearest_progress(tile.x, tile.y)


# The strip's triangles in board tiles, three points each.
func _strip() -> PackedVector2Array:
	var m := Models.Mesher.new()
	Strip.add(m, _track())
	var out := PackedVector2Array()
	if m.triangles() == 0:
		return out
	var points: PackedVector3Array = m.mesh(Kit.new().material).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in points:
		out.append(Vector2(p.x, p.z) / UNITS + MIDDLE)
	return out


# Whether the drawn earth covers the place `lateral` tiles to the side of the road's middle.
func _covered(strip: PackedVector2Array, progress: float, lateral: float) -> bool:
	var p := _track().point_beside(progress, lateral)
	var spot := Vector2(p.x, p.y)
	# A first corner farther than 3 tiles off is skipped for speed: a band piece is at most 1.44 long and 1 wide.
	for i in range(0, strip.size(), 3):
		if absf(strip[i].x - spot.x) < 3.0 and absf(strip[i].y - spot.y) < 3.0 \
				and Geometry2D.point_is_inside_triangle(spot, strip[i], strip[i + 1], strip[i + 2]):
			return true
	return false


# Whether a car on another stretch of road, more than STRETCH_APART away along it, reaches the place beside `progress`:
# its earth may lie there.
func _reached_elsewhere(progress: float, lateral: float) -> bool:
	var track := _track()
	var edges := RallyEdges.of(track) as RallyEdges
	var spot := track.point_beside(progress, lateral)
	var q := Vector2(spot.x, spot.y)
	for i in floori(track.length() / 0.1):
		var s := i * 0.1
		var apart := absf(fposmod(s - progress + track.length() / 2.0, track.length()) - track.length() / 2.0)
		if apart < STRETCH_APART:
			continue
		var c := track.point_at(s)
		var t := track.tangent_at(s)
		var off := q - Vector2(c.x, c.y)
		# The right of the way is (-ty, tx).
		var side := INNER if off.dot(Vector2(-t.y, t.x)) > 0.0 else OUTER
		if edges.kind(side, s) == RallyEdges.Kind.GRASS \
				and off.length() <= ROAD_HALF + edges.depth(side, s) + CAR_HALF + INSIDE:
			return true
	return false


# Inside the edge there is earth; past it none, unless another stretch of road's earth lies there.
func _check_edge(strip: PackedVector2Array, progress: float, side: float, want: float) -> void:
	check(_covered(strip, progress, side * (want - INSIDE)),
		"progress %.2f side %.0f: no earth at %.2f, want it out to %.2f" % [progress, side, want - INSIDE, want])
	if not _reached_elsewhere(progress, side * (want + OUTSIDE)):
		check(not _covered(strip, progress, side * (want + OUTSIDE)),
			"progress %.2f side %.0f: earth at %.2f, want it only out to %.2f" % [progress, side, want + OUTSIDE, want])


func test_the_earth_reaches_as_far_as_a_car_at_full_depth() -> void:
	var strip := _strip()
	# The bottom straight's inner side below the whale's pool, where the depth is capped. The pool's stone reaches
	# (3.15 + 0.55) units at 0.9 = 1.04 tiles below its middle at 5.85, to 6.89: 8.4 - 6.89 = 1.51 tiles from the
	# road's middle, less the car's 0.43 leaves a depth of 0.08, taken as 0.07. 1 + 0.07 + 0.43.
	_check_edge(strip, _at(Vector2(12.0, 8.4)), INNER, 1.50)
	# The left straight's inner side: depth 0.45 too.
	_check_edge(strip, _at(Vector2(0.0, 4.5)), INNER, 1.88)
	# Inside the first bend: depth 0.3. 1 + 0.3 + 0.43.
	_check_edge(strip, _at(Vector2(0.556, 0.556)), INNER, 1.73)
	# Inside the notch's shallower bend: depth 0.15. 1 + 0.15 + 0.43.
	_check_edge(strip, _at(Vector2(6.70, 3.70)), OUTER, 1.58)
	# The outer side of the middle leg that goes down to the gap: depth 0.45.
	_check_edge(strip, _at(Vector2(3.8, 5.5)), OUTER, 1.88)


func test_the_earth_narrows_toward_the_hedge() -> void:
	var strip := _strip()
	# Half a tile past the hedge's end at the bottom, half of the last tile's depth: 1 + 0.45 / 2 + 0.43.
	_check_edge(strip, _at(Vector2(7.90, 8.08)) + 0.5, OUTER, 1.655)


func test_there_is_no_earth_at_a_wall() -> void:
	var strip := _strip()
	check(not strip.is_empty(), "no earth is drawn at all")
	# The left and right sides, the top, and the gap that was at the upper right.
	for spot: Vector2 in [Vector2(0.0, 4.5), Vector2(4.0, 0.0), Vector2(14.9, 5.4), Vector2(14.344, 2.956)]:
		for lateral: float in [1.25, 1.45, 1.8]:
			check(not _covered(strip, _at(spot), OUTER * lateral), "earth at the wall by %s, %.2f out" % [spot, lateral])


func test_the_earth_follows_the_rule_round_the_track() -> void:
	var strip := _strip()
	var track := _track()
	var edges := RallyEdges.of(track) as RallyEdges
	var walked := 0
	for step in floori(track.length() / 0.4):
		var progress := step * 0.4
		for side: float in [OUTER, INNER]:
			if edges.kind(side, progress) == RallyEdges.Kind.WALL:
				continue
			var want := ROAD_HALF + edges.depth(side, progress) + CAR_HALF
			check(_covered(strip, progress, side * (want - INSIDE)),
				"progress %.1f side %.0f: no earth at %.2f" % [progress, side, want - INSIDE])
			# Another road's earth, or the far side of a tight bend, may lie beyond: only look on free ground.
			var beyond := track.point_beside(progress, side * (want + OUTSIDE))
			if track.distance_to_centerline(beyond.x, beyond.y) >= want + OUTSIDE - 0.02 \
					and not _reached_elsewhere(progress, side * (want + OUTSIDE)):
				walked += 1
				check(not _covered(strip, progress, side * (want + OUTSIDE)),
					"progress %.1f side %.0f: earth past %.2f" % [progress, side, want])
	check(walked >= 60, "only %d places were looked at beyond the edge" % walked)


func test_the_earth_is_part_of_what_stands() -> void:
	var town := Node3D.new()
	Scenery.new(Kit.new(), _track()).build(town)
	var standing := (town.find_child("Standing", false, false) as MeshInstance3D).mesh
	var colors: PackedColorArray = standing.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	# The picture's worn brown; the mesh keeps colors in bytes.
	var brown := Vector3(0xc4, 0x96, 0x56) / 255.0
	var earth := 0
	for color in colors:
		earth += 1 if Vector3(color.r, color.g, color.b).distance_to(brown) < 0.01 else 0
	check(earth >= 300, "only %d points of earth stand in the town" % earth)
	town.free()


func test_the_hedge_closes_the_upper_right_gap() -> void:
	var m := Models.Mesher.new()
	Town.hedge(m, _track())
	var points: PackedVector3Array = m.mesh(Kit.new().material).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var from := _at(Vector2(13.33, 2.43))
	var to := _at(Vector2(14.40, 3.02))
	# The hedge stands 1.29 tiles out; no stretch of the gap may be farther than 0.2 tiles from a leaf.
	for step in 9:
		var p := _track().point_beside(lerpf(from, to, step / 8.0), -1.29)
		var near := INF
		for v in points:
			near = minf(near, (Vector2(v.x, v.z) / UNITS + MIDDLE).distance_to(Vector2(p.x, p.y)))
		check(near <= 0.2, "gap at %.2f of the way: hedge %.2f tiles off, want at most 0.2" % [step / 8.0, near])


# The strip's triangles that lie at `height`, three points each in units.
func _flat(height: float) -> PackedVector3Array:
	var m := Models.Mesher.new()
	Strip.add(m, _track())
	var points: PackedVector3Array = m.mesh(Kit.new().material).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var out := PackedVector3Array()
	for i in range(0, points.size(), 3):
		if absf(points[i].y - height) < 0.001 and absf(points[i + 1].y - height) < 0.001 \
				and absf(points[i + 2].y - height) < 0.001:
			out.append_array(points.slice(i, i + 3))
	return out


func _longest_side(points: PackedVector3Array, i: int) -> float:
	return maxf(points[i].distance_to(points[i + 1]),
		maxf(points[i + 1].distance_to(points[i + 2]), points[i + 2].distance_to(points[i])))


func _tile(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z) / UNITS + MIDDLE


func test_the_strip_has_few_triangles() -> void:
	var m := Models.Mesher.new()
	Strip.add(m, _track())
	check(m.triangles() > 0 and m.triangles() <= 4500, "the strip has %d triangles, want at most 4500" % m.triangles())


func test_the_standing_town_has_few_triangles() -> void:
	var town := Node3D.new()
	Scenery.new(Kit.new(), _track()).build(town)
	var standing := (town.find_child("Standing", false, false) as MeshInstance3D).mesh
	var points: PackedVector3Array = standing.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var triangles := floori(points.size() / 3.0)
	check(triangles <= 10600, "the standing mesh has %d triangles, want at most 10600" % triangles)
	town.free()


# The crumbs: the small earth triangles, those that share a corner taken together as one crumb.
func _crumbs() -> Array[PackedVector3Array]:
	var earth := _flat(EARTH_Y)
	var out: Array[PackedVector3Array] = []
	var last := PackedVector3Array()
	for i in range(0, earth.size(), 3):
		if _longest_side(earth, i) >= CRUMB_SIDE_UNITS:
			continue
		var triangle := earth.slice(i, i + 3)
		if not last.is_empty() and (last.has(triangle[0]) or last.has(triangle[1]) or last.has(triangle[2])):
			last.append_array(triangle)
			out[-1] = last
		else:
			last = triangle
			out.append(last)
	return out


func test_no_crumb_lies_wholly_under_a_road_or_its_curb() -> void:
	var crumbs := _crumbs()
	check(crumbs.size() >= 300, "only %d crumbs ragging the edge" % crumbs.size())
	var hidden := 0
	for crumb in crumbs:
		var shows := false
		for point in crumb:
			var spot := _tile(point)
			if _track().distance_to_centerline(spot.x, spot.y) > CURB_OUT:
				shows = true
				break
		hidden += 0 if shows else 1
	eq(hidden, 0, "crumbs wholly under a road or curb")


# How much earth the two specks of each 0.12 tiles of grass covered, each a 7-cornered disc with a radius evenly
# between 0.06 and 0.15 units: the mean of its square is (0.06² + 0.06 * 0.15 + 0.15²) / 3 = 0.0117, and the area
# 3.5 * sin(TAU / 7) * 0.0117 = 0.03202 square units.
func test_the_specks_cover_about_as_much_as_before() -> void:
	var edges := RallyEdges.of(_track()) as RallyEdges
	var grass_tiles := 0.0
	for step in floori(_track().length() / 0.01):
		for side: float in [OUTER, INNER]:
			grass_tiles += 0.01 if edges.kind(side, step * 0.01) == RallyEdges.Kind.GRASS else 0.0
	var want := grass_tiles / 0.12 * 2.0 * 0.03202
	var specks := _flat(SPECK_Y)
	var area := 0.0
	for i in range(0, specks.size(), 3):
		area += (specks[i + 1] - specks[i]).cross(specks[i + 2] - specks[i]).length() / 2.0
	check(absf(area - want) <= want * 0.1, "specks cover %.1f square units, want %.1f within a tenth" % [area, want])


# The band alone, without crumbs, in board tiles.
func _band() -> PackedVector2Array:
	var earth := _flat(EARTH_Y)
	var out := PackedVector2Array()
	for i in range(0, earth.size(), 3):
		if _longest_side(earth, i) >= CRUMB_SIDE_UNITS:
			for k in 3:
				out.append(_tile(earth[i + k]))
	return out


# Whether there is grass on this side all the way from 0.15 tiles before to 0.15 after.
func _well_inside_grass(progress: float, side: float) -> bool:
	var edges := RallyEdges.of(_track()) as RallyEdges
	for off: float in [-0.15, 0.0, 0.15]:
		if edges.kind(side, progress + off) == RallyEdges.Kind.WALL:
			return false
	return true


func test_the_drawn_edge_is_the_rules_edge() -> void:
	var band := _band()
	var track := _track()
	var edges := RallyEdges.of(track) as RallyEdges
	var walked := 0
	for step in floori(track.length() / 0.13):
		var progress := step * 0.13
		for side: float in [OUTER, INNER]:
			if not _well_inside_grass(progress, side):
				continue
			var want := ROAD_HALF + edges.depth(side, progress) + CAR_HALF
			check(_covered(band, progress, side * 1.2) and _covered(band, progress, side * (want - EDGE_WITHIN)),
				"progress %.2f side %.0f: the band stops short of %.2f" % [progress, side, want])
			var beyond := track.point_beside(progress, side * (want + EDGE_WITHIN))
			if track.distance_to_centerline(beyond.x, beyond.y) >= want + EDGE_WITHIN - 0.005 \
					and not _reached_elsewhere(progress, side * (want + EDGE_WITHIN)):
				walked += 1
				check(not _covered(band, progress, side * (want + EDGE_WITHIN)),
					"progress %.2f side %.0f: the band goes past %.2f" % [progress, side, want])
	check(walked >= 150,"only %d places were looked at beyond the edge" % walked)
