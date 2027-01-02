## The player's whole car (body, driver, pointer, wheels and key) stays on the screen in Near and Far: from the start
## grid over a lap of loop_b, at every car speed, view, tilt and screen. The HUD is another file's rule.
extends "res://tests/above_view_case.gd"

const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RecordedOptions := preload("res://tests/recorded_options.gd")

const FRAME_S := 1.0 / 60.0
const TILTS: Array[float] = [45.0, 50.0, 80.0]
## Every third picture: at the fastest speed a car moves under a third of a tile between two of them.
const EVERY := 3


func _over_edges(box: Rect2, size: Vector2) -> Dictionary[String, float]:
	return {"top": -box.position.y, "left": -box.position.x, "bottom": box.end.y - size.y, "right": box.end.x - size.x}


# Keeps, for each case, how many pictures broke it and by how many pixels at worst.
func _judge_edges(world: RaceWorld, what: String, faults: Dictionary) -> void:
	var seen := Outline.seen(world.camera, _outline.parts(world))
	var all := Outline.around(seen[0])
	for outline in seen:
		all = all.merge(Outline.around(outline))
	for size: Vector2i in SCREENS:
		var over := _over_edges(Outline.to_pixels(Vector2(size)) * all, Vector2(size))
		for edge: String in over:
			if over[edge] > 0.0:
				var key := "%s %dx%d over the %s" % [what, size.x, size.y, edge]
				var was: Vector2 = faults.get(key, Vector2.ZERO)
				faults[key] = Vector2(was.x + 1.0, maxf(was.y, over[edge]))


func _check_lap(speed: float) -> void:
	var world := RaceWorld.new()
	await mount(world, SCREENS[0])
	var options := RecordedOptions.make()
	options.car_speed = speed
	# A seed whose lap from the grid takes a ramp (3; with 2 the car passes both on the other half at speed 1).
	var session := RaceSession.new(options, 3)
	var script := RallyDriver.new("you", 1.0, 99)
	var you: RallyCar = session.sim.cars["you"]
	var faults := {}
	var steps := 0
	var jumps := 0
	world.update(session)
	while you.laps_completed < 1 and steps < 4000:
		if steps % EVERY == 0:
			jumps += int(you.airborne())
			for view: CameraAbove.View in [CameraAbove.View.NEAR, CameraAbove.View.FAR]:
				for tilt in TILTS:
					world.set_camera_view(view, tilt)
					_judge_edges(world, "%s %d %s" % [CameraAbove.View.keys()[view], tilt,
						"air" if you.airborne() else "ground"], faults)
		session.advance(FRAME_S, script.steer(session.sim))
		world.update(session)
		steps += 1
	check(steps < 4000, "the lap at speed %d was not finished" % speed)
	# At the fastest speed this driver's lap takes no ramp.
	check(speed > 2.0 or jumps > 0, "no picture in the air at speed %d" % speed)
	var lines: Array[String] = []
	for key: String in faults:
		var found: Vector2 = faults[key]
		lines.append("%s: %d pictures, %.0f px" % [key, found.x, found.y])
	eq(lines, [] as Array[String], "off the screen at speed %d" % speed)


func test_the_whole_car_stays_on_screen_from_the_grid_over_a_lap_at_speed_1() -> void:
	await _check_lap(1.0)


func test_the_whole_car_stays_on_screen_from_the_grid_over_a_lap_at_speed_2() -> void:
	await _check_lap(2.0)


func test_the_whole_car_stays_on_screen_from_the_grid_over_a_lap_at_speed_5() -> void:
	await _check_lap(5.0)
