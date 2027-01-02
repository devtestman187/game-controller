## The look of a drift and of a boost, from the car's state: marks and smoke from the first moment, blue sparks at
## level 1, orange stars and more of them at level 2, a toy flame while a boost lasts, nothing in the air. A car's
## drift and boost are set by hand and the race's clock is moved by hand, so that no rule drives anything.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const World := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Turns := preload("res://scripts/rally/rally_turns.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const STEP_S := 1.0 / 60.0
const SIZE := Vector2i(1920, 1080)
## The draws' places in pools().
const MARKS := 0
const SMOKE := 1
const BLUE := 2
const ORANGE := 3
const FLAMES := 4
## A drifting car's speed by hand, in tiles a second.
const TILES_PER_S := 1.4
## The road's dashes are at 0.06 and the start line at 0.09.
const DASHES_UP := 0.06
const START_UP := 0.09
## Behind the back axle, in the car's units.
const BACK_AXLE := 1.25
## The driver sits at 1.05 and the head's lower edge is above this.
const FACE_FROM_UNITS := 1.35


func _session(seats := 4) -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	var players: Array[RacePlayer] = []
	for i in seats:
		players.append(RacePlayer.new("p%d" % i, i))
	return RaceSession.new(options, 1, players)


func _view() -> View:
	var view := View.new()
	await mount(view, SIZE)
	view.show_session(_session())
	return view


# Pictures a step apart, with the cars in `drifting` holding a drift that is `drift_s` old, driving on.
func _pictures(view: View, count: int, drifting: Array[String] = [], drift_s := 0.1) -> void:
	var session := view._session
	for i in count:
		session.sim.time_s += STEP_S
		for id: String in session.sim.cars:
			_tell(session.sim.cars[id], drifting.has(id), drift_s)
		view.update(STEP_S)


func _tell(car: RallyCar, on: bool, drift_s: float) -> void:
	car._drift_dir = Steer.Kind.RIGHT if on else Steer.Kind.NONE
	car._drift_s = drift_s if on else 0.0
	if on:
		car.x += cos(car.heading) * TILES_PER_S * STEP_S
		car.y += sin(car.heading) * TILES_PER_S * STEP_S


func _out(many: MultiMeshInstance3D) -> int:
	return many.multimesh.visible_instance_count if many.visible else 0


# Marks, smoke, blue sparks, orange stars, flames.
func _counts(view: View) -> Array[int]:
	var out: Array[int] = []
	for many: MultiMeshInstance3D in view._drift.pools():
		out.append(_out(many))
	return out


func _draw(owner: View, which: int) -> MultiMeshInstance3D:
	return owner._drift.pools()[which]


## Read from the buffer, which is what is drawn: three rows of four, and four more for a color.
func _place(many: MultiMeshInstance3D, index: int) -> Transform3D:
	var buffer := many.multimesh.buffer
	var from := index * (16 if many.multimesh.use_colors else 12)
	var basis := Basis()
	var origin := Vector3.ZERO
	for row in 3:
		basis.x[row] = buffer[from + row * 4]
		basis.y[row] = buffer[from + row * 4 + 1]
		basis.z[row] = buffer[from + row * 4 + 2]
		origin[row] = buffer[from + row * 4 + 3]
	return Transform3D(basis, origin)


func test_a_car_that_only_drives_shows_nothing() -> void:
	var view := await _view()
	_pictures(view, 30)
	eq(_counts(view), [0, 0, 0, 0, 0] as Array[int], "marks, smoke, blue, orange, flames")


func test_a_new_drift_leaves_two_marks_and_smoke_behind_the_back_wheels() -> void:
	var view := await _view()
	_pictures(view, 30, ["p0"], 0.1)
	var counts := _counts(view)
	# Half a second at 4.48 units a second is 2.2 units of mark for each wheel.
	check(counts[0] >= 4 and counts[1] >= 3, "marks and smoke: %s" % str(counts))
	eq([counts[2], counts[3], counts[4]], [0, 0, 0], "no sparks before level 1, no flame")
	var back := view.cars["p0"].global_transform.affine_inverse()
	for k in _out(_draw(view, SMOKE)):
		var at := back * _place(_draw(view, SMOKE), k).origin
		# The nose stands 25 degrees into the turn, so 2.2 units of trail lie up to 1 unit beside the wheel at 0.97.
		check(at.z > BACK_AXLE - 0.3 and at.z < BACK_AXLE + 3.0 and absf(at.x) < 3.0, "smoke at %s" % at)
	for k in _out(_draw(view, MARKS)):
		var up := _place(_draw(view, MARKS), k).origin.y
		check(up > DASHES_UP and up < START_UP, "a mark at height %s" % up)


func test_level_1_has_blue_sparks_and_level_2_more_orange_ones_of_another_shape() -> void:
	var one := await _view()
	_pictures(one, 40, ["p0"], 0.5)
	var at_one := _counts(one)
	check(at_one[2] >= 4, "blue at level 1: %s" % str(at_one))
	eq(at_one[3], 0, "orange at level 1")
	var two := await _view()
	_pictures(two, 40, ["p0"], 1.5)
	var at_two := _counts(two)
	eq(at_two[2], 0, "blue at level 2")
	check(at_two[3] >= at_one[2] * 3 / 2, "orange %d against blue %d" % [at_two[3], at_one[2]])
	check(_draw(two, ORANGE).multimesh.mesh != _draw(one, BLUE).multimesh.mesh, "one shape for both levels")


func test_the_marks_stay_2_s_and_are_gone_after_2_5_s() -> void:
	var view := await _view()
	_pictures(view, 30, ["p0"])
	check(_counts(view)[0] > 0, "no marks to fade")
	_pictures(view, 90)
	check(_counts(view)[0] > 0, "gone 1.5 s after the drift")
	# The youngest is now 2.5 s old, and more.
	_pictures(view, 65)
	eq(_counts(view), [0, 0, 0, 0, 0] as Array[int], "2.6 s after the drift")


func test_no_marks_on_the_gravel_or_on_a_ramp() -> void:
	var gravel := await _view()
	var car: RallyCar = gravel._session.sim.cars["p0"]
	car.edges.grass_side = 1.0
	_pictures(gravel, 20, ["p0"])
	eq(_counts(gravel)[0], 0, "marks on the gravel")
	var ramped := await _view()
	var track := ramped._session.sim.track
	var ramp := track.ramps[0]
	var from: RallyVec = track.point_beside(ramp.lip_progress - 0.8, ramp.side * track.road_width / 4.0)
	var along := track.tangent_at(ramp.lip_progress - 0.8)
	car = ramped._session.sim.cars["p0"]
	car.x = from.x
	car.y = from.y
	car.heading = atan2(along.y, along.x)
	_pictures(ramped, 12, ["p0"])
	check(ramped.cars["p0"].global_position.y > 0.05, "the car is not up the ramp")
	eq(_counts(ramped)[0], 0, "marks on the ramp")


func test_a_boost_shows_a_flame_behind_the_car_for_as_long_as_it_lasts() -> void:
	var view := await _view()
	var car: RallyCar = view._session.sim.cars["p0"]
	car.boost_remaining = 0.6
	_pictures(view, 2)
	eq(_counts(view)[4], 1, "flames")
	var at := view.cars["p0"].global_transform.affine_inverse() * _place(_draw(view, FLAMES), 0).origin
	check(at.z > BACK_AXLE and absf(at.x) < 0.1 and at.y < FACE_FROM_UNITS, "the flame at %s" % at)
	car.boost_remaining = 0.0
	_pictures(view, 1)
	eq(_counts(view)[4], 0, "flames after the boost")


func test_a_car_in_the_air_shows_nothing() -> void:
	var view := await _view()
	var car: RallyCar = view._session.sim.cars["p0"]
	car._jump_length = 2.0
	car._jump_left = 1.0
	car.boost_remaining = 1.0
	_pictures(view, 30, ["p0"], 1.5)
	eq(_counts(view), [0, 0, 0, 0, 0] as Array[int], "in the air")


func test_no_smoke_or_spark_reaches_the_drivers_face() -> void:
	for drift_s: float in [0.5, 1.5]:
		var view := await _view()
		_pictures(view, 60, ["p0"], drift_s)
		var body := view.cars["p0"].global_transform
		var size := body.basis.get_scale().x
		var seen := 0
		for many: MultiMeshInstance3D in [_draw(view, SMOKE), _draw(view, BLUE), _draw(view, ORANGE)]:
			# These shapes turn only about the upright, so their top stays the mesh's top.
			var up := many.multimesh.mesh.get_aabb().end.y
			for k in _out(many):
				var place := _place(many, k)
				var top := (body.affine_inverse() * place.origin).y + up * place.basis.y.length() / size
				check(top < FACE_FROM_UNITS, "%s reaches %s" % [many.name, top])
				seen += 1
		check(seen > 0, "nothing to measure at %s" % drift_s)


func test_a_pause_freezes_it_and_a_new_race_starts_clean() -> void:
	var view := await _view()
	view._session.sim.cars["p1"].boost_remaining = 1.0
	_pictures(view, 30, ["p0"], 0.5)
	var counts := _counts(view)
	check(counts[0] > 0 and counts[1] > 0 and counts[2] > 0 and counts[4] == 1, "out: %s" % str(counts))
	var before: Array[PackedFloat32Array] = []
	for many: MultiMeshInstance3D in view._drift.pools():
		before.append(many.multimesh.buffer)
	# The race stands: the pictures go on and its clock does not.
	for i in 300:
		view.update(STEP_S)
	eq(_counts(view), counts, "out after 5 s of pause")
	for i in before.size():
		check(view._drift.pools()[i].multimesh.buffer == before[i], "%s moved in a pause" % view._drift.pools()[i].name)
	view.show_session(_session())
	eq(_counts(view), [0, 0, 0, 0, 0] as Array[int], "in a new race")


func test_the_pay_of_the_new_drift_shows_the_flame() -> void:
	var view := await _view()
	var car: RallyCar = view._session.sim.cars["p0"]
	car.use_new_drift(Turns.of(view._session.sim.track))
	car.new_drift._pay = 1.25
	car.new_drift._pay_left_s = 0.6
	_pictures(view, 2)
	eq(_counts(view)[FLAMES], 1, "flames")


func test_it_takes_five_draws_and_makes_no_node_while_racing() -> void:
	var view := await _view()
	eq(view._drift.pools().size(), 5, "draws")
	var before := view.find_children("*", "", true, false).size()
	_pictures(view, 120, ["p0", "p1", "p2", "p3"], 1.5)
	check(_counts(view)[3] > 0, "nothing drawn, so nothing was tried")
	eq(view.find_children("*", "", true, false).size(), before, "nodes")


func test_the_race_for_one_shows_it_and_the_count_draws_its_shapes_first() -> void:
	var world := World.new()
	await mount(world, SIZE)
	var options := Options.new()
	options.track_id = "loop_b"
	var session := RaceSession.new(options, 1)
	world.update(session)
	var meshes: Array[Mesh] = []
	for many: MultiMeshInstance3D in world._drift.pools():
		meshes.append(many.multimesh.mesh)
	var warm := 0
	for node: Node in world.find_children("*", "MultiMeshInstance3D", true, false):
		var many := node as MultiMeshInstance3D
		warm += int(not world._drift.pools().has(many) and meshes.has(many.multimesh.mesh))
	eq(warm, 5, "shapes drawn in the count")
	var car: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
	car.boost_remaining = 0.6
	for i in 30:
		session.sim.time_s += STEP_S
		_tell(car, true, 0.5)
		world.update(session, STEP_S)
	for i in 5:
		check(_out(world._drift.pools()[i]) > 0 or i == 3, "draw %d is empty" % i)
