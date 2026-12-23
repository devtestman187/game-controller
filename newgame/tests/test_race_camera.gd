## The race's camera: behind and above the player's car, turning with the road and never quickly.
extends "res://tests/case.gd"

const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Map := preload("res://scripts/race/race_map.gd")

const FRAME_S := 1.0 / 60.0
## The most the camera may turn: 75 degrees a second.
const MOST_TURN_DEG_S := 75.0
## The least the camera turns in a first lap, in radians, of the whole turn of 6.28: a floor that shows it follows the
## road round. It is not the whole turn because the camera aims well ahead (20 tiles at the top speed), so what it faces
## at the start is turn it never makes. loop_b's bend right after the line makes that part larger, so its floor is
## lower. Both floors are round numbers, not sums worked out from the track.
const LEAST_TURN: Dictionary[String, float] = {"loop_a": 4.5, "loop_b": 4.0}


## What the camera did while the player drove one lap.
class Lap:
	var steps := 0
	var most_turn := 0.0
	var turned := 0.0
	var car_outside := 0
	var road_outside := 0
	var jump_steps := 0


func _world(size: Vector2i) -> RaceWorld:
	var world := RaceWorld.new()
	await mount(world, size)
	return world


func _yaw(camera: Camera3D) -> float:
	var forward := -camera.global_basis.z
	return atan2(forward.x, forward.z)


func _seen(camera: Camera3D, at: Vector3, size: Vector2i) -> bool:
	return not camera.is_position_behind(at) and Rect2(Vector2.ZERO, Vector2(size)).has_point(
		camera.unproject_position(at))


# The point of the road 3 tiles past the player's car, at a car's height.
func _ahead(session: RaceSession) -> Vector3:
	var track: RallyTrack = session.sim.track
	var car: RallyCar = session.sim.cars["you"]
	var p := track.point_at(car.race_distance(track) + 3.0)
	return Map.to_world(track, p.x, p.y) + Vector3.UP * 0.5


func _drive_a_lap(speed: float, size: Vector2i, track_id: String) -> Lap:
	var world := await _world(size)
	var options := Options.new()
	options.car_speed = speed
	options.track_id = track_id
	var session := RaceSession.new(options, 1)
	var script := RallyDriver.new("you", 1.0, 99)
	var you: RallyCar = session.sim.cars["you"]
	var lap := Lap.new()
	world.update(session)
	var yaw := _yaw(world.camera)
	while you.laps_completed < 1 and lap.steps < 4000:
		session.advance(FRAME_S, script.steer(session.sim))
		world.update(session)
		lap.steps += 1
		var turn := angle_difference(yaw, _yaw(world.camera))
		yaw = _yaw(world.camera)
		lap.most_turn = maxf(lap.most_turn, absf(turn))
		lap.turned += turn
		var car: Node3D = world.cars["you"]
		if you.airborne():
			lap.jump_steps += 1
		if not _seen(world.camera, car.global_position + Vector3.UP, size):
			lap.car_outside += 1
		if not _seen(world.camera, _ahead(session), size):
			lap.road_outside += 1
	return lap


func _judge(lap: Lap, track_id: String, what: String) -> void:
	check(lap.steps < 4000, what + ": the lap was not finished")
	var limit := deg_to_rad(MOST_TURN_DEG_S) * FRAME_S + 0.0001
	check(lap.most_turn <= limit, "%s: turned %.3f deg in a step, limit %.3f" % [what, rad_to_deg(lap.most_turn),
		rad_to_deg(limit)])
	check(absf(lap.turned) > LEAST_TURN[track_id], "%s: the camera turned only %.2f rad in a lap" % [what,
		lap.turned])
	eq(lap.car_outside, 0, what + ": steps with the car out of view")
	eq(lap.road_outside, 0, what + ": steps with the road ahead out of view")


func test_a_lap_at_the_usual_speed_is_calm_and_keeps_car_and_road_in_view() -> void:
	for track_id: String in ["loop_a", "loop_b"]:
		_judge(await _drive_a_lap(1.0, Vector2i(956, 440), track_id), track_id, "speed 1 on " + track_id)
		unmount()


func test_a_lap_at_the_top_speed_is_calm_and_keeps_car_and_road_in_view() -> void:
	for track_id: String in ["loop_a", "loop_b"]:
		_judge(await _drive_a_lap(5.0, Vector2i(1280, 800), track_id), track_id, "speed 5 on " + track_id)
		unmount()


func test_the_camera_stays_put_when_the_car_steers_or_moves_across_the_road() -> void:
	var world := await _world(Vector2i(956, 440))
	var session := RaceSession.new(Options.new(), 1)
	world.update(session)
	var before := world.camera.global_transform
	var car: RallyCar = session.sim.cars["you"]
	car.heading += 1.0
	# The start straight runs up the board, so a step along x is across the road and no further along. The lone
	# player's lane is 0.4 left of the middle, and this is 0.4 right of it.
	car.x += 0.8
	session.sim.time_s += 1.0
	world.update(session)
	check(world.camera.global_transform.is_equal_approx(before), "camera moved from %s to %s" % [before,
		world.camera.global_transform])


func test_the_car_stays_in_view_at_the_top_of_a_jump() -> void:
	var size := Vector2i(956, 440)
	var world := await _world(size)
	var session := RaceSession.new(Options.new(), 1)
	var car: RallyCar = session.sim.cars["you"]
	# Just past the lip of the track's first ramp.
	var p := session.sim.track.point_beside(session.sim.track.ramps[0].lip_progress + 0.4, -0.5)
	car.x = p.x
	car.y = p.y
	car.take_off(1.0, 0.5)
	world.update(session)
	var body: Node3D = world.cars["you"]
	check(body.position.y > 2.0, "not in the air")
	check(_seen(world.camera, body.global_position + Vector3.UP * 2.0, size), "driver out of view in the jump")
