## The views from above, Near and Far: how much ground they see, where they look, how they ease, and the pointer.
## A tile is 3.2 units, so Near's 7 tiles are 22.4 units of ground and Far's 9 are 28.8.
extends "res://tests/case.gd"

const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceScene := preload("res://scripts/race/race_scene.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const FakeFile := preload("res://tests/fake_race_file.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const SIZE := Vector2i(956, 440)
const NEAR := CameraAbove.View.NEAR
const FAR := CameraAbove.View.FAR
const BEHIND := CameraAbove.View.BEHIND
## How much of the offset is left after 1 s of easing over 0.45 s: exp(-1 / 0.45) = exp(-2.2222) = 0.108368.
const LEFT_AFTER_1_S := 0.108368


func _session(track_id := "loop_a", car_size := 1.0) -> RaceSession:
	var options := Options.new()
	options.track_id = track_id
	options.car_size = car_size
	return RaceSession.new(options, 1)


func _world(session: RaceSession, car_scale := 1.0) -> RaceWorld:
	var world := RaceWorld.new(car_scale)
	await mount(world, SIZE)
	world.update(session)
	return world


# loop_a's board is 14 tiles, centered on the origin.
func _at(tile_x: float, tile_y: float) -> Vector3:
	return Vector3((tile_x - 7.0) * 3.2, 0.0, (tile_y - 7.0) * 3.2)


# Where the ray through the screen's height `up` (1 the top edge, -1 the bottom) and width `across` (1 the right
# edge) meets the ground, for a screen of this aspect.
func _ground(camera: Camera3D, up: float, across := 0.0, aspect := 1.0) -> Vector3:
	var half := tan(deg_to_rad(camera.fov) * 0.5)
	var basis := camera.transform.basis
	var way := -basis.z + basis.y * up * half + basis.x * across * half * aspect
	return camera.transform.origin - way * (camera.transform.origin.y / way.y)


func _close(got: Vector3, want: Vector3, what: String) -> void:
	check(got.distance_to(want) < 0.01, "%s: got %s, want %s" % [what, got, want])


func _chord(track: RallyTrack, progress: float) -> Vector3:
	var here: RallyVec = track.point_at(progress)
	var there: RallyVec = track.point_at(progress + 1.75)
	return Vector3(there.x - here.x, 0.0, there.y - here.y) * 3.2


# The way ahead as the view takes it: at most 0.65 tiles (2.08 units) to a side, so that the car stays near the middle
# and the HUD has the sides, and 0.8 tiles (2.56 units) down the screen, which is +z. Up the screen it is whole.
func _kept(track: RallyTrack, progress: float) -> Vector3:
	var chord := _chord(track, progress)
	return Vector3(clampf(chord.x, -2.08, 2.08), 0.0, minf(chord.z, 2.56))


func test_the_way_ahead_is_cut_short_down_the_screen_and_to_the_sides() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var camera := Camera3D.new()
	var down := 0
	var aside := 0
	var bad: Array[String] = []
	for i in int(track.length() * 2.0):
		var above := CameraAbove.new()
		above.view = NEAR
		above.follow(track, i * 0.5, 1.0)
		above.stand(camera, Vector3.ZERO)
		var got := _ground(camera, 0.0)
		if got.distance_to(_kept(track, i * 0.5)) > 0.01:
			bad.append("at %.1f: got %s, want %s" % [i * 0.5, got, _kept(track, i * 0.5)])
		down += int(_chord(track, i * 0.5).z > 2.6)
		aside += int(absf(_chord(track, i * 0.5).x) > 2.5)
	eq(bad.slice(0, 3), [] as Array[String], "aims")
	check(down > 0 and aside > 0, "loop_b never looks that far: down %d, aside %d" % [down, aside])
	camera.free()


func test_the_race_starts_near_at_50_degrees() -> void:
	var scene := RaceScene.new()
	scene.race_file = FakeFile.new()
	await mount(scene, SIZE)
	eq(scene.world.camera_view(), NEAR, "view")
	eq(scene.world.camera_tilt_deg(), 50.0, "tilt")
	eq(scene.world.camera.fov, 30.0, "field of view")


func test_the_world_says_which_view_is_on_and_keeps_the_tilt_from_45_to_80() -> void:
	var world := await _world(_session())
	for step: Array in [[FAR, 65.0, 65.0], [NEAR, 40.0, 45.0], [BEHIND, 95.0, 80.0]]:
		var view: CameraAbove.View = step[0]
		var tilt: float = step[1]
		var kept: float = step[2]
		world.set_camera_view(view, tilt)
		eq(world.camera_view(), view, "view")
		eq(world.camera_tilt_deg(), kept, "tilt asked %s" % tilt)


func test_near_sees_7_tiles_and_far_9_of_ground_at_every_tilt() -> void:
	var world := await _world(_session())
	for view: Array in [[NEAR, 22.4], [FAR, 28.8]]:
		for tilt: float in [45.0, 50.0, 65.0, 80.0]:
			var which: CameraAbove.View = view[0]
			var want: float = view[1]
			world.set_camera_view(which, tilt)
			var camera := world.camera
			eq(camera.fov, 30.0, "field of view")
			check(camera.basis.is_equal_approx(Basis(Vector3.RIGHT, deg_to_rad(-tilt))),
				"tilt %s: the camera is turned or rolled: %s" % [tilt, camera.basis])
			var seen := _ground(camera, 1.0).distance_to(_ground(camera, -1.0))
			check(absf(seen - want) < 0.01, "tilt %s: ground seen %.3f, want %.1f" % [tilt, seen, want])


func test_the_view_looks_at_the_car_and_1_75_tiles_of_road_ahead_and_never_turns() -> void:
	var session := _session()
	var car: RallyCar = session.sim.cars["you"]
	# loop_a runs straight up x = 1.7 from y = 7.4 to 4.0, so 1.75 tiles past a car at y = 6.75 is at y = 5.0.
	car.y = 6.75
	var world := await _world(session)
	world.set_camera_view(NEAR, 50.0)
	_close(_ground(world.camera, 0.0), _at(2.1, 5.0), "aim at the start")
	var before := world.camera.transform
	car.heading += 1.0
	world.update(session)
	_close(world.camera.transform.origin, before.origin, "steering moved the camera")
	check(world.camera.transform.basis.is_equal_approx(before.basis), "steering turned the camera")
	# 0.8 tiles across the road is 2.56 units.
	car.x += 0.8
	world.update(session)
	_close(world.camera.transform.origin, before.origin + Vector3(2.56, 0, 0), "moved across the road")
	check(world.camera.transform.basis.is_equal_approx(before.basis), "moving across turned the camera")


func test_a_jump_does_not_move_the_view_up() -> void:
	var session := _session()
	var car: RallyCar = session.sim.cars["you"]
	var world := await _world(session)
	world.set_camera_view(NEAR, 50.0)
	var before := world.camera.transform
	car.take_off(1.0, 0.5)
	world.update(session)
	check(world.cars["you"].position.y > 1.0, "not in the air")
	_close(world.camera.transform.origin, before.origin, "the jump moved the camera")


func test_the_way_ahead_eases_by_the_time_passed() -> void:
	var track := RallyTrack.by_id("loop_b")
	var first := 1.0
	var then := 12.0
	var from := _kept(track, first)
	var to := _kept(track, then)
	check(from.distance_to(to) > 2.0, "the two places look the same way ahead")
	var want := to + (from - to) * LEFT_AFTER_1_S
	for steps: int in [60, 120]:
		var above := CameraAbove.new()
		above.view = NEAR
		var camera := Camera3D.new()
		above.follow(track, first, 10.0)
		for i in steps:
			above.follow(track, then, 10.0 + float(i + 1) / steps)
		above.stand(camera, Vector3.ZERO)
		_close(_ground(camera, 0.0), want, "%d steps a second" % steps)
		camera.free()


func test_a_time_that_went_back_starts_without_easing() -> void:
	var track := RallyTrack.by_id("loop_b")
	var above := CameraAbove.new()
	above.view = NEAR
	var camera := Camera3D.new()
	above.follow(track, 1.0, 10.0)
	above.follow(track, 12.0, 0.0)
	above.stand(camera, Vector3.ZERO)
	_close(_ground(camera, 0.0), _kept(track, 12.0), "aim")
	camera.free()


func test_a_new_race_starts_without_easing() -> void:
	var session := _session("loop_b")
	var world := await _world(session)
	world.set_camera_view(NEAR, 50.0)
	var at_start := world.camera.transform
	var script := RallyDriver.new("you", 1.0, 99)
	for i in 600:
		session.advance(1.0 / 60.0, script.steer(session.sim))
		world.update(session)
	check(world.camera.transform.origin.distance_to(at_start.origin) > 3.0, "the camera did not move")
	world.update(_session("loop_b"))
	_close(world.camera.transform.origin, at_start.origin, "the new race's first picture")


# The car at (2.1, 5.0) faces up unturned, so its own places are the world's. From the crown of the driver's head,
# 3.14 over the car and 0.25 behind its middle, the pointer stands 1.235 up the screen and 1.0 toward the camera. At
# 50 degrees up the screen is (0, cos 50, -sin 50) = (0, 0.6428, -0.7660) and toward the camera (0, 0.7660, 0.6428).
func test_the_pointer_leans_back_to_face_the_view_from_above() -> void:
	for size: float in [1.0, 0.5]:
		var session := _session("loop_a", size)
		var world := await _world(session, size)
		world.set_camera_view(NEAR, 50.0)
		var marker := world.cars["you"].get_node("Marker") as Node3D
		var crown := Vector3(0, 3.14, 0.25)
		var up := Vector3(0, 0.642788, -0.766044)
		var toward := Vector3(0, 0.766044, 0.642788)
		# Cars are drawn a tenth under the setting, and the pointer with its car.
		var drawn := 0.9 * size
		_close(marker.global_position, _at(2.1, 5.0) + (crown + up * 1.235 + toward) * drawn, "place at %s" % size)
		var lean := marker.global_basis
		check(lean.is_equal_approx(Basis(Vector3.RIGHT, deg_to_rad(-50.0)).scaled_local(Vector3.ONE * 1.25 * drawn)),
			"lean at %s: %s" % [size, lean])
		unmount()


func test_behind_is_as_it_was_after_a_view_from_above() -> void:
	var session := _session()
	var world := await _world(session)
	var marker := world.cars["you"].get_node("Marker") as Node3D
	var camera := world.camera.transform
	var stood := marker.transform
	world.set_camera_view(NEAR, 50.0)
	check(not world.camera.transform.is_equal_approx(camera), "Near did not change the camera")
	world.update(session)
	world.set_camera_view(BEHIND, 50.0)
	eq(world.camera.fov, 50.0, "field of view")
	check(world.camera.transform.is_equal_approx(camera), "camera %s, want %s" % [world.camera.transform, camera])
	check(marker.transform.is_equal_approx(stood), "pointer %s, want %s" % [marker.transform, stood])


# The ground is 400 by 300 units about the origin, so every corner of every picture must hit it, and nearer than the
# camera draws.
func test_no_picture_shows_past_the_ground() -> void:
	var session := _session("loop_b")
	var world := await _world(session)
	var script := RallyDriver.new("you", 1.0, 99)
	var you: RallyCar = session.sim.cars["you"]
	var steps := 0
	var bad: Array[String] = []
	while you.laps_completed < 1 and steps < 4000:
		session.advance(1.0 / 60.0, script.steer(session.sim))
		world.update(session)
		steps += 1
		if steps % 20 != 0:
			continue
		for view: CameraAbove.View in [NEAR, FAR]:
			for tilt: float in [45.0, 50.0, 80.0]:
				world.set_camera_view(view, tilt)
				bad.append_array(_off_ground(world.camera))
	check(steps > 100 and steps < 4000, "lap of %d steps" % steps)
	eq(bad.slice(0, 3), [] as Array[String], "corners off the ground")


# The widest screen here is 2.17 wide for 1 high.
func _off_ground(camera: Camera3D) -> Array[String]:
	var out: Array[String] = []
	for up: float in [-1.0, 1.0]:
		for across: float in [-1.0, 1.0]:
			var hit := _ground(camera, up, across, 2.17)
			var from := hit - camera.transform.origin
			var depth := from.dot(-camera.transform.basis.z)
			if from.y >= 0.0 or absf(hit.x) > 200.0 or absf(hit.z) > 150.0 or depth <= camera.near \
					or depth >= camera.far:
				out.append("%s at depth %.1f" % [hit, depth])
	return out


func test_nothing_is_built_in_a_running_picture() -> void:
	var session := _session("loop_b")
	var world := await _world(session)
	world.set_camera_view(FAR, 60.0)
	world.update(session)
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for i in 120:
		session.advance(1.0 / 60.0, Steer.Kind.NONE)
		world.update(session, 1.0 / 60.0)
	eq(Performance.get_monitor(Performance.OBJECT_NODE_COUNT), nodes, "nodes")
	eq(world.camera.fov, 30.0, "the view from above's field of view")
