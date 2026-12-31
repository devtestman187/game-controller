## Seeded races of three computer cars and a slow driver, measured for how the cars get on with each other. Overlap is
## worked out here from the cars' places and noses alone, with sizes of its own, so that it does not take the rules'
## word for where a car is.
extends RefCounted

const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceStart := preload("res://scripts/race/race_start.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const LAPS := 3
const STEP_S := 1.0 / 60.0
## The slow driver looks and steers only this often.
const SLOW_REACTION_S := 0.25
const SLOW_LOOK_TILES := 0.9
const SLOW_DEADBAND_RAD := 0.12
## The big screen's drawn body after the cars were made smaller is 1.9 x 4.1 model units x 1.035 / 3.2 = 0.6145 x
## 1.326 tiles; the body that touches is 90% of that: 0.553 wide, 1.193 long.
const HALF_WIDE := 0.2765
const HALF_LONG := 0.5967
## An overlap this deep is seen.
const SEEN_TILES := 0.05
## A car that gains less than this much road in a second is stuck.
const STUCK_TILES := 0.3
const LIMIT_S := 200.0


class Result extends RefCounted:
	var steps := 0
	var overlapping := 0
	var longest_s := 0.0
	var bumps_most := 0
	var stuck := 0
	## The least of a car's pace among the others as a share of its pace alone, over all cars and races.
	var worst_pace := INF
	var mean_pace := 0.0

	func share() -> float:
		return float(overlapping) / maxf(1.0, steps)


## How deep two capsules of the sizes above are in each other, in tiles; 0 or less when apart.
static func depth(a: RallyCar, b: RallyCar) -> float:
	var half := HALF_LONG - HALF_WIDE
	var a_axis := Vector2.from_angle(a.heading) * half
	var b_axis := Vector2.from_angle(b.heading) * half
	var at_a := Vector2(a.x, a.y)
	var at_b := Vector2(b.x, b.y)
	var on := Geometry2D.get_closest_points_between_segments(at_a - a_axis, at_a + a_axis, at_b - b_axis,
			at_b + b_axis)
	return 2.0 * HALF_WIDE - on[0].distance_to(on[1])


## `with_pace` also drives every car alone, for worst_pace and mean_pace; without it they stay unset.
static func run(races: int, first_seed := 100, with_pace := true) -> Result:
	var out := Result.new()
	var paces := 0
	for race in races:
		var session := RaceSession.new(_options(), first_seed + race)
		var want := _Slow.new()
		var bumps := _race(session, want, out)
		out.bumps_most = maxi(out.bumps_most, bumps)
		var ids: Array = session.sim.cars.keys() if with_pace else []
		for id: String in ids:
			var share := _pace(session.sim, id) / _pace(_solo(first_seed + race, id), id)
			out.worst_pace = minf(out.worst_pace, share)
			out.mean_pace += share
			paces += 1
	out.mean_pace /= maxi(1, paces)
	return out


static func _options() -> Options:
	var options := Options.new()
	options.laps = LAPS
	return options


static func _race(session: RaceSession, want: _Slow, out: Result) -> int:
	var sim := session.sim
	var bumps := 0
	var run_s: Dictionary[String, float] = {}
	var marks: Dictionary[String, Vector2] = {}
	while not sim.race_over() and sim.race_time_s < LIMIT_S:
		var held := want.steer(sim, sim.cars[RaceSession.PLAYER_ID])
		for event in session.advance(STEP_S, held):
			if event.kind == RallyCar.Event.BUMP:
				bumps += 1
		if sim.phase != RallySim.Phase.RACING:
			continue
		out.steps += 1
		out.overlapping += 1 if _overlaps(sim, run_s, out) else 0
		_count_stuck(sim, marks, out)
	return bumps


# True while any two running cars overlap enough to be seen; follows how long each pair has done so.
static func _overlaps(sim: RallySim, run_s: Dictionary[String, float], out: Result) -> bool:
	var any := false
	var cars: Array[RallyCar] = []
	cars.assign(sim.cars.values())
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			var key := "%d-%d" % [i, j]
			var a := cars[i]
			var b := cars[j]
			if a.airborne() or b.airborne() or a.finished or b.finished or depth(a, b) <= SEEN_TILES:
				run_s.erase(key)
				continue
			any = true
			run_s[key] = run_s.get(key, 0.0) + STEP_S
			out.longest_s = maxf(out.longest_s, run_s[key])
	return any


# marks: each car's (racing time, race distance) at the start of the second being watched.
static func _count_stuck(sim: RallySim, marks: Dictionary[String, Vector2], out: Result) -> void:
	for id: String in sim.cars:
		var car := sim.cars[id]
		if car.finished:
			continue
		var at := car.race_distance(sim.track)
		var mark: Vector2 = marks.get(id, Vector2(sim.race_time_s, at))
		if not marks.has(id) or at - mark.y >= STUCK_TILES:
			marks[id] = Vector2(sim.race_time_s, at)
		elif sim.race_time_s - mark.x > 1.0:
			out.stuck += 1
			marks[id] = Vector2(sim.race_time_s, at)


# Tiles of road a second, to the finish or to the race's end.
static func _pace(sim: RallySim, id: String) -> float:
	var car := sim.cars[id]
	var time_s: float = sim.finish_times_s.get(id, sim.race_time_s)
	return car.race_distance(sim.track) / time_s


# The same car with the same driver and start, alone on the track.
static func _solo(race_seed: int, id: String) -> RallySim:
	var session := RaceSession.new(_options(), race_seed)
	var slot := RallySlot.new(id, RallySlot.Kind.PHONE if id == RaceSession.PLAYER_ID else RallySlot.Kind.CPU)
	slot.start_row = RaceSession.GRID.find(id)
	var rules := session.sim.settings
	var sim := RallySim.new(session.sim.track, [slot] as Array[RallySlot], rules, RallySim.seeded_draw(race_seed))
	var driver: RallyDriver = session.drivers.get(id)
	if driver != null:
		sim.help_of[id] = session.sim.help_of[id]
	var want := _Slow.new()
	while not sim.race_over() and sim.race_time_s < LIMIT_S:
		var held := want.steer(sim, sim.cars[id]) if driver == null else driver.steer(sim)
		sim.step(STEP_S, {id: held} as Dictionary[String, Steer.Kind])
	return sim


class _Slow extends RefCounted:
	var _held := Steer.Kind.NONE
	var _next_s := 0.0

	func steer(sim: RallySim, car: RallyCar) -> Steer.Kind:
		if sim.time_s < _next_s:
			return _held
		_next_s = sim.time_s + SLOW_REACTION_S
		var track := sim.track
		var aim := track.point_beside(track.nearest_progress(car.x, car.y) + SLOW_LOOK_TILES, 0.0)
		var error := angle_difference(car.heading, atan2(aim.y - car.y, aim.x - car.x))
		_held = Steer.Kind.NONE
		if absf(error) >= SLOW_DEADBAND_RAD:
			_held = Steer.Kind.RIGHT if error > 0.0 else Steer.Kind.LEFT
		return _held
