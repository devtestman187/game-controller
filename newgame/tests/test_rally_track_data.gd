## What is authored on loop A: items, corners and the rabbit, from packages/rally_game/test/rally_track_test.dart.
extends "res://tests/rally/rally_case.gd"

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const CornerSpec := preload("res://scripts/rally/rally_corner.gd")


func _track() -> RallyTrack:
	return RallyTrack.by_id("loop_a")


## Heading change from a to b in radians; positive turns right on screen.
func _turn(a: RallyVec, b: RallyVec) -> float:
	return atan2(a.x * b.y - a.y * b.x, a.x * b.x + a.y * b.y)


func _ring_dist(a: float, b: float) -> float:
	return minf(absf(a - b), _track().length() - absf(a - b))


func _count(kind: ItemSpec.Kind) -> int:
	return _track().items.filter(func(i: ItemSpec) -> bool: return i.kind == kind).size()


func test_the_loop_has_fourteen_items_of_each_kind() -> void:
	eq(_count(ItemSpec.Kind.PAD), 2, "pads")
	eq(_count(ItemSpec.Kind.BOLT), 6, "bolts")
	eq(_count(ItemSpec.Kind.SHIELD), 1, "shields")
	eq(_count(ItemSpec.Kind.PUDDLE), 2, "puddles")
	eq(_count(ItemSpec.Kind.CONE), 3, "cones")
	eq(_track().items.size(), 14, "items")


func test_every_item_sits_on_the_road_inside_the_board() -> void:
	var track := _track()
	eq(track.items.size(), 14, "items to walk")
	for item in track.items:
		var p := track.point_beside(item.progress, item.lateral)
		check(item.progress >= 0.0 and item.progress <= track.length(), "progress %s" % item.progress)
		check(absf(item.lateral) <= track.road_width / 2.0, "lateral %s" % item.lateral)
		check(track.is_on_road(p.x, p.y), "item at %s is on the road" % item.progress)
		check(p.x >= 0.0 and p.x <= 14.0 and p.y >= 0.0 and p.y <= 14.0, "item at %s on the board" % item.progress)
		near(track.lateral_offset(p.x, p.y), item.lateral, 1e-3, "offset of item at %s" % item.progress)


func test_the_rabbit_crosses_on_a_straight() -> void:
	var track := _track()
	check(track.rabbit_progress > 0.0 and track.rabbit_progress <= track.length(), "rabbit on the loop")
	var a := track.tangent_at(track.rabbit_progress - 1.0)
	var b := track.tangent_at(track.rabbit_progress + 1.0)
	near(absf(_turn(a, b)), 0.0, 0.05, "heading change at the rabbit")


func test_the_corners_are_authored_in_order() -> void:
	var corners := _track().corners
	eq(corners.size(), 4, "corners")
	var drifts := 0
	var last := -1.0
	for c in corners:
		check(c.progress > last and c.progress <= _track().length(), "corner at %s ascends" % c.progress)
		last = c.progress
		if c.drift_allowed:
			drifts += 1
			check(c.hold_seconds > 0.0, "a drift corner is held")
		if c.gentle:
			check(c.drift_allowed, "a gentle corner drifts")
	eq(drifts, 3, "drift corners")
	eq(corners.filter(func(c: CornerSpec) -> bool: return c.gentle).size(), 1, "gentle corners")


## The four biggest heading changes over 3 tiles, each 3 tiles or more from the others.
func _peaks(samples: Dictionary[float, float]) -> Array[float]:
	var left := samples.duplicate()
	var out: Array[float] = []
	for k in 4:
		var best := -1.0
		for s: float in left:
			if best < 0.0 or left[s] > left[best]:
				best = s
		out.append(best)
		for s: float in left.keys():
			if _ring_dist(s, best) < 3.0:
				left.erase(s)
	return out


func test_the_four_corners_sit_at_the_four_largest_turns() -> void:
	var track := _track()
	var samples: Dictionary[float, float] = {}
	var s := 0.0
	while s < track.length():
		samples[s] = absf(_turn(track.tangent_at(s - 1.5), track.tangent_at(s + 1.5))) * 180.0 / PI
		s += 0.25
	check(samples.size() > 100, "samples: %d" % samples.size())
	var peaks := _peaks(samples) if samples.size() > 100 else [] as Array[float]
	var used: Dictionary[float, bool] = {}
	for c in track.corners:
		var near_peaks := peaks.filter(func(p: float) -> bool: return _ring_dist(p, c.progress) <= 1.5)
		check(not near_peaks.is_empty(), "corner at %s, peaks %s" % [c.progress, peaks])
		if not near_peaks.is_empty():
			check(not used.has(near_peaks[0]), "one corner a turn")
			used[near_peaks[0]] = true
	for p in peaks:
		check(samples[p] > 60.0, "turn at %s is %s degrees" % [p, samples[p]])


func test_the_left_side_bends_right_left_right() -> void:
	var track := _track()
	var start := track.nearest_progress(4.8, 12.0)
	var end := track.nearest_progress(1.75, 8.2)
	check(end > start, "the S runs forward: %s to %s" % [start, end])
	var signs: Array[int] = []
	var s := start
	while s <= end:
		var degrees := _turn(track.tangent_at(s - 0.5), track.tangent_at(s + 0.5)) * 180.0 / PI
		# Under 8 degrees is a straight stretch.
		if absf(degrees) >= 8.0:
			var side := 1 if degrees > 0.0 else -1
			if signs.is_empty() or signs[-1] != side:
				signs.append(side)
		s += 0.1
	eq(signs, [1, -1, 1] as Array[int], "bends")


func test_the_s_bend_follows_the_mockup_road_within_0_4_tile() -> void:
	for q: Array in [[4.72, 11.47], [4.38, 10.98], [4.15, 10.43], [4.01, 10.17], [3.82, 9.93], [3.57, 9.75],
			[2.32, 9.46], [2.14, 9.27]]:
		var x: float = q[0]
		var y: float = q[1]
		near(_track().distance_to_centerline(x, y), 0.0, 0.4, "mockup point %s" % [q])
