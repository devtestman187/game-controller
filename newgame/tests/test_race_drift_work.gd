## What the dirt and the drift do in a picture that changes nothing of theirs: no wheel is followed and nothing is
## written. The draws' counts are set to a number of the test's own, which stays there unless somebody writes.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Trail := preload("res://scripts/race/race_wheel_trail.gd")
const Steer := preload("res://scripts/rally/steer.gd")
## Cars of four animals, told by hand what they do.
const Same := preload("res://tests/test_race_thrown_same.gd")

const SIZE := Vector2i(1280, 720)
const STEP_S := 1.0 / 60.0
## A count nobody would write.
const MARKER := 3


class CountedTrail extends Trail:
	var asked := 0

	func lay(car: int, body: Node3D, on: bool, now: float, flat_up := INF) -> void:
		asked += 1
		super(car, body, on, now, flat_up)


func _view() -> View:
	var view := View.new()
	await mount(view, SIZE)
	view.show_session(Same.session())
	return view


func _pictures(view: View, count: int) -> void:
	for i in count:
		view._session.sim.time_s += STEP_S
		view.update(STEP_S)


# No way in from outside tells whether a wheel was followed, so the trail is put in by its field.
func _counted(pool: Trail.Pool) -> CountedTrail:
	return CountedTrail.new(pool, 4, 0.3, 0.6, 0.065)


func test_no_wheel_is_followed_while_all_only_drive() -> void:
	var view := await _view()
	var dirt := _counted(view._dirt._pools[2])
	var drift := _counted(view._drift._pools[0])
	view._dirt._trail = dirt
	view._drift._trail = drift
	_pictures(view, 30)
	eq([dirt.asked, drift.asked], [0, 0], "wheels followed in 30 pictures, dirt and drift")


# 10 pictures of one drifting car, and the one in which its mark ends.
func test_a_drifts_end_is_told_once() -> void:
	var view := await _view()
	var drift := _counted(view._drift._pools[0])
	view._drift._trail = drift
	view._session.sim.cars["p1"]._drift_dir = Steer.Kind.RIGHT
	_pictures(view, 10)
	eq(drift.asked, 10, "while it lasts")
	view._session.sim.cars["p1"]._drift_dir = Steer.Kind.NONE
	_pictures(view, 20)
	eq(drift.asked, 11, "20 pictures after it")


func test_the_flames_are_told_their_count_only_when_it_changes() -> void:
	var view := await _view()
	_pictures(view, 1)
	var flames := view._drift.flames
	flames.multimesh.visible_instance_count = MARKER
	_pictures(view, 5)
	eq(flames.multimesh.visible_instance_count, MARKER, "no boost: nothing written")
	view._session.sim.cars["p2"].boost_remaining = 1.0
	_pictures(view, 1)
	eq([flames.multimesh.visible_instance_count, flames.visible], [1, true], "a boost")
	flames.multimesh.visible_instance_count = MARKER
	_pictures(view, 5)
	eq(flames.multimesh.visible_instance_count, MARKER, "still one: its count is not written again")
	view._session.sim.cars["p2"].boost_remaining = 0.0
	_pictures(view, 1)
	eq([flames.multimesh.visible_instance_count, flames.visible], [0, false], "gone")
