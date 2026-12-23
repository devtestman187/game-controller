## What the views from above keep in sight over a whole lap of loop_b: the player's car with its head, pointer, wheels
## and key wholly on the screen and behind nothing of the HUD, and the road 2.5 tiles ahead on the screen. The lap is
## driven once for each speed; every view and tilt is tried at each picture. The file is named for the rally group:
## the race's own group has no room for three laps inside the runner's limit.
extends "res://tests/above_view_case.gd"

const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Map := preload("res://scripts/race/race_map.gd")

const FRAME_S := 1.0 / 60.0
const AHEAD_TILES := 2.5
const TILTS: Array[float] = [40.0, 50.0, 80.0]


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


func test_a_lap_at_speed_1_keeps_car_and_road_in_view_from_above() -> void:
	await _check_lap(1.0)


func test_a_lap_at_speed_2_keeps_car_and_road_in_view_from_above() -> void:
	await _check_lap(2.0)


func test_a_lap_at_speed_5_keeps_car_and_road_in_view_from_above() -> void:
	await _check_lap(5.0)
