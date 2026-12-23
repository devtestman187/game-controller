## What the views from above keep in sight over a whole lap of loop_b: the player's car with its head and pointer
## wholly on the screen and behind nothing of the HUD, and the road 2.5 tiles ahead on the screen. The lap is driven
## once for each speed; every view and tilt is tried at each picture, and each screen's picture is worked out from the
## camera.
extends "res://tests/case.gd"

const RaceWorld := preload("res://scripts/race/race_world.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Hud := preload("res://scripts/race/race_hud.gd")
const FakeRace := preload("res://tests/fake_race.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Map := preload("res://scripts/race/race_map.gd")

const FRAME_S := 1.0 / 60.0
const AHEAD_TILES := 2.5
const TILTS: Array[float] = [40.0, 50.0, 80.0]
## A wheel's half width, and its radius up and along.
const WHEEL_HALF := Vector3(0.225, 0.55, 0.55)
## A 956x440 and an 844x390 phone with their notches, a 4:3 tablet and a 1080p screen.
const SCREENS: Array[Vector2i] = [Vector2i(956, 440), Vector2i(844, 390), Vector2i(1024, 768), Vector2i(1920, 1080)]
const NOTCHES: Array[Vector4] = [Vector4(47, 0, 47, 21), Vector4(47, 0, 47, 21), Vector4(0, 0, 0, 0),
	Vector4(0, 0, 0, 0)]


## One screen and what of the HUD lies over it.
class Screen:
	var size: Vector2
	var covers: Dictionary[String, Rect2] = {}


## Each screen's HUD with every text at its longest, as the race lays it out. The count is not among them: it has a
## rule of its own.
func _screens() -> Array[Screen]:
	var out: Array[Screen] = []
	for i in SCREENS.size():
		var options := Options.new()
		options.laps = 10
		var race := FakeRace.new(options, 1)
		race.lap_shown = 10
		race.bolts_shown = 99
		race.last_call_s = 10.0
		var hud := Hud.new()
		await mount(hud, SCREENS[i])
		var notch := NOTCHES[i]
		hud.lay_out(Rect2(notch.x, notch.y, SCREENS[i].x - notch.x - notch.z, SCREENS[i].y - notch.y - notch.w))
		hud.refresh(race, Steer.Kind.NONE, 0.0)
		await settle()
		var screen := Screen.new()
		screen.size = Vector2(SCREENS[i])
		screen.covers = {"place": hud.place_chip.get_rect(), "lap": hud.lap_chip.get_rect(),
			"bolts": hud.bolts_chip.get_rect(), "last call": hud.call_chip.get_rect(), "map": hud.map.get_rect(),
			"back": hud.back_rect(), "left arrow": hud.arrows.arrow_rect(Steer.Kind.LEFT),
			"right arrow": hud.arrows.arrow_rect(Steer.Kind.RIGHT)}
		out.append(screen)
		unmount()
	return out


func _corners(out: PackedVector3Array, at: Transform3D, box: AABB) -> void:
	for i in 8:
		out.append(at * box.get_endpoint(i))


# The corners of the boxes of everything that is the player's car: body, driver, pointer and wheels.
func _car_points(world: RaceWorld) -> PackedVector3Array:
	var body := world.cars["you"] as MeshInstance3D
	var out := PackedVector3Array()
	_corners(out, body.transform, body.mesh.get_aabb())
	for part: String in ["Driver", "Marker"]:
		var mesh := body.get_node(part) as MeshInstance3D
		_corners(out, body.transform * mesh.transform, mesh.mesh.get_aabb())
	for wheel in SpeedCars.WHEEL_AT:
		_corners(out, body.transform, AABB(wheel - WHEEL_HALF, WHEEL_HALF * 2.0))
	return out


func _on_screen(camera: Camera3D, point: Vector3, size: Vector2) -> Vector2:
	var local := camera.transform.affine_inverse() * point
	var half := tan(deg_to_rad(camera.fov) * 0.5) * -local.z
	return Vector2(local.x / (half * size.x / size.y) + 1.0, 1.0 - local.y / half) * size * 0.5


func _box(camera: Camera3D, points: PackedVector3Array, size: Vector2) -> Rect2:
	var out := Rect2(_on_screen(camera, points[0], size), Vector2.ZERO)
	for point in points:
		out = out.expand(_on_screen(camera, point, size))
	return out


# Counts what this picture breaks, by screen and by what is broken.
func _judge(world: RaceWorld, road: Vector3, screens: Array[Screen], what: String, faults: Dictionary) -> void:
	var points := _car_points(world)
	for screen in screens:
		var whole := Rect2(Vector2.ZERO, screen.size)
		var car := _box(world.camera, points, screen.size)
		var broken: Array[String] = []
		if not whole.encloses(car):
			broken.append("car off the screen")
		if not whole.has_point(_on_screen(world.camera, road, screen.size)):
			broken.append("road ahead off the screen")
		for cover: String in screen.covers:
			if car.intersects(screen.covers[cover]):
				broken.append("car behind " + cover)
		for fault in broken:
			var key := "%s %dx%d: %s" % [what, screen.size.x, screen.size.y, fault]
			faults[key] = int(faults.get(key, 0)) + 1


# A lap of loop_b at this car speed, returning how often each rule broke.
func _lap(speed: float, screens: Array[Screen]) -> Dictionary:
	var world := RaceWorld.new()
	await mount(world, SCREENS[0])
	var options := Options.new()
	options.car_speed = speed
	var session := RaceSession.new(options, 1)
	var script := RallyDriver.new("you", 1.0, 99)
	var you: RallyCar = session.sim.cars["you"]
	var faults := {}
	var steps := 0
	world.update(session)
	while you.laps_completed < 1 and steps < 4000:
		session.advance(FRAME_S, script.steer(session.sim))
		world.update(session)
		steps += 1
		var p: RallyVec = session.sim.track.point_at(you.race_distance(session.sim.track) + AHEAD_TILES)
		var road := Map.to_world(session.sim.track, p.x, p.y, 0.5)
		for view: CameraAbove.View in [CameraAbove.View.NEAR, CameraAbove.View.FAR]:
			for tilt in TILTS:
				world.set_camera_view(view, tilt)
				eq(world.camera.fov, 30.0, "a view from above")
				if failures.size() > 0:
					return faults
				_judge(world, road, screens, "speed %d %s %d" % [speed, CameraAbove.View.keys()[view], tilt], faults)
	check(steps < 4000, "the lap at speed %d was not finished" % speed)
	return faults


func _check_lap(speed: float) -> void:
	var faults := await _lap(speed, await _screens())
	var unseen: Array[String] = []
	var covered: Array[String] = []
	for key: String in faults:
		var line := "%s (%d pictures)" % [key, faults[key]]
		if key.contains("off the screen"):
			unseen.append(line)
		else:
			covered.append(line)
	eq(unseen, [] as Array[String], "off the screen at speed %d" % speed)
	eq(covered, [] as Array[String], "behind the HUD at speed %d" % speed)


func test_the_screens_are_worked_out_as_the_camera_draws_them() -> void:
	var world := RaceWorld.new()
	await mount(world, SCREENS[0])
	world.update(RaceSession.new(Options.new(), 1))
	for point: Vector3 in [Vector3.ZERO, Vector3(3, 1, -5), Vector3(-8, 0, 4)]:
		var want := world.camera.unproject_position(point)
		var got := _on_screen(world.camera, point, Vector2(SCREENS[0]))
		check(got.distance_to(want) < 0.5, "%s: got %s, want %s" % [point, got, want])


func test_a_lap_at_speed_1_keeps_car_and_road_in_view_from_above() -> void:
	await _check_lap(1.0)


func test_a_lap_at_speed_2_keeps_car_and_road_in_view_from_above() -> void:
	await _check_lap(2.0)


func test_a_lap_at_speed_5_keeps_car_and_road_in_view_from_above() -> void:
	await _check_lap(5.0)
