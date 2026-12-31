## Ramps (design 4.8): where they are, who takes off, what a jumping car does and misses, and the hazards switch.
## Loop A's left straight is x = 1.7 heading up, so a jump there is a change in y. The line is at (1.7, 3.7).
extends "res://tests/rally/rally_items_case.gd"

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RallyContact := preload("res://scripts/rally/rally_contact.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")

## The lip of the ramps made here, on the left straight, and how far before it the cars here start.
const LIP := 32.7
const RUN_UP := 0.1
const LEFT := -0.5
## The settings' slowest and fastest car speed, and the fastest one boosted: [speed, boost seconds].
const PACES: Array[Array] = [[1.0, 0.0], [5.0, 0.0], [5.0, 30.0], [1.0, 30.0]]


func _ramped(items: Array[ItemSpec], ramps: Array[RampSpec]) -> RallyTrack:
	var track := track_with(items)
	track.ramps = ramps
	return track


func _one_ramp(items: Array[ItemSpec] = [], lip := LIP, straight := 2.1) -> RallyTrack:
	return _ramped(items, [RampSpec.new(lip, -1.0, straight)])


func _rules(speed := 1.0, jump := 1.0) -> RallySettings:
	var rules := RallySettings.new()
	rules.ramps = true
	rules.speed = speed
	rules.jump_tiles = jump
	rules.help = SteeringHelp.Help.OFF
	return rules


# One car just before the lip, and a rabbit that stays away for 7.5 s.
func _sim(track: RallyTrack, rules: RallySettings, lateral := LEFT, lip := LIP) -> RallySim:
	var slots: Array[RallySlot] = [RallySlot.new("a")]
	var sim := RallySim.new(track, slots, rules, func() -> float: return 0.5)
	put(sim.cars["a"], track, lip - RUN_UP, lateral)
	return sim


# Steps until the car has had an event of this kind; returns every event kind seen on the way.
func _until(sim: RallySim, kind: RallyCar.Event, steer := Steer.Kind.NONE) -> Array[RallyCar.Event]:
	var seen: Array[RallyCar.Event] = []
	for i in 600:
		for event in sim.step(DT, {"a": steer}):
			seen.append(event.kind)
		if seen.has(kind):
			break
	return seen


func test_loop_a_has_a_ramp_on_each_long_straight() -> void:
	var got := []
	for ramp in loop_a().ramps:
		got.append([ramp.lip_progress, ramp.side, ramp.straight_after])
	# Ramp 1 ends at the line (34.8 - 32.8); ramp 2 at the top straight's end (5.0 - 2.9).
	eq(got, [[32.8, -1.0, 2.0], [2.9, 1.0, 2.1]], "lip, side, straight")


func test_the_longest_jump_stays_on_the_road_from_either_ramp() -> void:
	eq(loop_a().ramps.size(), 2, "ramps")
	for ramp in loop_a().ramps:
		var heading := loop_a().tangent_at(ramp.lip_progress)
		for out: float in [0.05, 0.4, 0.8]:
			var from := loop_a().point_beside(ramp.lip_progress, ramp.side * out)
			for i in 21:
				var on := loop_a().is_on_road(from.x + heading.x * 0.1 * i, from.y + heading.y * 0.1 * i)
				check(on, "lip %s, %s out, %s along" % [ramp.lip_progress, out, 0.1 * i])


func test_the_settings_default_to_no_ramps_a_1_tile_jump_and_hazards() -> void:
	var rules := RallySettings.new()
	eq([rules.ramps, rules.jump_tiles, rules.hazards], [false, 1.0, true], "defaults")
	eq([RallyCar.Event.PAD_BOOST, RallyCar.Event.TAKEOFF, RallyCar.Event.LANDING], [4, 5, 6], "event numbers")


func test_a_jump_covers_the_jump_length_at_every_speed() -> void:
	for pace: Array in PACES:
		for jump: float in [0.5, 1.0, 2.0]:
			_check_length(pace[0], pace[1], jump, jump)


func test_a_jump_setting_outside_half_to_2_tiles_is_held_to_it() -> void:
	_check_length(1.0, 0.0, 9.0, 2.0)
	_check_length(1.0, 0.0, 0.0, 0.5)


func test_a_jump_is_never_longer_than_the_straight_after_the_ramp() -> void:
	_check_length(1.0, 0.0, 2.0, 0.7, _one_ramp([], LIP, 0.7))


# The lip is at y = 3.7 + (34.8 - 32.7) = about 5.8; the car lands `want` further up, within one step's travel.
func _check_length(speed: float, boost: float, jump: float, want: float, track: RallyTrack = null) -> void:
	var on := _one_ramp() if track == null else track
	var sim := _sim(on, _rules(speed, jump))
	var car: RallyCar = sim.cars["a"]
	if boost > 0.0:
		car.grant_boost(boost)
	var seen := _until(sim, RallyCar.Event.LANDING)
	var flown := on.point_at(LIP).y - car.y
	# 1.4 tiles a second times the setting, times 1.5 boosted.
	var step := 1.4 * speed * (1.5 if boost > 0.0 else 1.0) * DT
	var what := "speed %s boost %s jump %s: flew %s, want %s" % [speed, boost, jump, flown, want]
	check(seen.has(RallyCar.Event.LANDING), what + " (no landing)")
	check(flown >= want - 1e-3 and flown <= want + step + 1e-3, what)


func test_takeoff_and_landing_are_told_once_and_counted() -> void:
	var sim := _sim(_one_ramp(), _rules())
	var car: RallyCar = sim.cars["a"]
	eq([car.airborne(), car.jumps, car.jump_progress()], [false, 0, 0.0], "before")
	var seen := _until(sim, RallyCar.Event.TAKEOFF)
	eq([car.airborne(), car.jumps], [true, 1], "after takeoff")
	var last := car.jump_progress()
	check(last >= 0.0 and last < 0.1, "just left: %s" % last)
	# Half of a 1 tile jump is about 21 steps of 1.4 / 60 tiles.
	for i in 21:
		sim.step(DT, {})
		check(car.jump_progress() > last, "progress rises: %s" % car.jump_progress())
		last = car.jump_progress()
	near(last, 0.5, 0.05, "half way")
	seen.append_array(_until(sim, RallyCar.Event.LANDING))
	eq(seen, [RallyCar.Event.TAKEOFF, RallyCar.Event.LANDING] as Array[RallyCar.Event], "events")
	eq([car.airborne(), car.jumps, car.jump_progress()], [false, 1, 0.0], "after")


func test_only_the_ramp_half_of_the_road_jumps() -> void:
	for pace: Array in PACES:
		var sim := _sim(_one_ramp(), _rules(pace[0]), 0.5)
		var car: RallyCar = sim.cars["a"]
		car.grant_boost(pace[1])
		for i in 60:
			sim.step(DT, {})
		eq(car.jumps, 0, "right half, speed %s" % [pace[0]])
		check(car.y < loop_a().point_at(LIP).y, "passed the lip")


func test_going_backward_over_a_lip_does_nothing() -> void:
	for pace: Array in PACES:
		var sim := _sim(_one_ramp(), _rules(pace[0]))
		var car: RallyCar = sim.cars["a"]
		put(car, sim.track, LIP + RUN_UP, LEFT)
		car.heading += PI
		car.grant_boost(pace[1])
		for i in 30:
			sim.step(DT, {})
		eq(car.jumps, 0, "backward, speed %s" % [pace[0]])
		check(car.y > loop_a().point_at(LIP).y, "passed the lip backward")


func test_without_the_setting_no_car_takes_off() -> void:
	var rules := _rules()
	rules.ramps = false
	var sim := _sim(_one_ramp(), rules)
	var seen := _until(sim, RallyCar.Event.TAKEOFF)
	var car: RallyCar = sim.cars["a"]
	eq([seen.has(RallyCar.Event.TAKEOFF), car.jumps, car.airborne()], [false, 0, false], "takeoff, jumps, airborne")


func test_nothing_steers_a_car_in_the_air() -> void:
	for pace: Array in PACES:
		var rules := _rules(pace[0])
		rules.help = SteeringHelp.Help.STRONG
		var sim := _sim(_one_ramp(), rules)
		var car: RallyCar = sim.cars["a"]
		car.grant_boost(pace[1])
		_until(sim, RallyCar.Event.TAKEOFF)
		var heading := car.heading
		var x := car.x
		for steer: Steer.Kind in [Steer.Kind.LEFT, Steer.Kind.NONE, Steer.Kind.RIGHT]:
			sim.step(DT, {"a": steer})
		eq([car.airborne(), car.heading], [true, heading], "speed %s" % [pace[0]])
		near(car.x, x, 1e-2, "straight")


func test_a_drift_held_at_takeoff_ends_with_no_boost() -> void:
	var sim := _sim(_one_ramp(), _rules())
	var car: RallyCar = sim.cars["a"]
	# 0.6 tiles before the lip a right hold of 0.3 s starts a drift; 0.4 s more reaches level 1.
	put(car, sim.track, LIP - 0.9, -0.9)
	# Turned 0.6 rad left of the road, so that the hold and its drift bring the nose round onto the ramp.
	car.heading -= 0.6
	var seen := _until(sim, RallyCar.Event.TAKEOFF, Steer.Kind.RIGHT)
	check(seen.has(RallyCar.Event.DRIFT_TIER_1), "was drifting at level 1: %s" % [seen])
	seen = _until(sim, RallyCar.Event.LANDING, Steer.Kind.NONE)
	eq([car.drifting(), car.boost_remaining], [false, 0.0], "drift, boost")
	check(not seen.has(RallyCar.Event.RELEASE_BOOST), "no release: %s" % [seen])


func test_boost_time_runs_on_in_the_air() -> void:
	var sim := _sim(_one_ramp(), _rules(5.0, 2.0))
	var car: RallyCar = sim.cars["a"]
	_until(sim, RallyCar.Event.TAKEOFF)
	car.grant_boost(1.0)
	for i in 6:
		sim.step(DT, {})
	eq(car.airborne(), true, "still up")
	near(car.boost_remaining, 0.9, 1e-9, "1 s less 6 steps")
	near(car.speed, 1.4 * 5.0 * 1.5, 1e-9, "boosted speed")


func test_walls_hold_a_car_in_the_air() -> void:
	for pace: Array in PACES:
		var sim := _sim(_one_ramp(), _rules(pace[0], 2.0))
		var car: RallyCar = sim.cars["a"]
		car.grant_boost(pace[1])
		_until(sim, RallyCar.Event.TAKEOFF)
		# Turned hard toward the left wall.
		car.heading = -PI * 0.9
		var seen := _until(sim, RallyCar.Event.LANDING)
		check(seen.has(RallyCar.Event.LANDING), "landed, speed %s" % [pace[0]])
		check(seen.has(RallyCar.Event.WALL_BUMP), "bumped, speed %s: %s" % [pace[0], seen])
		check(sim.track.is_on_road(car.x, car.y), "on the road, speed %s: x %s" % [pace[0], car.x])


# A bolt, a pad and the rabbit between the lip (32.7) and the landing (33.7), and a bolt after it.
func _busy_track() -> RallyTrack:
	return _one_ramp([
		ItemSpec.new(ItemSpec.Kind.BOLT, 33.2, LEFT),
		ItemSpec.new(ItemSpec.Kind.PAD, 33.2, LEFT),
		ItemSpec.new(ItemSpec.Kind.BOLT, 34.5, LEFT),
	])


func test_a_jump_clears_bolts_pads_and_the_rabbit_and_later_ones_work() -> void:
	for pace: Array in PACES:
		var sim := _sim(_busy_track(), _rules(pace[0]))
		sim.world.rabbit.first_start_s = 0.0
		var car: RallyCar = sim.cars["a"]
		car.grant_boost(pace[1])
		var seen := _until(sim, RallyCar.Event.LANDING)
		var what := "speed %s boost %s: " % [pace[0], pace[1]]
		eq(car.bolts, 0, what + "bolts in the air")
		check(seen.has(RallyCar.Event.LANDING), what + "landed")
		check(not seen.has(RallyCar.Event.PAD_BOOST), what + "no pad")
		eq(car.speed_scale, 1.0, what + "no rabbit")
		for i in 90:
			sim.step(DT, {})
		eq(car.bolts, 1, what + "the bolt after landing")


func test_the_same_things_touch_a_car_on_the_ground() -> void:
	var rules := _rules()
	rules.ramps = false
	var sim := _sim(_busy_track(), rules)
	sim.world.rabbit.first_start_s = 0.0
	var car: RallyCar = sim.cars["a"]
	var seen: Array[RallyCar.Event] = []
	var slowed := false
	for i in 60:
		for event in sim.step(DT, {}):
			seen.append(event.kind)
		slowed = slowed or car.speed_scale < 1.0
	# The pad's boost takes it 2.1 tiles in the second, so it reaches both bolts.
	eq([car.bolts, seen.has(RallyCar.Event.PAD_BOOST), slowed], [2, true, true], "bolts, pad, rabbit")


func test_cars_never_push_when_either_is_in_the_air() -> void:
	for up: Array in [[true, false], [false, true], [true, true]]:
		var a := RallyCar.new("a", 5.0, 2.0, 0.0)
		var b := RallyCar.new("b", 5.1, 2.0, 0.0)
		if up[0]:
			a.take_off(1.0, 0.0)
		if up[1]:
			b.take_off(1.0, 0.0)
		RallyContact.separate_cars([a, b] as Array[RallyCar])
		eq([a.x, b.x], [5.0, 5.1], "airborne %s" % [up])
		# 1 tile at 1.4 tiles a second is 43 steps; then they touch again.
		for i in 45:
			if a.airborne():
				a.fly(DT, wide())
			if b.airborne():
				b.fly(DT, wide())
		a.x = 5.0
		b.x = 5.1
		RallyContact.separate_cars([a, b] as Array[RallyCar])
		check(a.x < 5.0 and b.x > 5.1, "pushed after landing %s" % [up])


## A rabbit that is always crossing: every look is at a crossing that has not hit anyone yet.
class AlwaysRabbit extends RallyRabbit:
	func active_index_at(_time: float) -> int:
		return 0


# Loop A's own ramp 1 and rabbit, a 1 tile jump, at the slider's slowest and fastest speed (and boosted). The car runs up
# straight or turned as far as a computer driver lets its heading be off, 0.25 rad, starting at several spots so that the
# takeoff falls at different places within a step.
func test_a_1_tile_jump_from_ramp_1_is_never_slowed_by_the_rabbit() -> void:
	var slowed: Array[String] = []
	var jumped := 0
	var lip: float = loop_a().ramps[0].lip_progress
	for pace: Array in PACES:
		for off_rad: float in [-0.25, 0.0, 0.25]:
			for back: float in [0.2, 0.23, 0.26, 0.29]:
				var sim := _sim(loop_a(), _rules(pace[0]))
				sim.world.rabbit = AlwaysRabbit.new(0.0)
				var car: RallyCar = sim.cars["a"]
				put(car, sim.track, lip - back, LEFT)
				car.heading += off_rad
				car.grant_boost(pace[1])
				var slowest := 1.0
				# Until the car is a tile past the rabbit's spot.
				for i in 600:
					sim.step(DT, {})
					slowest = minf(slowest, car.speed_scale)
					if sim.track.nearest_progress(car.x, car.y) > sim.track.rabbit_progress + 1.0:
						break
				jumped += car.jumps
				if slowest < 1.0:
					slowed.append("speed %s boost %s turned %s back %s" % [pace[0], pace[1], off_rad, back])
	eq(jumped, 48, "a jump in every run")
	eq(slowed, [] as Array[String], "runs the rabbit slowed")


# The rabbit reaches 0.4 tiles each side of its spot at 33.28: from 32.88 to 33.68. Ramp 1 ends before that, and a 1 tile
# jump from it comes down 0.12 past it.
func test_ramp_1_ends_before_the_rabbit_and_a_1_tile_jump_lands_past_it() -> void:
	var ramp := loop_a().ramps[0]
	var reach_from := loop_a().rabbit_progress - 0.4
	var reach_to := loop_a().rabbit_progress + 0.4
	check(ramp.lip_progress < reach_from, "lip %s, rabbit from %s" % [ramp.lip_progress, reach_from])
	near(ramp.lip_progress + ramp.jump_length(1.0) - reach_to, 0.12, 0.005, "lands past the rabbit by")


# A ramp 2.1 tiles before the line's side of a lap: a 2 tile jump from 34 lands past it.
func _over_the_line(laps: int) -> RallySim:
	var rules := _rules(1.0, 2.0)
	rules.laps = laps
	var track := _one_ramp([], 34.0, 2.1)
	var sim := _sim(track, rules, LEFT, 34.0)
	var car: RallyCar = sim.cars["a"]
	# Once round, so the car has a lap's distance behind it.
	for share: float in [0.02, 0.25, 0.5, 0.75]:
		put(car, track, share * track.length(), LEFT)
		sim.step(DT, {})
	put(car, track, 34.0 - RUN_UP, LEFT)
	sim.step(DT, {})
	return sim


func test_a_lap_counts_while_the_car_is_in_the_air() -> void:
	var sim := _over_the_line(3)
	var car: RallyCar = sim.cars["a"]
	_until(sim, RallyCar.Event.TAKEOFF)
	eq(car.laps_completed, 0, "before the line")
	for i in 600:
		if car.laps_completed > 0:
			break
		sim.step(DT, {})
	eq([car.laps_completed, car.airborne()], [1, true], "laps, airborne")


func test_a_car_that_finishes_in_the_air_is_timed_and_put_down() -> void:
	var sim := _over_the_line(1)
	var car: RallyCar = sim.cars["a"]
	_until(sim, RallyCar.Event.TAKEOFF)
	for i in 600:
		if car.finished:
			break
		sim.step(DT, {})
	eq([car.finished, sim.finish_ticks.has("a"), car.airborne()], [true, true, false], "finished, timed, airborne")


# Puddle, cone and shield on the way, a bolt after them.
func _hazard_run(hazards: bool) -> Array:
	var rules := _rules()
	rules.ramps = false
	rules.hazards = hazards
	var track := track_with([
		ItemSpec.new(ItemSpec.Kind.SHIELD, 31.0, LEFT),
		ItemSpec.new(ItemSpec.Kind.PUDDLE, 32.9, LEFT),
		ItemSpec.new(ItemSpec.Kind.CONE, 33.9, LEFT),
		ItemSpec.new(ItemSpec.Kind.BOLT, 34.5, LEFT),
	])
	var sim := _sim(track, rules, LEFT, 31.0)
	var car: RallyCar = sim.cars["a"]
	var shield := false
	var slowest := 1.0
	for i in 190:
		sim.step(DT, {})
		shield = shield or car.has_shield
		slowest = minf(slowest, car.speed_scale)
	return [shield, slowest < 1.0, car.bolts]


func test_without_hazards_there_is_no_shield_puddle_or_cone() -> void:
	# The shield takes the puddle, so with hazards the cone is what slows.
	eq(_hazard_run(true), [true, true, 1], "hazards on: shield, slowed, bolt")
	eq(_hazard_run(false), [false, false, 1], "hazards off: shield, slowed, bolt")
