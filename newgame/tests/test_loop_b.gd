## Loop B, the wide loop, and the race options' track choice. Places are written in the look sketch's own tiles
## (mockups sheet: the loop's box from (0, 0) to (14.9, 8.4), y down), which sit (1.55, 1.8) into an 18 by 12 board:
## (18 - 14.9) / 2 = 1.55 and (12 - 8.4) / 2 = 1.8.
extends "res://tests/rally/rally_items_case.gd"

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")
const CornerSpec := preload("res://scripts/rally/rally_corner.gd")
const DriverRace := preload("res://tests/rally/driver_race.gd")
const Spline := preload("res://scripts/rally/rally_spline.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")

const SHIFT := Vector2(1.55, 1.8)


## A rabbit that is always crossing.
class AlwaysRabbit extends RallyRabbit:
	func active_index_at(_time: float) -> int:
		return 0


func _b() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


# How far a sketch spot is from the centerline point at `progress`.
func _off(progress: float, x: float, y: float) -> float:
	var p := _b().point_at(progress)
	return Vector2(p.x, p.y).distance_to(Vector2(x, y) + SHIFT)


func test_loop_b_is_one_object_on_an_18_by_12_board_that_holds_its_road() -> void:
	eq(_b().id, "loop_b", "id")
	check(RallyTrack.by_id("loop_b") == _b(), "the same object each time")
	eq(_b().board_tiles, Vector2i(18, 12), "board")
	var outside := 0
	var s := 0.0
	while s < _b().length():
		for side: float in [-1.0, 1.0]:
			var p := _b().point_beside(s, side)
			outside += 0 if Rect2(0, 0, 18, 12).has_point(Vector2(p.x, p.y)) else 1
		s += 0.25
	eq(outside, 0, "road edge points off the board")


func test_loop_b_runs_through_the_sketched_straights_and_is_about_49_tiles() -> void:
	# One spot in the middle of each stretch of the sketch.
	for spot: Vector2 in [Vector2(0, 4.2), Vector2(4.4, 0), Vector2(8.8, 1.2), Vector2(12, 2.4), Vector2(14.9, 5.4),
			Vector2(11, 8.4), Vector2(7.2, 5.8), Vector2(5.5, 1.5 + 1.7), Vector2(3.8, 5.8)]:
		var at := spot + SHIFT
		var off := _b().distance_to_centerline(at.x, at.y)
		check(off < 0.05, "%s: got %s off the road's middle, want under 0.05" % [spot, off])
	check(_b().length() > 47.0 and _b().length() < 51.0, "length: got %s, want 47..51" % _b().length())


func test_loop_b_starts_at_the_line_heading_up_and_closes() -> void:
	# The waypoints are about 0.6 apart on a straight, so the first is within 0.31 of the sketch's start.
	check(_off(0.0, 0.0, 2.3) < 0.31, "line: got %s off (0, 2.3), want under 0.31" % _off(0.0, 0.0, 2.3))
	near(_b().tangent_at(0.0).y, -1.0, 1e-3, "heading up at the line")
	var a := _b().point_at(_b().length() - 1e-6)
	var z := _b().point_at(0.0)
	check(Vector2(a.x - z.x, a.y - z.y).length() < 1e-4, "closed")


# Centerlines less than a road's width (2) apart overlap. Along one stretch, points 3.2 or more of arc apart are at
# least 2 apart even on the tightest bend: 2 * 1.6 * sin(3.2 / 3.2) = 2.69.
func test_no_stretch_of_loop_b_overlaps_another() -> void:
	var long := _b().length()
	var count := int(long / 0.2)
	var points: Array[Vector2] = []
	for i in count:
		var p := _b().point_at(long * i / count)
		points.append(Vector2(p.x, p.y))
	var closest := INF
	for i in count:
		for j in range(i + 1, count):
			var apart := long * (j - i) / count
			if minf(apart, long - apart) >= 3.2:
				closest = minf(closest, points[i].distance_to(points[j]))
	check(long > 40.0 and closest >= 2.0, "closest two stretches: got %s (length %s), want >= 2" % [closest, long])


## Points of the spline itself, about `step` apart. The track's own samples are joined by chords about 0.2 long, whose
## flats would swing a radius measured over so short a span by a tenth.
func _spline_points(step: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var ways := _b().waypoints
	var n := ways.size()
	for i in n:
		var around: Array[RallyVec] = [ways[(i - 1 + n) % n], ways[i], ways[(i + 1) % n], ways[(i + 2) % n]]
		for part in 100:
			var q := Spline.point(around, part / 100.0)
			if out.is_empty() or out[-1].distance_to(Vector2(q.x, q.y)) >= step:
				out.append(Vector2(q.x, q.y))
	return out


func test_no_bend_of_loop_b_is_tighter_than_1_6_tiles() -> void:
	var points := _spline_points(0.3)
	var smallest := INF
	for i in points.size():
		var a := points[i - 1]
		var b := points[i]
		var c := points[(i + 1) % points.size()]
		var cross := absf((b - a).cross(c - a))
		if cross >= 1e-6:
			smallest = minf(smallest, a.distance_to(b) * b.distance_to(c) * c.distance_to(a) / (2.0 * cross))
	check(smallest >= 1.6 and smallest < INF, "smallest radius: got %s, want >= 1.6" % smallest)


# Four cars one behind the other: 0.55 behind the line, then 1.2 more each, left and right of the middle in turn.
func test_loop_b_has_a_straight_clear_start_for_four_cars() -> void:
	var spots: Array[Vector2] = []
	for row in 4:
		var back: float = [0.55, 1.75, 2.95, 4.15][row]
		var t := _b().tangent_at(-back)
		check(absf(t.x) < 1e-3 and t.y < 0.0, "row %s: got heading %s %s, want straight up" % [back, t.x, t.y])
		var at := _b().point_beside(-back, -0.45 if row % 2 == 0 else 0.45)
		spots.append(Vector2(at.x, at.y))
	eq(_b().items.size(), 19, "items to stay clear of")
	for item in _b().items:
		var at := _b().point_beside(item.progress, item.lateral)
		for row in 4:
			var apart := spots[row].distance_to(Vector2(at.x, at.y))
			# 0.4 is the pickup reach.
			check(apart > 0.4, "item at %s is %.2f from the car of row %d" % [item.progress, apart, row])
	for ramp in _b().ramps:
		# The last row is 4.15 back; a ramp is nearly a tile long before its lip.
		var behind := fposmod(-ramp.lip_progress, _b().length())
		check(behind > 5.2, "ramp %s behind the line is among the start rows" % behind)


# Loop A has 3 cones, 6 bolts, 2 pads, 1 shield and 2 puddles in 34.8 tiles.
func test_loop_b_has_items_of_loop_as_kinds_in_like_numbers_per_tile() -> void:
	var loop_a_has := {ItemSpec.Kind.CONE: 3, ItemSpec.Kind.BOLT: 6, ItemSpec.Kind.PAD: 2, ItemSpec.Kind.SHIELD: 1,
			ItemSpec.Kind.PUDDLE: 2}
	# 14 items in 34.8 tiles make 19.7 in 49.
	check(absf(_b().items.size() - 19.7) <= 2.0, "items: got %d, want about 19.7" % _b().items.size())
	for kind: ItemSpec.Kind in loop_a_has:
		var got := _b().items.filter(func(item: ItemSpec) -> bool: return item.kind == kind).size()
		var want: float = loop_a_has[kind] * _b().length() / 34.8
		check(absf(got - want) <= 1.0, "kind %s: got %d, want about %.1f" % [kind, got, want])
	for item in _b().items:
		check(absf(item.lateral) < 1.0, "item off the road: %s" % item.lateral)


func test_loop_b_has_the_sketched_ramps_and_the_longest_jump_lands_on_the_straight() -> void:
	eq(_b().ramps.size(), 2, "ramps")
	# Top straight, south half; bottom straight (heading left), south half.
	var want: Array[Array] = [[5.8, 0.0, 1.0], [10.0, 8.4, -1.0]]
	for i in _b().ramps.size():
		var ramp := _b().ramps[i]
		var off := _off(ramp.lip_progress, want[i][0], want[i][1])
		check(off < 0.05, "ramp %d: got %s off its spot, want under 0.05" % [i, off])
		eq(ramp.side, want[i][2], "side of ramp %d" % i)
		var heading := _b().tangent_at(ramp.lip_progress)
		eq(ramp.jump_length(1.0), 1.0, "the usual jump from ramp %d" % i)
		var longest := ramp.jump_length(2.0)
		var landing := _b().tangent_at(ramp.lip_progress + longest)
		var bend := Vector2(heading.x, heading.y).angle_to(Vector2(landing.x, landing.y))
		# A heading is taken from samples about 0.2 apart, so it starts to turn just before a bend does.
		check(absf(bend) < 0.05,"ramp %d: the road turns %s rad under the longest jump" % [i, bend])
		for out: float in [0.05, 0.4, 0.8]:
			var from := _b().point_beside(ramp.lip_progress, ramp.side * out)
			var end := Vector2(from.x, from.y) + Vector2(heading.x, heading.y) * longest
			check(_b().is_on_road(end.x, end.y), "ramp %d, %s out: lands off the road" % [i, out])


func test_loop_b_rabbit_crosses_the_left_straight_as_sketched() -> void:
	var off := _off(_b().rabbit_progress, 0.0, 5.2)
	check(off < 0.05, "rabbit: got %s off (0, 5.2), want under 0.05" % off)
	near(_b().tangent_at(_b().rabbit_progress).y, -1.0, 1e-3, "across a straight")


# As on loop A: a car in the air over the rabbit's spot is not slowed, and one on the road is.
func test_a_jump_over_loop_bs_rabbit_is_not_slowed() -> void:
	for jumping: bool in [true, false]:
		var rules := RallySettings.new()
		rules.ramps = true
		var slots: Array[RallySlot] = [RallySlot.new("a")]
		var sim := RallySim.new(_b(), slots, rules, func() -> float: return 0.5)
		sim.world.rabbit = AlwaysRabbit.new(0.0)
		var car: RallyCar = sim.cars["a"]
		put(car, sim.track, sim.track.rabbit_progress - 0.45, -0.5)
		if jumping:
			car.take_off(1.0, 0.0)
		var slowest := 1.0
		# 1.4 tiles a second for 0.6 s: 0.84 tiles, to 0.39 past the spot.
		for i in 36:
			sim.step(DT, {})
			slowest = minf(slowest, car.speed_scale)
		check((slowest == 1.0) == jumping, "jumping %s: slowest speed share %s" % [jumping, slowest])
	check(absf(_off(_b().rabbit_progress, 0.0, 5.2)) < 0.05, "on loop B's own crossing")


# The arc middles of the four 1.9 tile bends: the arc's center, then 1.9 out along the diagonal (0.707 * 1.9 = 1.344).
func test_loop_b_has_drift_corners_at_its_four_widest_bends() -> void:
	var want: Array[Vector2] = [Vector2(0.556, 0.556), Vector2(14.344, 2.956), Vector2(14.344, 7.844),
			Vector2(0.556, 7.844)]
	eq(_b().corners.size(), 4, "corners")
	for spot in want:
		var found := _b().corners.filter(func(c: CornerSpec) -> bool: return _off(c.progress, spot.x, spot.y) < 0.1)
		eq(found.size(), 1, "a corner at %s" % spot)
	for corner in _b().corners:
		eq([corner.turn, corner.drift_allowed], [CornerSpec.Turn.RIGHT, true], "turn and drift")
		check(corner.hold_seconds > 0.0, "held for a while")


# Wall bumps per tile of 10 one-car races of 5 laps, at car speed 2 (at speed 1, 5 laps of loop B pass the 150 s stop).
func _scrapes_per_tile(track_id: String) -> float:
	var bumps := 0
	var tiles := 0.0
	for race_seed in 10:
		var rules := RallySettings.new()
		rules.laps = 5
		rules.speed = 2.0
		var race := DriverRace.new([0.5], race_seed, rules, track_id)
		while not race.sim.race_over():
			race.step()
		eq(race.sim.track.id, track_id, "driven on")
		eq((race.sim.cars["c0"] as RallyCar).laps_completed, 5, "laps of seed %d on %s" % [race_seed, track_id])
		bumps += race.wall_bumps
		tiles += 5.0 * race.sim.track.length()
	return bumps / tiles


func test_a_computer_car_scrapes_loop_b_no_more_per_tile_than_loop_a() -> void:
	var a := _scrapes_per_tile("loop_a")
	var b := _scrapes_per_tile("loop_b")
	check(b <= a, "scrapes per tile: loop_b %.4f, want at most loop_a's %.4f" % [b, a])


func test_a_race_is_on_loop_b_unless_its_options_name_another_track() -> void:
	eq(Options.new().track_id, "loop_b", "default")
	eq(RaceSession.new(Options.new(), 1).sim.track.id, "loop_b", "a race with the defaults")
	var options := Options.new()
	options.track_id = "loop_a"
	var session := RaceSession.new(options, 1)
	eq(session.sim.track.id, "loop_a", "a race that asks for loop_a")
	check(session.start_line().contains("track loop_a,"), "log line: %s" % session.start_line())
