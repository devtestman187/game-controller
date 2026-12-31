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
const Leaves := preload("res://scripts/race/race_leaves.gd")
const Pool := preload("res://scripts/race/race_dirt_pool.gd")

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
	# A car three times as fast as the grass allows overfills the marks' pool too. Every 100 pictures the cars are put
	# back where they started (too far a jump to leave a mark): at the screen's edge their pictures would be held still.
	var starts: Dictionary[String, Vector2] = {}
	for id: String in view._session.sim.cars:
		starts[id] = Vector2(view._session.sim.cars[id].x, view._session.sim.cars[id].y)
	for i in 600:
		if i % 100 == 0:
			for id: String in starts:
				view._session.sim.cars[id].x = starts[id].x
				view._session.sim.cars[id].y = starts[id].y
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


## The pool as it worked before it kept to the live run: every place is visited and worked out in every picture. A copy
## of that code, so that the picture of today's pool is held against it.
class OldPool extends RefCounted:
	var _kind: Pool.Kind
	var _born := PackedFloat64Array()
	var _from := PackedVector3Array()
	var _way := PackedVector3Array()
	var _shape: Array[Basis] = []
	var _next := 0

	func _init(kind: Pool.Kind, room: int) -> void:
		_kind = kind
		_born.resize(room)
		_from.resize(room)
		_way.resize(room)
		_shape.resize(room)
		clear()

	func clear() -> void:
		_born.fill(-INF)
		_next = 0

	func add(at: Vector3, way: Vector3, shape: Basis, born_s: float) -> void:
		_born[_next] = born_s
		_from[_next] = at
		_way[_next] = way
		_shape[_next] = shape
		_next = (_next + 1) % _born.size()

	func rows(now_s: float) -> Array[PackedFloat32Array]:
		var out: Array[PackedFloat32Array] = []
		for i in _born.size():
			var age := now_s - _born[i]
			if age >= 0.0 and age < _kind.life_s:
				out.append(_row(i, age))
		return out

	func _row(i: int, age: float) -> PackedFloat32Array:
		var share := age / _kind.life_s
		var left := 1.0 if share <= _kind.goes_from else (1.0 - share) / (1.0 - _kind.goes_from)
		var size := lerpf(_kind.grow.x, _kind.grow.y, share) * (left if _kind.shrinks else 1.0)
		var at := _from[i] + _way[i] * age + Vector3.DOWN * (_kind.gravity * age * age / 2.0)
		at.y = maxf(at.y, _kind.floor_up)
		var shape := _shape[i]
		if _kind.flutter_rad_per_s != 0.0:
			shape = Basis(shape.x.normalized(), _kind.flutter_rad_per_s * age) * shape
		var out := PackedFloat32Array()
		out.resize(NUMBERS)
		for row in 3:
			out[row * 4] = shape.x[row] * size
			out[row * 4 + 1] = shape.y[row] * size
			out[row * 4 + 2] = shape.z[row] * size
			out[row * 4 + 3] = at[row]
		out[12] = 1.0
		out[13] = 1.0
		out[14] = 1.0
		out[15] = _kind.alpha * (1.0 if _kind.shrinks else left)
		return out


func _pool(kind: Pool.Kind, room: int) -> Pool:
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = MultiMesh.new()
	drawn.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	return Pool.new(drawn, kind, room)


# What can be seen: the drawn places that have a size, in the order they are drawn.
func _seen(many: MultiMeshInstance3D) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	var buffer := many.multimesh.buffer
	var nothing := PackedFloat32Array()
	nothing.resize(NUMBERS)
	for i in _out(many):
		var row := buffer.slice(i * NUMBERS, (i + 1) * NUMBERS)
		if row != nothing:
			out.append(row)
	return out


# The same bits and the same draws to both. Times are in steps of 0.05 s: a full ring that is overwritten (to 2 s), a
# thinner stream (to 5 s), nothing new while all of it ends (to 9 s), then a new race, a pause and a time long after.
# Returns the first step that differs, or -1.
func _first_difference(kind: Pool.Kind, marks: bool, most: PackedInt32Array) -> int:
	var room := 16
	var now_pool := _pool(kind, room)
	var old := OldPool.new(kind, room)
	var wrong := -1
	for step in 260:
		if step == 180:
			now_pool.clear()
			old.clear()
		# The new race's clock starts again.
		var t := (step if step < 180 else step - 180) * 0.05
		var adding := step < 40 or (step < 100 and step % 4 == 0) or (step >= 180 and step < 200)
		if adding:
			# Dirt of several cars in one picture is not born in order; a wheel mark is born at the picture's time.
			var born := t if marks else t - (step % 3) * 0.03
			var way := Vector3.ZERO if marks else Vector3(0.3, 2.0, -0.7) * (1.0 + step % 5)
			var shape := Basis(Vector3.UP, step * 0.7).scaled(Vector3.ONE * (0.3 + 0.01 * step))
			var at := Vector3(step * 0.1, 0.5, -step * 0.2)
			now_pool.add(at, way, shape, born)
			old.add(at, way, shape, born)
		# A pause: the same time again and again.
		if step >= 200 and step < 220:
			t = 1.0
		if step >= 250:
			t = 60.0
		now_pool.draw(t)
		var want := old.rows(t)
		most.append(want.size())
		if _seen(now_pool.many) != want and wrong < 0:
			wrong = step
	now_pool.many.free()
	return wrong


func test_the_picture_is_the_one_the_old_working_drew() -> void:
	var kinds: Array[Pool.Kind] = [Dirt._clod_kind(), Dirt._dust_kind(), Dirt._mark_kind(), Leaves._kind()]
	for kind in kinds:
		var seen := PackedInt32Array()
		var wrong := _first_difference(kind, kind.node_name == "WheelMarks", seen)
		eq(wrong, -1, "%s: the first step that differs" % kind.node_name)
		check(seen.count(0) > 0 and Array(seen).max() >= 5,
			"%s: the schedule showed at most %d" % [kind.node_name, Array(seen).max()])


func test_draw_visits_only_the_live_run() -> void:
	var pool := _pool(Dirt._clod_kind(), 8)
	for i in 3:
		pool.add(Vector3(i, 1.0, 0.0), Vector3.ZERO, Basis.IDENTITY, 0.0)
	pool.draw(0.1)
	eq(_seen(pool.many).size(), 3, "three out")
	# A place outside the run is given a living bit behind the pool's back: a draw that looks there shows it.
	pool._born[6] = 0.1
	pool.draw(0.15)
	eq(_seen(pool.many).size(), 3, "a place past the newest is not visited")
	# A clod lives 0.5 s, so the three are gone and only the new one is out.
	pool.add(Vector3.ONE, Vector3.ZERO, Basis.IDENTITY, 0.6)
	pool.draw(0.65)
	eq(_seen(pool.many).size(), 1, "one out")
	pool._born[0] = 0.65
	pool.draw(0.7)
	eq(_seen(pool.many).size(), 1, "a place before the oldest is not visited")
	pool.many.free()


func test_a_marks_place_and_shape_are_written_once() -> void:
	var pool := _pool(Dirt._mark_kind(), 8)
	pool.add(Vector3(2.0, 0.03, 4.0), Vector3.ZERO, Basis.IDENTITY, 0.0)
	pool.draw(0.0)
	# The place's x, marked behind the pool's back: working it out again would put 2 there.
	pool._buffer[3] = 999.0
	pool.draw(0.5)
	pool.draw(2.0)
	eq(pool.many.multimesh.buffer[3], 999.0, "the place after two more pictures")
	# 2 s of 3 is 2/3 of the life; it fades from 1/2, so 2/3 of the fading is left of the alpha 0.7.
	check(absf(pool.many.multimesh.buffer[15] - 0.7 * 2.0 / 3.0) < 0.001,
		"alpha %s" % pool.many.multimesh.buffer[15])
	pool.many.free()


func test_a_mark_is_uploaded_only_while_it_fades() -> void:
	var pool := _pool(Dirt._mark_kind(), 8)
	pool.add(Vector3(2.0, 0.03, 4.0), Vector3.ZERO, Basis.IDENTITY, 0.0)
	pool.draw(0.0)
	var other := PackedFloat32Array()
	other.resize(8 * NUMBERS)
	other.fill(5.0)
	pool.many.multimesh.buffer = other
	pool.draw(0.5)
	pool.draw(1.4)
	check(pool.many.multimesh.buffer == other, "uploaded before the mark fades at 1.5 s")
	pool.draw(1.6)
	check(pool.many.multimesh.buffer != other, "not uploaded while fading")
	pool.many.free()


func test_a_pool_with_nothing_changed_leaves_the_multimesh_alone() -> void:
	var pool := _pool(Dirt._clod_kind(), 8)
	# Never used: what is set from outside stays.
	pool.many.visible = true
	pool.many.multimesh.visible_instance_count = 3
	pool.draw(1.0)
	eq(pool.many.multimesh.visible_instance_count, 3, "an empty pool")
	check(pool.many.visible, "an empty pool hid its node again")
	pool.add(Vector3.ONE, Vector3.UP, Basis.IDENTITY, 1.0)
	pool.draw(1.1)
	var other := PackedFloat32Array()
	other.resize(8 * NUMBERS)
	other.fill(5.0)
	pool.many.multimesh.buffer = other
	pool.draw(1.1)
	check(pool.many.multimesh.buffer == other, "uploaded again at the same time")
	pool.draw(1.2)
	check(pool.many.multimesh.buffer != other, "a clod that moved was not uploaded")
	pool.many.free()
