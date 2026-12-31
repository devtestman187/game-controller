## The rules ask the track only what a step needs: far from every ramp's lip neither the bump nor a takeoff asks where
## on the road a car is, and near one the answers stay what asking every time gives.
extends "res://tests/rally/rally_car_case.gd"

const Bump := preload("res://scripts/rally/rally_bump.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## A place this far or more before every lip is far from every ramp: the ramp's side reach and two tiles more.
const FAR_TILES := Rules.BUMP_RAMP_LONG_TILES + 2.0


## loop_a, counting the questions about where on the road a point is.
class CountingTrack extends "res://tests/rally/timed_track.gd":
	var along := 0
	var across := 0
	## Every question to the nearest-point search.
	var asked := 0

	func _init() -> void:
		super()
		ramps = TrackData.loop_a_ramps()

	func _nearest(x: float, y: float) -> PackedFloat64Array:
		asked += 1
		return super(x, y)

	func nearest_progress(x: float, y: float) -> float:
		along += 1
		return super(x, y)

	func lateral_offset(x: float, y: float) -> float:
		across += 1
		return super(x, y)


func _ramp_bump(track: RallyTrack) -> Bump:
	var rules := RallySettings.new()
	rules.bump = true
	rules.ramps = true
	return Bump.new(track, rules)


## A progress with every lip at least FAR_TILES ahead of it and at least FAR_TILES behind.
func _far_progress(track: RallyTrack) -> float:
	for step in 400:
		var p := step * track.length() / 400.0
		if track.ramps.all(func(r: RampSpec) -> bool:
				return (fposmod(r.lip_progress - p, track.length()) > FAR_TILES
						and fposmod(p - r.lip_progress, track.length()) > FAR_TILES)):
			return p
	return -1.0


func test_far_from_every_ramp_the_bump_does_not_ask_how_far_along_a_move_ends() -> void:
	var track := CountingTrack.new()
	var p := _far_progress(track)
	check(p >= 0.0, "a place far from every ramp")
	var at := track.point_at(p)
	var bump := _ramp_bump(track)
	var car := RallyCar.new("a", at.x, at.y, 0.0)
	track.along = 0
	track.across = 0
	check(not bump._enters_ramp(car, at.x + 0.1, at.y), "no ramp is entered there")
	eq(track.along, 0, "questions how far along")
	eq(track.across, 0, "questions how far across")


## What the ramp rule says, asked of the track every time: the car goes from the other half of the road onto a ramp's
## half, at most BUMP_RAMP_LONG_TILES before its lip.
func _enters(track: RallyTrack, x: float, y: float, to_x: float, to_y: float) -> bool:
	var there := track.nearest_progress(to_x, to_y)
	for ramp in track.ramps:
		if fposmod(ramp.lip_progress - there, track.length()) > Rules.BUMP_RAMP_LONG_TILES:
			continue
		if track.lateral_offset(to_x, to_y) * ramp.side > 0.0 and track.lateral_offset(x, y) * ramp.side <= 0.0:
			return true
	return false


func test_the_bump_says_the_same_about_ramps_at_places_all_round_both_loops() -> void:
	for track_id: String in ["loop_a", "loop_b"]:
		var track: RallyTrack = RallyTrack.by_id(track_id)
		var bump := _ramp_bump(track)
		var wrong := 0
		var entered := 0
		for step in 2000:
			var p := step * track.length() / 2000.0
			for side: float in [-0.4, 0.4]:
				var from := track.point_beside(p, side)
				var to := track.point_beside(p + 0.05, -side)
				var car := RallyCar.new("a", from.x, from.y, 0.0)
				var want := _enters(track, from.x, from.y, to.x, to.y)
				wrong += int(bump._enters_ramp(car, to.x, to.y) != want)
				entered += int(want)
		check(entered > 0, "%s: some moves enter a ramp" % track_id)
		eq(wrong, 0, "%s: answers that differ" % track_id)


# A car on the road's edge is past the wall margin: pushed farther out, every part of the push is refused. Its own
# distance and the whole push are the two questions; no halving is asked.
func test_a_push_off_the_road_from_past_the_wall_margin_is_refused_without_halving() -> void:
	for side: float in [-1.0, 1.0]:
		var track := CountingTrack.new()
		var p := _far_progress(track)
		var at := track.point_beside(p, side * track.road_width / 2.0)
		var out := track.point_beside(p, side * (track.road_width / 2.0 + 0.05))
		var bump := _ramp_bump(track)
		# Heading along the road: a push straight out is all sideways, so none of it counts as back.
		var along := track.tangent_at(p)
		var car := RallyCar.new("a", at.x, at.y, atan2(along.y, along.x))
		track.asked = 0
		bump._move(car, Vector2(out.x - at.x, out.y - at.y))
		eq([car.x, car.y], [at.x, at.y], "side %s: the car stays" % side)
		eq(track.asked, 2, "side %s: questions" % side)


# The reference asks the track at every part a halving can ask first: 1/2, 1/4, down to 1/2^18.
func test_a_move_said_to_leave_is_farther_at_every_halving_all_round_both_loops() -> void:
	for track_id: String in ["loop_a", "loop_b"]:
		var track: RallyTrack = RallyTrack.by_id(track_id)
		var random := RandomNumberGenerator.new()
		random.seed = 20261223
		var wrong := 0
		var said := 0
		for step in 3000:
			var p := random.randf() * track.length()
			# Cars at and just inside the road's edge, on either side: past the wall margin and short of it.
			var side := -1.0 if step % 2 == 0 else 1.0
			var at := track.point_beside(p, side * (track.road_width / 2.0 - random.randf_range(0.0, 0.1)))
			var dx := random.randf_range(-0.2, 0.2)
			var dy := random.randf_range(-0.2, 0.2)
			var edge := track.road_width / 2.0 - Rules.WALL_SCRAPE_MARGIN_TILES - Bump.INSIDE_MARGIN_TILES
			var than := maxf(edge, track.distance_to_centerline(at.x, at.y))
			track.narrow(at.x, at.y, at.x + dx, at.y + dy)
			if track.leaves(at.x, at.y, dx, dy, than):
				said += 1
				for k in range(1, Bump.HALVINGS + 1):
					var part := pow(0.5, k)
					wrong += int(track.distance_to_centerline(at.x + dx * part, at.y + dy * part) <= than)
			track.widen()
		check(said > 100, "%s: moves said to leave: got %d, want more than 100" % [track_id, said])
		eq(wrong, 0, "%s: parts that are not farther" % track_id)


func _ramp_sim(track: RallyTrack) -> RallySim:
	var rules := RallySettings.new()
	rules.ramps = true
	var slots: Array[RallySlot] = [RallySlot.new("a", RallySlot.Kind.PHONE)]
	return RallySim.new(track, slots, rules, RallySim.seeded_draw(1))


# One takeoff check of a car that went from `from_p` to `to_p`, `side` tiles right of the middle.
func _take_off(sim: RallySim, from_p: float, to_p: float, side: float) -> RallyCar:
	var car: RallyCar = sim.cars["a"]
	var to := sim.track.point_beside(to_p, side)
	car.x = to.x
	car.y = to.y
	var running: Array[RallyCar] = [car]
	var from: Dictionary[String, float] = {"a": from_p}
	var driven: Dictionary[String, Array] = {"a": []}
	sim._take_off(running, from, driven)
	return car


func test_a_takeoff_check_away_from_every_lip_does_not_ask_how_far_across_the_car_is() -> void:
	var track := CountingTrack.new()
	var sim := _ramp_sim(track)
	var p := _far_progress(track)
	track.across = 0
	var car := _take_off(sim, p, p + 0.02, 0.3)
	eq(car.jumps, 0, "jumps")
	eq(track.across, 0, "questions how far across")


func test_over_a_lip_the_car_jumps_on_the_ramp_s_half_and_not_on_the_other() -> void:
	for half: float in [1.0, -1.0]:
		var sim := _ramp_sim(CountingTrack.new())
		var ramp: RampSpec = sim.track.ramps[0]
		var car := _take_off(sim, ramp.lip_progress - 0.05, ramp.lip_progress + 0.05, ramp.side * 0.3 * half)
		eq(car.jumps, 1 if half > 0.0 else 0, "jumps on half %s" % half)
