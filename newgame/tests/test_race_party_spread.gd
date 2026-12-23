## Cars that bunch on the big screen are drawn a little apart, so that each player finds theirs: every head clear of
## every other, smoothly, and no further from the rules' place than the road is wide.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Map := preload("res://scripts/race/race_map.gd")

const SCREENS: Array[Vector2i] = [Vector2i(956, 440), Vector2i(1920, 1080)]
## Heads' middles are at least this share of a head's width apart on the screen.
const APART := 0.8
## The head is a ball in the driver's mesh: its middle over the neck and its half height, in the driver's units.
const HEAD_MIDDLE := Vector3(0, 1.25, 0)
const HEAD_HALF := 0.95
## The most a picture may move aside from one frame to the next, and the most it may be aside at all, in units. A road
## is under 7 units wide and a head about 3.
const STEP_LIMIT := 0.25
const ASIDE_LIMIT := 4.0
## Frames enough for any picture to have settled.
const SETTLE := 120


func _session(count: int) -> RaceSession:
	var players: Array[RacePlayer] = []
	for color in count:
		players.append(RacePlayer.new("s%d" % color, color))
	return RaceSession.new(Options.new(), 1, players)


func _view(session: RaceSession, size: Vector2i) -> View:
	var view := View.new()
	await mount(view, size)
	view.show_session(session)
	return view


func _put(session: RaceSession, id: String, progress: float) -> void:
	var p := session.sim.track.point_beside(progress, 0.0)
	var t := session.sim.track.tangent_at(progress)
	var car: RallyCar = session.sim.cars[id]
	car.x = p.x
	car.y = p.y
	car.heading = atan2(t.y, t.x)


# How far the car's picture stands from the rules' place, on the ground.
func _aside(view: View, session: RaceSession, id: String) -> Vector2:
	var car: RallyCar = session.sim.cars[id]
	var at := view.cars[id].position
	var has := Map.to_world(session.sim.track, car.x, car.y)
	return Vector2(at.x - has.x, at.z - has.z)


# The distance between two heads' middles on the screen, in widths of the first head.
func _heads_apart(view: View, a: String, b: String) -> float:
	var at: Array[Vector2] = []
	var width := 0.0
	for id: String in [a, b]:
		var whole := (view.cars[id].get_node("Driver") as Node3D).global_transform
		var middle := whole * HEAD_MIDDLE
		var half := view.camera.global_basis.y * HEAD_HALF * whole.basis.get_scale().y
		at.append(view.camera.unproject_position(middle))
		if width == 0.0:
			width = view.camera.unproject_position(middle + half).distance_to(
				view.camera.unproject_position(middle - half))
	return at[0].distance_to(at[1]) / width


func _closest(view: View) -> float:
	var least := INF
	var ids: Array[String] = view.cars.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			least = minf(least, _heads_apart(view, ids[i], ids[j]))
	return least


func test_every_head_is_clear_of_the_others_on_the_start_grid_from_the_first_picture() -> void:
	for size in SCREENS:
		for count: int in [2, 3, 4]:
			var view := await _view(_session(count), size)
			var least := _closest(view)
			check(least >= APART, "%s, %d cars on the grid: heads %.2f widths apart, want %.2f" % [size, count, least,
				APART])
			unmount()


func test_four_cars_at_one_point_show_four_heads() -> void:
	for size in SCREENS:
		var session := _session(4)
		var view := await _view(session, size)
		for spot: float in [0.0, 5.0, 9.0, 14.0, 18.0, 23.0, 27.0]:
			for i in 4:
				_put(session, "s%d" % i, spot)
			for frame in SETTLE:
				view.update()
			var least := _closest(view)
			check(least >= APART, "%s at %.0f: heads %.2f widths apart, want %.2f" % [size, spot, least, APART])
			for i in 4:
				var far := _aside(view, session, "s%d" % i).length()
				check(far <= ASIDE_LIMIT, "%s at %.0f: s%d drawn %.1f units aside" % [size, spot, i, far])
		unmount()


func test_cars_far_apart_are_drawn_where_the_rules_have_them() -> void:
	var session := _session(4)
	var view := await _view(session, SCREENS[0])
	for i in 4:
		_put(session, "s%d" % i, 9.0 * i)
	for frame in SETTLE:
		view.update()
	for i in 4:
		var far := _aside(view, session, "s%d" % i).length()
		check(far < 0.001, "s%d is drawn %.3f units aside with no car near" % [i, far])


# Where every part of every car's picture stands from its own body: the shadow, and with `wheeled` the four wheels and
# the key.
func _parts(view: View, ids: Array[String], wheeled: bool) -> Dictionary[String, Vector3]:
	var wheels := (view.find_child("Wheels", true, false) as MultiMeshInstance3D).multimesh
	var keys := (view.find_child("Keys", true, false) as MultiMeshInstance3D).multimesh
	var out: Dictionary[String, Vector3] = {}
	for i in ids.size():
		var body := view.cars[ids[i]].position
		out[ids[i] + " shadow"] = (view.find_child(ids[i] + "Shadow", true, false) as Node3D).position - body
		if wheeled:
			out[ids[i] + " key"] = keys.get_instance_transform(i).origin - body
			for w in 4:
				out[ids[i] + " wheel %d" % w] = wheels.get_instance_transform(i * 4 + w).origin - body
	return out


# The pictures are moved aside after each placing, so a part that is not placed anew would creep further every time.
# The headless renderer keeps no instance places, so the wheels and keys are read only when run with a window.
func test_no_part_of_a_bunched_car_creeps_over_many_pictures() -> void:
	var wheeled := DisplayServer.get_name() != "headless"
	var session := _session(4)
	var view := await _view(session, SCREENS[0])
	for i in 4:
		_put(session, "s%d" % i, 9.0)
	for frame in SETTLE:
		view.update()
	var ids: Array[String] = view.cars.keys()
	var before := _parts(view, ids, wheeled)
	for frame in 300:
		view.update()
	var after := _parts(view, ids, wheeled)
	eq(after.size(), 24 if wheeled else 4, "parts of four cars")
	for part: String in after:
		var moved := after[part].distance_to(before[part])
		check(moved < 0.01, "%s moved %.2f units from its car over 300 pictures" % [part, moved])
		# A wheel or key stands within 3 units of its car's middle.
		check(after[part].length() <= 3.0, "%s is %.1f units from its car" % [part, after[part].length()])
	for id in ids:
		var far := _aside(view, session, id).length()
		check(far <= ASIDE_LIMIT, "%s is drawn %.1f units from the rules' place" % [id, far])


# One car drives through another, 3 tiles a second faster: the pictures give way bit by bit and come back.
func test_a_car_passing_another_moves_the_pictures_smoothly_and_keeps_both_heads_in_sight() -> void:
	# The spots are shares of a lap, picked on loop_a's 36 tiles. Held to the tiles on a longer loop, the last one runs
	# s1 over a ramp's lip without a jump, which drops the car in one picture and which the rules never do.
	for lap_36th: float in [0.0, 7.0, 14.0, 21.0, 27.0]:
		var session := _session(2)
		var spot := lap_36th * session.sim.track.length() / 36.0
		var view := await _view(session, SCREENS[0])
		_put(session, "s0", spot)
		_put(session, "s1", spot - 4.0)
		for frame in SETTLE:
			view.update()
		var before: Array[Vector2] = [_aside(view, session, "s0"), _aside(view, session, "s1")]
		var step := 0.0
		var far := 0.0
		var least := INF
		for frame in 161:
			_put(session, "s1", spot - 4.0 + 0.05 * frame)
			view.update()
			for i in 2:
				var now := _aside(view, session, "s%d" % i)
				step = maxf(step, now.distance_to(before[i]))
				far = maxf(far, now.length())
				before[i] = now
			least = minf(least, _closest(view))
		check(step <= STEP_LIMIT, "at %.0f: a picture jumped %.2f units in a frame" % [spot, step])
		check(far <= ASIDE_LIMIT, "at %.0f: a picture was %.1f units aside" % [spot, far])
		check(least >= APART, "at %.0f: heads came within %.2f widths while passing" % [spot, least])
		for frame in SETTLE:
			view.update()
		for i in 2:
			var left := _aside(view, session, "s%d" % i).length()
			check(left < 0.001, "at %.0f: s%d still %.3f units aside after parting" % [spot, i, left])
		unmount()
