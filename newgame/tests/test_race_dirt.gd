## The dirt of a car that is slow from grass: clods and dust from the back wheels and marks that fade, on the big screen
## and in the race for one. Fixed pools, frozen by a pause, clear in a new race. A car is told it is on grass by hand
## and the race's clock is moved by hand, so that no rule drives anything.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const World := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Dirt := preload("res://scripts/race/race_dirt.gd")

const STEP_S := 1.0 / 60.0
const SIZE := Vector2i(1920, 1080)
## A transform's twelve numbers and a color's four.
const NUMBERS := 16
## Where the back wheels are behind a car's middle, in the car's units (the speed scene's model).
const BACK_AXLE := 1.25
## The grass share of the cruise speed by hand: 0.62 x 1.4 tiles a second.
const GRASS_TILES_PER_S := 0.868
## The top of the road: marks lie under it, so none shows on the road.
const ROAD_UP := 0.04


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


# One picture a step later, with `slow` cars on the grass, each driving on at the grass's speed if `moving`.
func _pictures(view: View, count: int, slow: Array[String] = [], moving := false) -> void:
	var session := view._session
	for i in count:
		session.sim.time_s += STEP_S
		for id: String in session.sim.cars:
			_tell(session.sim.cars[id], slow.has(id), moving)
		view.update(STEP_S)


func _tell(car: RallyCar, on: bool, moving: bool) -> void:
	car.edges.grass_side = 1.0 if on else 0.0
	car.edges._grass_left_s = 0.2 if on else 0.0
	if on and moving:
		car.x += cos(car.heading) * GRASS_TILES_PER_S * STEP_S
		car.y += sin(car.heading) * GRASS_TILES_PER_S * STEP_S


func _draws(dirt: Dirt) -> Array[MultiMeshInstance3D]:
	return [dirt.clods, dirt.dust, dirt.marks]


func _out(many: MultiMeshInstance3D) -> int:
	return many.multimesh.visible_instance_count if many.visible else 0


func _counts(dirt: Dirt) -> Vector3i:
	return Vector3i(_out(dirt.clods), _out(dirt.dust), _out(dirt.marks))


func _origin(many: MultiMeshInstance3D, index: int) -> Vector3:
	var buffer := many.multimesh.buffer
	var from := index * NUMBERS
	return Vector3(buffer[from + 3], buffer[from + 7], buffer[from + 11])


func _strongest_mark(dirt: Dirt) -> float:
	var out := 0.0
	for i in _out(dirt.marks):
		out = maxf(out, dirt.marks.multimesh.buffer[i * NUMBERS + 15])
	return out


func _nodes(at: Node) -> int:
	var out := 1
	for child in at.get_children():
		out += _nodes(child)
	return out


func test_there_is_no_dirt_on_the_road() -> void:
	var view := await _view()
	_pictures(view, 60)
	eq(_counts(view._dirt), Vector3i.ZERO, "clods, dust, marks on the road")
	for many in _draws(view._dirt):
		check(not many.visible, "%s drawn on the road" % many.name)


func test_each_car_throws_clods_and_dust_from_behind_its_back_wheels() -> void:
	var view := await _view()
	for i in 4:
		var id := "p%d" % i
		view.show_session(_session())
		_pictures(view, 30, [id])
		var back := view.cars[id].transform.affine_inverse()
		for many: MultiMeshInstance3D in [view._dirt.clods, view._dirt.dust]:
			check(_out(many) >= 4, "%s: %d %s after half a second" % [id, _out(many), many.name])
			for k in _out(many):
				var at := back * _origin(many, k)
				check(at.z > BACK_AXLE - 0.3 and at.z < BACK_AXLE + 3.0 and absf(at.x) < 2.5,
					"%s: a bit of %s at %s from its car" % [id, many.name, at])


func test_a_car_in_the_air_throws_nothing() -> void:
	var view := await _view()
	var car: RallyCar = view._session.sim.cars["p0"]
	car._jump_length = 2.0
	car._jump_left = 1.0
	_pictures(view, 30, ["p0"])
	eq(_counts(view._dirt), Vector3i.ZERO, "clods, dust, marks from a car in the air")


func test_the_dirt_ends_when_the_car_is_no_longer_slow() -> void:
	var view := await _view()
	_pictures(view, 30, ["p0"], true)
	check(_out(view._dirt.clods) > 0 and _out(view._dirt.marks) > 0, "nothing to end")
	_pictures(view, 60)
	eq(_out(view._dirt.clods), 0, "clods a second later")
	eq(_out(view._dirt.dust), 0, "dust a second later")


func test_the_marks_lie_on_the_grass_and_fade_in_about_3_s() -> void:
	var view := await _view()
	_pictures(view, 30, ["p0"], true)
	var marks := view._dirt.marks
	# Half a second at 0.868 x 3.2 units a second is 1.4 units for each of two wheels.
	check(_out(marks) >= 2, "%d marks after half a second of driving" % _out(marks))
	for k in _out(marks):
		var up := _origin(marks, k).y
		check(up > 0.018 and up < ROAD_UP, "a mark at height %s" % up)
	var fresh := _strongest_mark(view._dirt)
	_pictures(view, 120)
	var later := _strongest_mark(view._dirt)
	check(_out(marks) > 0 and later > 0.0 and later < fresh, "after 2 s: %d marks, %s then %s" % [_out(marks), fresh, later])
	_pictures(view, 75)
	eq(_out(marks), 0, "marks 3.25 s after the grass")
	for many in _draws(view._dirt):
		check(not many.visible, "%s still drawn" % many.name)


func test_no_node_is_made_while_racing() -> void:
	var view := await _view()
	var before := _nodes(view)
	_pictures(view, 120, ["p0", "p1", "p2", "p3"], true)
	check(_out(view._dirt.clods) > 0, "no dirt, so nothing was tried")
	eq(_nodes(view), before, "nodes")


func test_a_pause_freezes_the_dirt() -> void:
	var view := await _view()
	_pictures(view, 30, ["p0"], true)
	var counts := _counts(view._dirt)
	check(counts.x > 0 and counts.y > 0 and counts.z > 0, "nothing out to freeze: %s" % counts)
	var before: Array[PackedFloat32Array] = []
	for many in _draws(view._dirt):
		before.append(many.multimesh.buffer)
	# The race stands: the pictures go on and its clock does not.
	for i in 300:
		view.update(STEP_S)
	eq(_counts(view._dirt), counts, "out after 5 s of pause")
	for i in 3:
		check(_draws(view._dirt)[i].multimesh.buffer == before[i], "%s moved in a pause" % _draws(view._dirt)[i].name)


func test_a_full_pool_does_not_grow() -> void:
	var view := await _view()
	var room := PackedInt32Array()
	for many in _draws(view._dirt):
		room.append(many.multimesh.instance_count)
	# A car three times as fast as the grass allows overfills the marks' pool too.
	for i in 600:
		for car: RallyCar in view._session.sim.cars.values():
			_tell(car, true, true)
			_tell(car, true, true)
		_pictures(view, 1, ["p0", "p1", "p2", "p3"], true)
	for i in 3:
		var many := _draws(view._dirt)[i]
		eq(many.multimesh.instance_count, room[i], "%s pool" % many.name)
		check(_out(many) > 0 and _out(many) <= room[i], "%s: %d out of %d" % [many.name, _out(many), room[i]])


func test_the_dirt_is_brown_never_white() -> void:
	var view := await _view()
	for many in _draws(view._dirt):
		var colors: PackedColorArray = many.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		check(colors.size() > 0, "%s has no colors" % many.name)
		for c in colors:
			check(c.r > c.g and c.g > c.b and c.r < 0.85, "%s has the color %s" % [many.name, c.to_html()])


func test_a_new_race_starts_clean() -> void:
	var view := await _view()
	_pictures(view, 30, ["p0"], true)
	check(_counts(view._dirt) != Vector3i.ZERO, "nothing out to clear")
	view.show_session(_session())
	eq(_counts(view._dirt), Vector3i.ZERO, "at once")
	_pictures(view, 1)
	eq(_counts(view._dirt), Vector3i.ZERO, "a picture later")


func test_the_dirt_starts_where_this_picture_has_the_car_not_the_last() -> void:
	var world := World.new()
	await mount(world, SIZE)
	var options := Options.new()
	options.track_id = "loop_b"
	var session := RaceSession.new(options, 1)
	world.update(session)
	var car: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
	_tell(car, true, false)
	session.sim.time_s += 0.1
	world.update(session, STEP_S)
	# 3 tiles are 9.6 units: what is thrown from the last picture's place is farther than 4 from this one.
	car.x += 3.0
	session.sim.time_s += 0.1
	world.update(session, STEP_S)
	var body := world.cars[RaceSession.PLAYER_ID].position
	var nearest := INF
	for k in _out(world._dirt.clods):
		nearest = minf(nearest, _origin(world._dirt.clods, k).distance_to(body))
	check(nearest < 4.0, "the nearest clod is %s from the car" % nearest)


func test_the_race_for_one_has_the_dirt_too_and_a_restart_clears_it() -> void:
	var world := World.new()
	await mount(world, SIZE)
	var options := Options.new()
	options.track_id = "loop_b"
	var session := RaceSession.new(options, 1)
	world.update(session)
	for i in 30:
		session.sim.time_s += STEP_S
		_tell(session.sim.cars[RaceSession.PLAYER_ID], true, true)
		world.update(session, STEP_S)
	var counts := _counts(world._dirt)
	check(counts.x > 0 and counts.y > 0 and counts.z > 0, "clods, dust, marks: %s" % counts)
	world.update(RaceSession.new(options, 1))
	eq(_counts(world._dirt), Vector3i.ZERO, "after a restart")
