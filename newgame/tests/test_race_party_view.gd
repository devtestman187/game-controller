## The big screen's view of a party race: the whole loop in view, up to four cars each in its own color and hat,
## heads big enough to read from a sofa.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Map := preload("res://scripts/race/race_map.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1280, 800),
	Vector2i(956, 440)]
## The seat colors 0 to 3: blue, orange, purple, teal.
const SEAT_COLORS: Array[Color] = [Color("#3096f9"), Color("#e78e1f"), Color("#8034a4"), Color("#1d8675")]
## The head is a ball in the driver's mesh: its middle over the neck and its half height, in the driver's units.
const HEAD_MIDDLE := Vector3(0, 1.25, 0)
const HEAD_HALF := 0.95


# Players s0.. in seat order; `colors` are their seats' color indices.
func _session(colors: Array[int]) -> RaceSession:
	var players: Array[RacePlayer] = []
	for color in colors:
		players.append(RacePlayer.new("s%d" % color, color))
	return RaceSession.new(Options.new(), 1, players)


func _view(session: RaceSession, size: Vector2i) -> View:
	var view := View.new()
	await mount(view, size)
	view.show_session(session)
	return view


func _inside(view: View, at: Vector3, size: Vector2i) -> bool:
	return not view.camera.is_position_behind(at) and Rect2(Vector2.ZERO, Vector2(size)).has_point(
		view.camera.unproject_position(at))


# The default track's board is 18 by 12 tiles, so tile (9, 6) is the world's middle; a tile is 3.2 units.
func _world_at(x: float, y: float) -> Vector3:
	return Vector3((x - 9.0) * 3.2, 0.0, (y - 6.0) * 3.2)


func _head_px(view: View, id: String) -> float:
	if not view.cars.has(id):
		return 0.0
	var driver := view.cars[id].get_node("Driver") as Node3D
	var whole := driver.global_transform
	var middle := whole * HEAD_MIDDLE
	var half := view.camera.global_basis.y * HEAD_HALF * whole.basis.get_scale().y
	return view.camera.unproject_position(middle + half).distance_to(view.camera.unproject_position(middle - half))


# The road's two edges all the way round, in world points.
func _edges(session: RaceSession) -> Array[Vector3]:
	var track: RallyTrack = session.sim.track
	var out: Array[Vector3] = []
	for i in 200:
		for side: float in [-1.0, 1.0]:
			var p := track.point_beside(track.length() * i / 200.0, side)
			out.append(_world_at(p.x, p.y))
	return out


func test_the_whole_loop_is_on_the_screen_and_fills_it_at_every_size() -> void:
	var session := _session([0, 1])
	for size in SCREENS:
		var view := await _view(session, size)
		var outside := 0
		var box := Rect2(view.camera.unproject_position(_edges(session)[0]), Vector2.ZERO)
		for at in _edges(session):
			if not _inside(view, at, size):
				outside += 1
			box = box.expand(view.camera.unproject_position(at))
		eq(outside, 0, "road points off a %s screen" % size)
		# Fitted: the loop is as big as the screen allows, not a small picture in the middle: it fills the height or, on a
		# screen too narrow for that, the width. The default track, loop_b, has its curb, 14.9 + 2 x 1.15 = 17.2 tiles,
		# at 0.9 of the width, so its road, 14.9 + 2 x 1 = 16.9 tiles, is at 0.9 x 16.9 / 17.2 = 0.884 there.
		var wide := box.size.x / size.x
		var high := box.size.y / size.y
		check(high >= 0.75 or wide >= 0.88, "%s: the loop is %.3f of the screen wide and %.3f high, want 0.88 or 0.75" % [
			size, wide, high])
		unmount()


func test_loop_a_fills_the_screens_height_at_every_size() -> void:
	var options := Options.new()
	options.track_id = "loop_a"
	var session := RaceSession.new(options, 1, [RacePlayer.new("s0", 0)])
	for size in SCREENS:
		var view := await _view(session, size)
		var top := INF
		var bottom := -INF
		for i in 400:
			for side: float in [-1.0, 1.0]:
				var p := session.sim.track.point_beside(session.sim.track.length() * i / 400.0, side)
				var y := view.camera.unproject_position(Map.to_world(session.sim.track, p.x, p.y)).y
				top = minf(top, y)
				bottom = maxf(bottom, y)
		var share := (bottom - top) / size.y
		check(share >= 0.75, "%s: the loop is %.2f of the screen high, want 0.75 or more" % [size, share])
		unmount()


func test_the_loop_is_fitted_again_when_the_screen_changes_size() -> void:
	var session := _session([0])
	var view := View.new()
	var vp := await mount(view, Vector2i(1920, 1080))
	view.show_session(session)
	vp.size = Vector2i(720, 1000)
	await settle()
	var outside := 0
	for at in _edges(session):
		if not _inside(view, at, vp.size):
			outside += 1
	eq(outside, 0, "road points off the screen after it grew tall")


func test_every_head_is_big_enough_for_a_sofa() -> void:
	# 29 px on the small screen; 5 percent of 1080 is 54 px on the TV.
	var floors: Dictionary[Vector2i, float] = {Vector2i(956, 440): 29.0, Vector2i(1920, 1080): 54.0}
	for size: Vector2i in floors:
		var session := _session([0, 1, 2, 3])
		var view := await _view(session, size)
		for spot: float in [0.0, 9.0, 18.0, 27.0]:
			for i in 4:
				_put(session, "s%d" % i, spot + i)
			view.update()
			for i in 4:
				var high := _head_px(view, "s%d" % i)
				check(high >= floors[size], "%s: head of s%d at %.0f is %.1f px, want %.0f" % [size, i, spot, high,
					floors[size]])
		unmount()


func _put(session: RaceSession, id: String, progress: float) -> void:
	var p := session.sim.track.point_beside(progress, 0.0)
	var t := session.sim.track.tangent_at(progress)
	var car: RallyCar = session.sim.cars[id]
	car.x = p.x
	car.y = p.y
	car.heading = atan2(t.y, t.x)


func _has_color(view: View, id: String, want: Color) -> bool:
	if not view.cars.has(id):
		return false
	var mesh := (view.cars[id] as MeshInstance3D).mesh
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for color in colors:
		if absf(color.r - want.r) + absf(color.g - want.g) + absf(color.b - want.b) < 0.02:
			return true
	return false


# Each hat is a shape of its own, so the drivers' meshes differ in their number of points.
func _driver_points(view: View, id: String) -> int:
	if not view.cars.has(id):
		return 0
	var mesh := (view.cars[id].get_node("Driver") as MeshInstance3D).mesh
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return points.size()


func test_each_car_has_its_seats_color_and_a_hat_of_its_own() -> void:
	var view := await _view(_session([0, 1, 2, 3]), Vector2i(956, 440))
	var hats: Dictionary[int, bool] = {}
	for i in 4:
		var id := "s%d" % i
		check(_has_color(view, id, SEAT_COLORS[i]), "%s's car is not %s" % [id, SEAT_COLORS[i].to_html(false)])
		for other in 4:
			if other != i:
				check(not _has_color(view, id, SEAT_COLORS[other]), "%s's car has seat %d's color" % [id, other])
		hats[_driver_points(view, id)] = true
	eq(hats.size(), 4, "different drivers' hats")


func test_a_lone_player_keeps_their_color_and_the_computer_cars_take_the_others() -> void:
	var view := await _view(_session([2]), Vector2i(956, 440))
	eq(view.cars.size(), 4, "cars with one player")
	check(_has_color(view, "s2", SEAT_COLORS[2]), "the player's car is not purple")
	var others: Array[int] = [0, 1, 3]
	for i in 3:
		var id := "cpu%d" % (i + 1)
		check(_has_color(view, id, SEAT_COLORS[others[i]]), "%s is not color %d" % [id, others[i]])


func test_two_or_more_players_have_as_many_cars_and_no_computer_cars() -> void:
	for colors: Array in [[0, 1], [0, 2, 3], [0, 1, 2, 3]]:
		var typed: Array[int] = []
		typed.assign(colors)
		var view := await _view(_session(typed), Vector2i(956, 440))
		var want: Array[String] = []
		for color in typed:
			want.append("s%d" % color)
		eq(view.cars.keys(), want, "cars of %d players" % typed.size())
		unmount()


func test_the_cars_move_with_the_race() -> void:
	var session := _session([0, 1])
	var view := await _view(session, Vector2i(956, 440))
	# Past the 3 s countdown and 2 s of driving, straight ahead.
	for i in 300:
		session.run_for(1.0 / 60.0)
	# Bunched cars are drawn apart on purpose (test_race_party_spread has the near cars). This test is about where the
	# rules have each car, so they are put far from each other, with frames enough for the pictures to settle.
	_put(session, "s1", 14.0)
	# The grid stands near the top of loop_b, where a car's picture may be held on the screen: s0 goes to the middle.
	_put(session, "s0", 30.0)
	# The picture runs up to a step behind the rules: this is time enough to reach them, and too little for a new step.
	session.run_for(0.999 / 60.0)
	for frame in 120:
		view.update()
	for id: String in ["s0", "s1"]:
		if not view.cars.has(id):
			check(false, "no car " + id)
			continue
		var car: RallyCar = session.sim.cars[id]
		var want := _world_at(car.x, car.y)
		var got := view.cars[id].position
		check(Vector2(got.x - want.x, got.z - want.z).length() < 0.01, "%s drawn at %s, the rules have %s" % [id, got,
			want])


func test_a_new_race_replaces_the_cars_of_the_last() -> void:
	var view := await _view(_session([0, 1, 2]), Vector2i(956, 440))
	view.show_session(_session([3, 1]))
	await settle()
	eq(view.cars.keys(), ["s3", "s1"] as Array[String], "cars of the new race")
	eq(view.find_children("Driver", "MeshInstance3D", true, false).size(), 2, "drivers left in the tree")


func test_leaving_the_tree_lets_go_of_the_screens_signal() -> void:
	var view := View.new()
	var vp := await mount(view, Vector2i(956, 440))
	eq(vp.size_changed.get_connections().size(), 1, "watching the screen's size")
	vp.remove_child(view)
	eq(vp.size_changed.get_connections().size(), 0, "still watching after leaving")
	view.free()
