extends "res://tests/case.gd"
## The new drift's rules, on loop_b: one car driven by scripted holds. At speed setting 2 the car's base speed is
## 1.4 x 2 x 1.2 = 3.36 tiles/s.

const Car := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Track := preload("res://scripts/rally/rally_track.gd")
const Turns := preload("res://scripts/rally/rally_turns.gd")
const NewDrift := preload("res://scripts/rally/rally_new_drift.gd")
const Edges := preload("res://scripts/rally/rally_edges.gd")
const DT := 1.0 / 60.0
const CRUISE := 3.36

var _track: Track = Track.by_id("loop_b")
var _bends: Array[Turns.Turn] = Turns.of(_track)
var _events: Array[Car.Event] = []


func near(got: float, want: float, slack: float, what: String) -> void:
	check(absf(got - want) <= slack, "%s: got %s, want %s" % [what, got, want])


# The longest bend of that side (0: of either).
func _bend(side := 0.0) -> Turns.Turn:
	var best: Turns.Turn = null
	for one in _bends:
		if (side == 0.0 or one.side == side) and (best == null or one.length > best.length):
			best = one
	if best == null:
		check(false, "no bend of side %s" % side)
		best = Turns.Turn.new()
		best.side = 1.0
		best.length = 1.0
		best.angle = 1.0
		best.done.append(0.0)
	return best


func _car(at: float, lane := 0.0, setting := 2.0) -> Car:
	var p := _track.point_beside(at, lane)
	var t := _track.tangent_at(at)
	var car := Car.new("a", p.x, p.y, atan2(t.y, t.x), setting)
	car.use_new_drift(_bends)
	_events.clear()
	return car


func _key(bend: Turns.Turn) -> Steer.Kind:
	return Steer.Kind.RIGHT if bend.side > 0.0 else Steer.Kind.LEFT


func _drive(car: Car, key: Steer.Kind, steps: int) -> void:
	for i in steps:
		_events.append_array(car.step(DT, key, _track))


func _road_heading(at: float) -> float:
	var t := _track.tangent_at(at)
	return atan2(t.y, t.x)


# Holds until the road has this much of the bend's heading left to turn, in degrees.
func _hold_to(car: Car, bend: Turns.Turn, left_deg: float) -> void:
	for i in 600:
		var here := _track.nearest_progress(car.x, car.y)
		var past := fposmod(here - bend.start, _track.length())
		if past < bend.length and absf(angle_difference(_road_heading(here), _road_heading(bend.start + bend.length))) <= deg_to_rad(left_deg):
			return
		_drive(car, _key(bend), 1)
	check(false, "never within %s degrees of the bend's end" % left_deg)


# A car `lead_s` seconds of driving before the bend's start (negative: that long into it).
func _before(bend: Turns.Turn, lead_s: float, setting := 2.0) -> Car:
	return _car(bend.start - lead_s * CRUISE * setting / 2.0, 0.0, setting)


func _count(event: Car.Event) -> int:
	return _events.count(event)


func test_loop_b_has_six_big_bends_both_ways() -> void:
	eq(_bends.size(), 6, "bends")
	check(_bends.all(func(b: Turns.Turn) -> bool: return b.angle >= deg_to_rad(60.0)), "each 60 degrees or more")
	check(_bends.any(func(b: Turns.Turn) -> bool: return b.side > 0.0), "one to the right")
	check(_bends.any(func(b: Turns.Turn) -> bool: return b.side < 0.0), "one to the left")


func test_the_base_speed_is_a_fifth_over_todays_at_every_setting() -> void:
	# 1.4 x setting x 1.2.
	for row: Array in [[1.0, 1.68], [2.0, 3.36], [3.0, 5.04]]:
		var car := _car(_bend().start - 5.0, 0.0, row[0])
		_drive(car, Steer.Kind.NONE, 1)
		near(car.speed, row[1], 1e-6, "setting %s" % row[0])


func test_a_full_turn_has_todays_radius() -> void:
	# Full steer is 2.0 rad/s at 1.4 tiles/s, a radius of 0.7 tiles: at 3.36 tiles/s that is 4.8 rad/s, 0.08 a step.
	var car := _car(_straight())
	_drive(car, Steer.Kind.RIGHT, 9)
	var was := car.heading
	_drive(car, Steer.Kind.RIGHT, 1)
	near(car.heading - was, 0.08, 1e-4, "turn of one step")


# A place with no big bend from 0.5 s ahead on, for either side.
func _straight() -> float:
	var best := 0.0
	var room := -1.0
	for i in 200:
		var at := i * _track.length() / 200.0
		var least := _track.length()
		for bend in _bends:
			var to := fposmod(bend.start - at, _track.length())
			var past := fposmod(at - bend.start, _track.length())
			least = minf(least, 0.0 if past <= bend.length else to)
		if least > room:
			room = least
			best = at
	return best


func test_turning_costs_a_fifth_within_0_4_s_and_comes_back_within_0_6() -> void:
	var drift := NewDrift.new(_bends, 2.0)
	# 0.08 rad a step at 3.36 tiles/s is full turning. Six steps: 0.5 of the 0.2 loss per second allows 0.95.
	for i in 6:
		drift.note_turning(DT, 0.08, CRUISE)
	near(drift.speed_share(), 0.95, 1e-6, "after 0.1 s")
	for i in 24:
		drift.note_turning(DT, 0.08, CRUISE)
	near(drift.speed_share(), 0.8, 1e-6, "after 0.5 s")
	for i in 6:
		drift.note_turning(DT, 0.0, CRUISE)
	check(drift.speed_share() < 0.85, "not back at once: %s" % drift.speed_share())
	# The average empties in 0.3 s and the share rises 0.2 in 0.6 s.
	for i in 48:
		drift.note_turning(DT, 0.0, CRUISE)
	near(drift.speed_share(), 1.0, 1e-6, "back")


func test_the_car_is_slower_for_turning() -> void:
	var car := _car(_straight())
	_drive(car, Steer.Kind.RIGHT, 18)
	check(car.speed < CRUISE * 0.93 and car.speed >= CRUISE * 0.8 - 1e-6, "speed in a turn: %s" % car.speed)


func test_a_hold_from_just_before_a_bend_drifts_after_todays_hold_time() -> void:
	var bend := _bend()
	var car := _before(bend, 0.3)
	# Today's 0.3 s hold at setting 2 is 0.15 s, 9 steps.
	_drive(car, _key(bend), 8)
	check(not car.drifting(), "not yet")
	_drive(car, _key(bend), 2)
	check(car.drifting(), "drifting")
	eq(car.drift_tier(), 1, "tier")
	eq(car.drift_direction(), _key(bend), "its side")
	eq(_count(Car.Event.DRIFT_TIER_1), 1, "the start said once")
	check(car.drift_seconds() >= 0.0 and car.drift_charge() < 0.5, "charge %s" % car.drift_charge())


func test_a_hold_outside_the_window_is_an_ordinary_turn() -> void:
	var bend := _bend()
	check(bend.length > 0.95 * CRUISE, "the bend is long enough for the late case: %s" % bend.length)
	# [seconds before the bend's start, side's key, drifts]
	var wrong := Steer.Kind.LEFT if bend.side > 0.0 else Steer.Kind.RIGHT
	for row: Array in [[0.45, _key(bend), true], [0.65, _key(bend), false], [-0.7, _key(bend), true],
			[-0.9, _key(bend), false], [0.3, wrong, false]]:
		var car := _before(bend, row[0])
		_drive(car, row[1], 20)
		eq(car.drifting(), row[2], "pressed %s s before, %s" % [row[0], row[1]])
	var on_straight := _car(_straight())
	_drive(on_straight, Steer.Kind.RIGHT, 20)
	check(not on_straight.drifting(), "on the straight")


func test_a_drift_follows_the_road_and_is_pulled_to_the_middle_slowly() -> void:
	var bend := _bend()
	var car := _car(bend.start - 0.3 * CRUISE, 0.4)
	_drive(car, _key(bend), 12)
	var offset := absf(_track.lateral_offset(car.x, car.y))
	_drive(car, _key(bend), 30)
	var after := absf(_track.lateral_offset(car.x, car.y))
	# 0.3 tiles a second for 0.5 s is 0.15 tiles.
	check(after < offset and offset - after <= 0.17, "pull: %s to %s" % [offset, after])
	var along := _road_heading(_track.nearest_progress(car.x, car.y))
	check(absf(angle_difference(car.heading, along)) < 0.3, "along the road")
	check(not car.edges.on_grass(), "on the road")


func test_still_held_at_the_end_it_pays_by_itself_both_ways() -> void:
	for side: float in [1.0, -1.0]:
		var bend := _bend(side)
		var car := _before(bend, 0.3)
		_hold_to(car, bend, 15.0)
		eq(car.drift_tier(), 2, "letting go would pay")
		eq(_count(Car.Event.DRIFT_TIER_2), 1, "said once")
		for i in 120:
			if _count(Car.Event.RELEASE_BOOST) > 0:
				break
			_drive(car, _key(bend), 1)
		eq(_count(Car.Event.RELEASE_BOOST), 1, "paid, side %s" % side)
		near(car.new_drift.pay_factor(), 1.25, 1e-6, "the whole bend")
		check(not car.drifting(), "the drift is over")
		_drive(car, _key(bend), 1)
		check(car.speed > CRUISE * 1.15, "faster: %s" % car.speed)
		_drive(car, _key(bend), 34)
		near(car.new_drift.pay_factor(), 1.25, 1e-6, "still, just before 0.6 s")
		_drive(car, _key(bend), 2)
		near(car.new_drift.pay_factor(), 1.0, 1e-6, "over after 0.6 s")
		eq(_count(Car.Event.RELEASE_BOOST), 1, "once")


func test_the_back_half_is_paid_longer() -> void:
	var bend := _bend()
	var car := _before(bend, 0.3)
	car.drift_charge_factor = 1.25
	_hold_to(car, bend, 15.0)
	_drive(car, Steer.Kind.NONE, 1)
	# 0.6 s x 1.25 = 0.75 s, 45 steps.
	_drive(car, Steer.Kind.NONE, 42)
	near(car.new_drift.pay_factor(), 1.25, 1e-6, "at 43 steps")
	_drive(car, Steer.Kind.NONE, 4)
	near(car.new_drift.pay_factor(), 1.0, 1e-6, "at 47 steps")


func test_a_late_press_is_paid_less_but_no_less_than_an_eighth() -> void:
	var bend := _bend()
	var car := _before(bend, -0.7)
	_drive(car, _key(bend), 12)
	_hold_to(car, bend, 15.0)
	_drive(car, Steer.Kind.NONE, 1)
	var pay := car.new_drift.pay_factor()
	check(pay >= 1.125 - 1e-6 and pay < 1.22, "late pay: %s" % pay)


func test_letting_go_pays_only_with_20_degrees_or_less_left() -> void:
	var bend := _bend()
	for row: Array in [[32.0, 0], [16.0, 1]]:
		var car := _before(bend, 0.3)
		_hold_to(car, bend, row[0])
		_drive(car, Steer.Kind.NONE, 1)
		eq(_count(Car.Event.RELEASE_BOOST), row[1], "let go with %s degrees left" % row[0])
		check(not car.drifting(), "over")


func test_one_bend_pays_once() -> void:
	# The shortest bend at setting 3, where a press counts for 0.8 s x 5.04 = 4 tiles into a bend: after the pay, the
	# next press is still in time for this bend.
	var bend: Turns.Turn = null
	for one in _bends:
		if bend == null or one.length < bend.length:
			bend = one
	if bend == null:
		check(false, "no bend")
		return
	var car := _before(bend, 0.3, 3.0)
	_hold_to(car, bend, 19.0)
	_drive(car, Steer.Kind.NONE, 1)
	eq(_count(Car.Event.RELEASE_BOOST), 1, "paid")
	var past := fposmod(_track.nearest_progress(car.x, car.y) - bend.start, _track.length())
	check(past < bend.length and past < 0.8 * car.speed, "still in the window: %s tiles in" % past)
	_drive(car, _key(bend), 8)
	check(not car.drifting(), "no second drift in the same bend")
	_drive(car, Steer.Kind.NONE, 1)
	eq(_count(Car.Event.RELEASE_BOOST), 1, "paid once")


func test_after_the_end_the_held_button_does_nothing_for_0_8_s() -> void:
	var bend := _bend()
	var car := _before(bend, 0.3)
	for i in 240:
		_drive(car, _key(bend), 1)
		if _count(Car.Event.RELEASE_BOOST) > 0:
			break
	# 0.8 s is 48 steps.
	_drive(car, _key(bend), 45)
	check(car.new_drift.following(), "still following")
	_drive(car, _key(bend), 5)
	check(not car.new_drift.following(), "the button steers again")
	var was := car.heading
	_drive(car, _key(bend), 1)
	check((car.heading - was) * bend.side > 0.06, "a hard turn: %s" % (car.heading - was))


func test_a_pad_boost_and_the_pay_do_not_stack() -> void:
	var bend := _bend()
	var car := _before(bend, 0.3)
	_hold_to(car, bend, 15.0)
	car.grant_boost(1.5)
	# The speed of a step is set before that step's turning is counted.
	var share := car.new_drift.speed_share()
	_drive(car, Steer.Kind.NONE, 1)
	near(car.new_drift.pay_factor(), 1.25, 1e-6, "paid under a boost")
	near(car.speed, CRUISE * 1.5 * share, 1e-6, "the larger alone")


func test_gravel_and_a_take_off_end_the_drift_unpaid_and_lock_for_0_3_s() -> void:
	var bend := _bend()
	var jumped := _before(bend, 0.3)
	_drive(jumped, _key(bend), 12)
	jumped.take_off(1.0, 0.0)
	jumped.land()
	check(not jumped.drifting(), "a take-off ends it")
	# Pressed again at once: 12 steps are past the hold time, inside the 18 of the lock.
	_drive(jumped, _key(bend), 12)
	check(not jumped.drifting(), "none for 0.3 s")
	_drive(jumped, Steer.Kind.NONE, 1)
	eq(_count(Car.Event.RELEASE_BOOST), 0, "unpaid")
	var car := _before(bend, 0.3)
	_drive(car, _key(bend), 12)
	check(car.drifting(), "drifting")
	var here := _track.nearest_progress(car.x, car.y)
	var out := _track.point_beside(here, _track.road_width / 2.0 + 0.2)
	if _track.edges.kind(1.0, here) != Edges.Kind.GRASS:
		out = _track.point_beside(here, -_track.road_width / 2.0 - 0.2)
	car.x = out.x
	car.y = out.y
	_drive(car, _key(bend), 1)
	check(car.edges.on_grass(), "in the gravel")
	check(not car.drifting(), "gravel ends it")
	eq(_count(Car.Event.RELEASE_BOOST), 0, "unpaid")


func test_leaning_on_a_wall_with_the_button_held_leaves_70_percent() -> void:
	var at := -1.0
	var side := 1.0
	for i in 400:
		var s := i * _track.length() / 400.0
		for one: float in [1.0, -1.0]:
			if at < 0.0 and _track.edges.kind(one, s) == Edges.Kind.WALL and _track.edges.kind(one, s + 2.0) == Edges.Kind.WALL:
				at = s
				side = one
	var car := _car(at, side * (_track.road_width / 2.0 - 0.2))
	var key := Steer.Kind.RIGHT if side > 0.0 else Steer.Kind.LEFT
	_drive(car, key, 30)
	# The wall's own slide leaves 0.9, the lean 0.7 of that.
	near(car.speed, CRUISE * 0.9 * 0.7, 1e-6, "leaning")
