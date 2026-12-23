## The big screen's framing of loop_b, the wide board: the whole road with its curb in view, about 90% of the width,
## with 2.5% of each edge free of road and heads; every car wholly on the screen; loop_a keeps its picture; and the view
## and its flat parts show the track of the session they are given.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const Frame := preload("res://scripts/race/race_party_frame.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")

const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 720)]
## The share of each edge that stays free of road and heads.
const FREE := 0.025
## The road with its curb, as a share of the width: about 90%, as in the approved picture.
const WIDE_LEAST := 0.87
const WIDE_MOST := 0.92
## Half a road in tiles (the furthest the rules let a car's middle get), and the curb outside it.
const EDGE := 1.0
const CURB := 0.15
## loop_b's board is 18 by 12 tiles, so this tile is the world's middle; a tile is 3.2 units.
const MIDDLE_B := Vector2(9.0, 6.0)
const UNITS := 3.2
const JUMPS: Array[float] = [0.5, 1.0, 2.0]
## Recorded from the camera formula before loop_b's framing came: the camera's place for loop_a, which is
## basis * (0, below - low * far, far) with the basis tipped 62 degrees down. It is the same at these three sizes,
## because there the loop's height (0.84 of the screen) sets the distance, and that does not depend on the width.
const LOOP_A_EYE := Vector3(0.0, 71.0957, 37.53554)
const LOOP_A_SIZES: Array[Vector2] = [Vector2(1920, 1080), Vector2(1280, 720), Vector2(956, 440)]


func _session(track_id := "loop_b", race_seed := 1) -> RaceSession:
	var players: Array[RacePlayer] = []
	for color in 4:
		players.append(RacePlayer.new("s%d" % color, color))
	var options := Options.new()
	options.track_id = track_id
	return RaceSession.new(options, race_seed, players)


func _view(session: RaceSession, size: Vector2i) -> View:
	var view := View.new()
	await mount(view, size)
	view.show_session(session)
	return view


# The box on the screen that holds loop_b's road and curb.
func _road_box(view: View) -> Rect2:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var box := Rect2()
	for i in 400:
		for side: float in [-EDGE - CURB, EDGE + CURB]:
			var p := track.point_beside(track.length() * i / 400.0, side)
			var at := view.camera.unproject_position(Vector3((p.x - MIDDLE_B.x) * UNITS, 0.0,
				(p.y - MIDDLE_B.y) * UNITS))
			box = Rect2(at, Vector2.ZERO) if i == 0 and side < 0.0 else box.expand(at)
	return box


func test_loop_a_keeps_its_picture() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_a")
	for size in LOOP_A_SIZES:
		var eye := Frame.camera_at(track, size)
		check(eye.origin.distance_to(LOOP_A_EYE) < 0.001, "%s: camera at %s, want %s" % [size, eye.origin, LOOP_A_EYE])
		check(eye.basis.is_equal_approx(Basis(Vector3.RIGHT, deg_to_rad(-62.0))), "%s: basis %s" % [size, eye.basis])


func test_the_road_and_curb_of_loop_b_leave_every_edge_free() -> void:
	for size in SCREENS:
		var box := _road_box(await _view(_session(), size))
		var shares := Vector4(box.position.x / size.x, box.position.y / size.y, box.end.x / size.x, box.end.y / size.y)
		check(shares.x >= FREE and shares.y >= FREE and shares.z <= 1.0 - FREE and shares.w <= 1.0 - FREE,
			"%s: road from %.3f, %.3f to %.3f, %.3f, want within %.3f to %.3f" % [size, shares.x, shares.y, shares.z,
				shares.w, FREE, 1.0 - FREE])
		unmount()


func test_loop_b_takes_about_nine_tenths_of_the_width() -> void:
	for size in SCREENS:
		var share := _road_box(await _view(_session(), size)).size.x / size.x
		check(share >= WIDE_LEAST and share <= WIDE_MOST, "%s: the road is %.3f of the width, want %.2f to %.2f" % [
			size, share, WIDE_LEAST, WIDE_MOST])
		unmount()


func _put(session: RaceSession, id: String, progress: float, lateral: float, turn := 0.0) -> void:
	var p := session.sim.track.point_beside(progress, lateral)
	var t := session.sim.track.tangent_at(progress)
	var car: RallyCar = session.sim.cars[id]
	car.land()
	car.x = p.x
	car.y = p.y
	car.heading = atan2(t.y, t.x) + turn


func _box_of(view: View, mesh: Mesh, whole: Transform3D) -> Rect2:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var box := Rect2(view.camera.unproject_position(whole * points[0]), Vector2.ZERO)
	for p in points:
		box = box.expand(view.camera.unproject_position(whole * p))
	return box


# What is wrong with where the car stands on the screen: the car and its disc wholly on it, the driver with their hat
# clear of each edge's free share. Empty when nothing is.
func _fault(view: View, id: String, size: Vector2i) -> String:
	var body := view.cars[id] as MeshInstance3D
	var screen := Rect2(Vector2.ZERO, Vector2(size))
	var driver := body.get_node("Driver") as MeshInstance3D
	var head := _box_of(view, driver.mesh, driver.global_transform)
	if not screen.grow_individual(-FREE * size.x, -FREE * size.y, -FREE * size.x, -FREE * size.y).encloses(head):
		return "head at %s" % head
	var parts: Dictionary[String, Rect2] = {id: _box_of(view, body.mesh, body.global_transform),
		id + "'s ground": _box_of(view, view._grounds.mesh_of(id), view._grounds.drawn_of(id))}
	for part in parts:
		if not screen.encloses(parts[part]):
			return "%s cut at %s" % [part, parts[part]]
	return ""


func test_a_car_anywhere_on_loop_b_is_wholly_on_the_screen() -> void:
	for size in SCREENS:
		var session := _session()
		var view := await _view(session, size)
		var quarter := session.sim.track.length() / 4.0
		var faults: Array[String] = []
		var held := 0.0
		# Four cars a quarter of the loop apart, so that none is drawn aside for another.
		for step in ceili(quarter / 0.25):
			for lateral: float in [-EDGE, 0.0, EDGE]:
				for i in 4:
					_put(session, "s%d" % i, quarter * i + 0.25 * step, lateral, PI / 2.0 * (step % 4))
				view.update(100.0)
				for i in 4:
					var fault := _fault(view, "s%d" % i, size)
					if fault != "":
						faults.append("s%d at %.2f, %.0f: %s" % [i, quarter * i + 0.25 * step, lateral, fault])
					var car: RallyCar = session.sim.cars["s%d" % i]
					var drawn := view.cars["s%d" % i].position
					held = maxf(held, Vector2(drawn.x, drawn.z).distance_to((Vector2(car.x, car.y) - MIDDLE_B) * UNITS))
		check(faults.is_empty(), "%s: %d faults, first %s" % [size, faults.size(), faults.slice(0, 3)])
		# As on loop_a, a picture is held at most a tile from where the rules have its car.
		check(held <= UNITS, "%s: a picture was held %.2f units from its car" % [size, held])
		unmount()


# Wherever the shortcut calls a car clear on the wide board, its room with the wider margins is all there is.
func test_a_car_called_clear_on_loop_b_has_all_the_room() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	for size: Vector2 in [Vector2(1920, 1080), Vector2(956, 440)]:
		var eye := Frame.camera_at(track, size)
		var clear := 0
		var short := 0
		for x in range(-80, 260):
			for y in range(-80, 220):
				var at := Vector3((x * 0.1 - MIDDLE_B.x) * UNITS, 0.0, (y * 0.1 - MIDDLE_B.y) * UNITS)
				if not Frame.clear(eye, size, at, 4.0, 3.0 + Frame.WIDE_CLEAR_EXTRA):
					continue
				clear += 1
				var points := PackedVector3Array()
				for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD,
						Vector3.BACK]:
					points.append(at + way * 4.0)
				if Frame.room(eye, size, points, 3.0, Frame.WIDE_FREE_SHARE) != Rect2(-3.0, -3.0, 6.0, 6.0):
					short += 1
		check(clear > 1000, "%s: places called clear: %d" % [size, clear])
		eq(short, 0, "%s: clear places with less than all the room" % size)


func test_a_car_jumping_on_loop_b_is_wholly_on_the_screen() -> void:
	for size in SCREENS:
		var session := _session()
		var view := await _view(session, size)
		var faults: Array[String] = []
		eq(session.sim.track.ramps.size(), 2, "loop_b's ramps")
		for ramp in session.sim.track.ramps:
			for length in JUMPS:
				for tenth in 10:
					for lateral: float in [-EDGE, EDGE]:
						var flown := length * tenth / 10.0
						_put(session, "s0", ramp.lip_progress + flown, lateral)
						(session.sim.cars["s0"] as RallyCar).take_off(length, flown)
						view.update(100.0)
						var fault := _fault(view, "s0", size)
						if fault != "":
							faults.append("lip %.1f, %.1f of %.1f, %.0f: %s" % [ramp.lip_progress, flown, length,
								lateral, fault])
		check(faults.is_empty(), "%s: %d faults, first %s" % [size, faults.size(), faults.slice(0, 3)])
		unmount()


# On the real loop: whatever is worn, the car stands in one place and the head and hat stay clear of the free edge,
# turned either way or not.
func test_every_pose_stands_alike_with_the_head_clear() -> void:
	var size := SCREENS[0]
	var session := _session()
	var view := await _view(session, size)
	var screen := Rect2(Vector2.ZERO, Vector2(size))
	var free := screen.grow_individual(-FREE * size.x, -FREE * size.y, -FREE * size.x, -FREE * size.y)
	var quarter := session.sim.track.length() / 4.0
	var moved := 0
	var near := 0
	for step in ceili(quarter):
		for lateral: float in [-EDGE, EDGE]:
			for i in 4:
				_put(session, "s%d" % i, quarter * i + step, lateral)
			view.update(100.0)
			for kind: DriverState.Kind in [DriverState.Kind.WIN, DriverState.Kind.BUMPED, DriverState.Kind.GAIN]:
				var rooms: Dictionary[String, Rect2] = {}
				for id: String in view.cars:
					rooms[id] = view._room_of(id, Vector2(size), 3.0)
					view._poses.of(id).kind = kind
				view._poses.dress()
				# The new mesh alone, before anything has moved with it: the car has the room it had.
				for id: String in view.cars:
					moved += 0 if view._room_of(id, Vector2(size), 3.0) == rooms[id] else 1
				view._draw(INF)
				for id: String in view.cars:
					var driver := view.cars[id].get_node("Driver") as MeshInstance3D
					var plain: ArrayMesh = view._poses.mesh_of(id, DriverState.Kind.PLAIN, 0)
					for yaw: float in [-30.0, 0.0, 30.0]:
						var turned := driver.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)))
						near += 0 if free.encloses(_box_of(view, plain, turned)) else 1
	eq(moved, 0, "cars whose room changed with the pose")
	eq(near, 0, "heads in the free edge")


# Races the computer drives to their end, picture by picture: of the pictures in which a driver shows a gain, a bump
# taken or the win, the screen's edge cuts off a hand's middle in at most 2 in 100.
func test_a_raised_hand_is_seldom_off_the_screen() -> void:
	var size := SCREENS[0]
	var screen := Rect2(Vector2.ZERO, Vector2(size))
	var shown := 0
	var off := 0
	for race_seed: int in [1, 2, 3]:
		var session := _session("loop_b", race_seed)
		for player in session.players:
			session.set_away(player.id, true)
		var view := await _view(session, size)
		# A race of three laps is under 60 s: the limit only ends a race that never does.
		for picture in 60 * 180:
			if session.race_over():
				break
			session.run_for(1.0 / 60.0)
			view.update(1.0 / 60.0)
			for id: String in view.cars:
				var kind := view.reaction_of(id).kind
				if kind not in [DriverState.Kind.GAIN, DriverState.Kind.BUMPED, DriverState.Kind.WIN]:
					continue
				shown += 1
				var driver := view.cars[id].get_node("Driver") as MeshInstance3D
				for hand in DriverMesh._hands(kind):
					if not screen.has_point(view.camera.unproject_position(driver.global_transform * hand)):
						off += 1
						break
		check(session.race_over(), "seed %d: the race did not end" % race_seed)
		unmount()
	# Three races have hundreds of such pictures: without them the share would say nothing.
	check(shown > 500, "pictures with such a driver: %d" % shown)
	check(off <= 0.02 * shown, "a hand is off the screen in %d of %d pictures (%.2f in 100)" % [off, shown,
		100.0 * off / maxi(shown, 1)])


# How many of the view's bolts stand off that track's road, and how many there are.
func _bolts_off(view: View, track_id: String, middle: Vector2) -> Vector2i:
	var track: RallyTrack = RallyTrack.by_id(track_id)
	var bolts := view.find_children("Bolt*", "MeshInstance3D", true, false)
	var off := 0
	for bolt: MeshInstance3D in bolts:
		var tile := Vector2(bolt.position.x, bolt.position.z) / UNITS + middle
		off += 0 if track.is_on_road(tile.x, tile.y) else 1
	return Vector2i(off, bolts.size())


func test_the_view_shows_the_track_of_each_session() -> void:
	var view := await _view(_session("loop_a"), SCREENS[0])
	var first := view.camera.transform
	view.show_session(_session())
	# loop_b is authored with 8 bolts.
	eq(_bolts_off(view, "loop_b", MIDDLE_B), Vector2i(0, 8), "bolts off loop_b's road, and in all")
	eq(view.find_children("Standing", "", true, false).size(), 1, "standing sceneries")
	check(not view.camera.transform.is_equal_approx(first), "the camera did not move for loop_b")
	view.show_session(_session("loop_a"))
	eq(_bolts_off(view, "loop_a", Vector2(7.0, 7.0)).x, 0, "bolts off loop_a's road")
	check(view.camera.transform.is_equal_approx(first), "the camera is not back for loop_a")


func test_the_flat_parts_fit_the_track_of_the_session() -> void:
	for size in SCREENS:
		var session := _session()
		var view := await _view(session, size)
		var hud := Hud.new()
		view.get_viewport().add_child(hud)
		hud.lay_out(Rect2(Vector2.ZERO, Vector2(size)))
		hud.refresh(session, 0.0)
		await settle()
		var box := Rect2(hud.count_chip.position, hud.count_chip.size)
		var track: RallyTrack = session.sim.track
		var covered := 0
		for i in 400:
			for side: float in [-EDGE - CURB, 0.0, EDGE + CURB]:
				var p := track.point_beside(track.length() * i / 400.0, side)
				covered += 1 if box.has_point(view.camera.unproject_position(
					Vector3((p.x - MIDDLE_B.x) * UNITS, 0.0, (p.y - MIDDLE_B.y) * UNITS))) else 0
		eq(covered, 0, "%s: places of the road under the count at %s" % [size, box])
		# The ranking's faces are about 85 percent of the old strip's 0.053 of the height.
		var face := hud.ranking.rows[0].face.size.y
		check(face >= floorf(0.045 * size.y), "%s: a face is %.0f px" % [size, face])
		unmount()
