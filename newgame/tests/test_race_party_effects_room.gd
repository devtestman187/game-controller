## Each of the three draws of a race's small shapes has room for all that can be out at once. A reaction that is taken
## over shrinks away while the next one grows, so a car can show the stars of a knock and of a win together.
extends "res://tests/case.gd"

const PartyView := preload("res://scripts/race/race_party_view.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const Cars := preload("res://tests/test_race_cars_same.gd")

const STEP_S := 1.0 / 60.0
const SIZE := Vector2i(1920, 1080)
## A shape is all the way out, or gone, after 0.12 s: a little over 7 pictures.
const SETTLED := 10
const REACTIONS: Array[DriverState.Kind] = [DriverState.Kind.PLAIN, DriverState.Kind.GAIN, DriverState.Kind.BUMP,
	DriverState.Kind.BUMPED, DriverState.Kind.WIN]


func _view(seats: int) -> PartyView:
	var view := PartyView.new()
	await mount(view, SIZE)
	view.show_session(Cars._race(seats))
	return view


func _give(view: PartyView, id: String, kind: DriverState.Kind) -> void:
	var state: DriverState = view.reaction_of(id)
	state.kind = kind
	state.since_s = 0.0


func _drawn(view: PartyView, draw: String) -> int:
	var node := view.find_child(draw, true, false) as MultiMeshInstance3D
	return node.multimesh.visible_instance_count


func test_a_knocked_car_that_wins_while_another_is_knocked_shows_all_their_stars() -> void:
	var view := await _view(2)
	var ids: Array = view.cars.keys()
	_give(view, ids[0], DriverState.Kind.BUMPED)
	_give(view, ids[1], DriverState.Kind.BUMPED)
	for i in SETTLED:
		view.update(STEP_S)
	eq(_drawn(view, "Stars"), 6, "three knock stars on each of two cars")
	_give(view, ids[0], DriverState.Kind.WIN)
	view.update(STEP_S)
	# 3 shrinking and 5 growing on the winner, and the other car's 3.
	eq(_drawn(view, "Stars"), 11, "stars in the picture after the win")


## The most of each draw seen while all cars go from every reaction to every other.
func _most(view: PartyView) -> Dictionary[String, int]:
	var most: Dictionary[String, int] = {"Arrows": 0, "Stars": 0, "Puffs": 0}
	for from in REACTIONS:
		for to in REACTIONS:
			for kind: DriverState.Kind in [from, to]:
				for id: String in view.cars:
					_give(view, id, kind)
				for i in SETTLED:
					view.update(STEP_S)
					for draw: String in most:
						most[draw] = maxi(most[draw], _drawn(view, draw))
	return most


func test_every_change_of_reaction_on_all_cars_fits_the_draws() -> void:
	for seats: int in [1, 2, 4]:
		var view := await _view(seats)
		var cars := view.cars.size()
		var most := _most(view)
		# A car has 1 arrow, 3 knock and 5 winner's stars, and 3 puffs.
		eq(most["Arrows"], cars, "most arrows, %d cars" % cars)
		eq(most["Stars"], 8 * cars, "most stars, %d cars" % cars)
		eq(most["Puffs"], 3 * cars, "most puffs, %d cars" % cars)
		unmount()
