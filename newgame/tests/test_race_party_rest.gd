## A driver who shows nothing new is left as they are: not dressed, not turned and no shapes worked out. A sentinel put
## where the picture would write shows whether it wrote. A new reaction after a rest is worn at once.
extends "res://tests/case.gd"

const PartyView := preload("res://scripts/race/race_party_view.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const Cars := preload("res://tests/test_race_cars_same.gd")

const STEP_S := 1.0 / 60.0
const SIZE := Vector2i(1920, 1080)
## A place no driver sits at.
const ELSEWHERE := Vector3(0, 9, 0)


# Still in the countdown, so that every driver is plain and at rest.
func _view() -> PartyView:
	var view := PartyView.new()
	await mount(view, SIZE)
	view.show_session(Cars._race(4))
	for i in 3:
		view.update(STEP_S)
	return view


func _driver(view: PartyView) -> MeshInstance3D:
	return view.cars["p0"].get_node("Driver") as MeshInstance3D


func test_a_driver_at_rest_is_not_turned_again() -> void:
	var view := await _view()
	_driver(view).position = ELSEWHERE
	view.update(STEP_S)
	eq(_driver(view).position, ELSEWHERE, "where the driver was left")


func test_a_driver_in_the_same_pose_is_not_dressed_again() -> void:
	var view := await _view()
	var other := ArrayMesh.new()
	_driver(view).mesh = other
	view.update(STEP_S)
	check(_driver(view).mesh == other, "the driver was dressed again")


func test_no_shape_is_worked_out_for_a_driver_who_shows_nothing() -> void:
	var view := await _view()
	view._effects._ages.fill(123.0)
	view.update(STEP_S)
	eq(view._effects._ages[0], 123.0, "a shape's age with nothing out")


func test_a_reaction_after_a_rest_is_worn_and_moves_at_once() -> void:
	var view := await _view()
	var plain := _driver(view).mesh
	var seat := _driver(view).position
	var state: DriverState = view._poses.of("p0")
	state.kind = DriverState.Kind.GAIN
	state.since_s = 0.0
	for i in 6:
		view.update(STEP_S)
	check(_driver(view).mesh != plain, "still in the plain pose")
	# A gain bounces down from the seat.
	check(_driver(view).position.y < seat.y - 0.01, "%.3f is not under the seat" % _driver(view).position.y)
	eq(view._effects.arrows.multimesh.visible_instance_count, 1, "arrows out")
	for i in 120:
		view.update(STEP_S)
	check(_driver(view).mesh == plain, "not plain again")
	eq(_driver(view).position, seat, "not back on the seat")
	eq(view._effects.arrows.multimesh.visible_instance_count, 0, "arrows left")
