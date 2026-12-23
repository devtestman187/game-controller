## How a driver moves in each pose: a lean, a nod, a wobble and two bounces, all from rest and back, none of them
## above the seat and none with a jump.
extends "res://tests/case.gd"

const Motion := preload("res://scripts/race/race_driver_motion.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")

const STEP_S := 1.0 / 60.0
## The most a picture may change: 2 degrees, and a fortieth of a unit.
const ANGLE_STEP_RAD := 0.0350
const LIFT_STEP := 0.0251
const NEAR := 0.0005


# Where a driver at rest is after long enough in one unchanging moment to reach it.
func _at(kind: DriverState.Kind, since_s: float, side := 0, turn := 0.0) -> Motion:
	var motion := Motion.new()
	motion.follow(_state(kind, since_s, side, turn), 1.0)
	return motion


func _state(kind: DriverState.Kind, since_s: float, side := 0, turn := 0.0) -> DriverState:
	var state := DriverState.new()
	state.kind = kind
	state.since_s = since_s
	state.side = side
	state.turn = turn
	return state


func _is(got: float, want: float, what: String) -> void:
	check(absf(got - want) <= NEAR, "%s: got %.4f, want %.4f" % [what, got, want])


func _still(motion: Motion, what: String) -> void:
	_is(motion.roll_rad, 0.0, what + " roll")
	_is(motion.pitch_rad, 0.0, what + " pitch")
	_is(motion.lift, 0.0, what + " lift")


func test_a_plain_driver_is_still() -> void:
	for since_s: float in [0.0, 0.2, 0.7, 30.0]:
		_still(_at(DriverState.Kind.PLAIN, since_s), "plain after %.1f s" % since_s)


# 6 degrees at a full lean; half way through the ease, half of it.
func test_a_turn_leans_to_the_bends_side() -> void:
	_is(_at(DriverState.Kind.TURN, 1.0, 1, 1.0).roll_rad, deg_to_rad(6.0), "right bend")
	_is(_at(DriverState.Kind.TURN, 1.0, -1, 1.0).roll_rad, deg_to_rad(-6.0), "left bend")
	_is(_at(DriverState.Kind.TURN, 1.0, 1, 0.5).roll_rad, deg_to_rad(3.0), "half eased in")
	_still(_at(DriverState.Kind.TURN, 1.0, 1, 0.0), "not eased in yet")


# A bump given shows 0.6 s: the nod is deepest, 8 degrees, half way.
func test_a_bump_nods_forward_and_back() -> void:
	_is(_at(DriverState.Kind.BUMP, 0.3).pitch_rad, deg_to_rad(8.0), "half way")
	_still(_at(DriverState.Kind.BUMP, 0.0), "the start")
	_still(_at(DriverState.Kind.BUMP, 0.6), "the end")


# Two swings of 0.4 s under one swell of 0.8 s: at 0.3 s, 6 * sin(3/8 pi) = 5.543 degrees to the left.
func test_a_driver_bumped_wobbles_from_side_to_side() -> void:
	_is(_at(DriverState.Kind.BUMPED, 0.3).roll_rad, deg_to_rad(-5.543), "the swing left")
	_is(_at(DriverState.Kind.BUMPED, 0.5).roll_rad, deg_to_rad(5.543), "the swing right")
	_still(_at(DriverState.Kind.BUMPED, 0.0), "the start")
	_still(_at(DriverState.Kind.BUMPED, 0.8), "the end")


# A gain shows 0.9 s: two bounces of 0.45 s, each 0.12 down.
func test_a_gain_bounces_twice_under_the_seat() -> void:
	_is(_at(DriverState.Kind.GAIN, 0.225).lift, -0.12, "first bounce")
	_is(_at(DriverState.Kind.GAIN, 0.675).lift, -0.12, "second bounce")
	for since_s: float in [0.0, 0.45, 0.9]:
		_still(_at(DriverState.Kind.GAIN, since_s), "gain at %.2f s" % since_s)


# The winner bounces every 0.6 s for as long as they are shown, 0.15 down.
func test_a_win_keeps_bouncing_under_the_seat() -> void:
	_still(_at(DriverState.Kind.WIN, 0.0), "the start")
	_is(_at(DriverState.Kind.WIN, 0.3).lift, -0.15, "first bounce")
	_is(_at(DriverState.Kind.WIN, 0.6).lift, 0.0, "back up")
	_is(_at(DriverState.Kind.WIN, 3.3).lift, -0.15, "sixth bounce")


# The reactions take over from each other at their furthest: a full lean, a nod and a wobble at their deepest, a win.
func test_no_change_of_reaction_jumps_and_each_returns_to_rest() -> void:
	var motion := Motion.new()
	var angle := 0.0
	var lift := 0.0
	var scenes: Array[Array] = [[DriverState.Kind.TURN, 18], [DriverState.Kind.BUMP, 18],
		[DriverState.Kind.BUMPED, 18], [DriverState.Kind.GAIN, 54], [DriverState.Kind.TURN, 18],
		[DriverState.Kind.WIN, 90], [DriverState.Kind.PLAIN, 30]]
	for scene in scenes:
		var kind: DriverState.Kind = scene[0]
		for picture: int in scene[1]:
			var was := Vector3(motion.roll_rad, motion.pitch_rad, motion.lift)
			motion.follow(_state(kind, picture * STEP_S, 1, 1.0), STEP_S)
			angle = maxf(angle, maxf(absf(motion.roll_rad - was.x), absf(motion.pitch_rad - was.y)))
			lift = maxf(lift, absf(motion.lift - was.z))
	check(angle <= ANGLE_STEP_RAD, "most turned in one picture: %.4f rad" % angle)
	check(lift <= LIFT_STEP, "most moved in one picture: %.4f" % lift)
	check(angle > 0.0 and lift > 0.0, "nothing moved: angle %.4f, lift %.4f" % [angle, lift])
	_still(motion, "plain for half a second")


func test_nothing_rises_over_the_seat() -> void:
	var lowest := 0.0
	var highest := -1.0
	for kind: DriverState.Kind in DriverState.Kind.values():
		for picture in 120:
			var lift := _at(kind, picture * STEP_S, 1, 1.0).lift
			lowest = minf(lowest, lift)
			highest = maxf(highest, lift)
	check(highest <= 0.0, "highest %.4f" % highest)
	check(lowest < 0.0, "nothing ever bounces")
