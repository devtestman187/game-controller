## The measure the lap tests of the views from above go by (test_rally_view_above_lap.gd): the screens are worked out as
## the camera draws them, and the HUD is met by what is drawn of the car, not by a box round it.
extends "res://tests/above_view_case.gd"

const CameraAbove := preload("res://scripts/race/race_camera_above.gd")


# The race as it starts, seen Near at 50 degrees.
func _start() -> RaceWorld:
	var world := RaceWorld.new()
	await mount(world, SCREENS[0])
	world.update(RaceSession.new(Options.new(), 1))
	world.set_camera_view(CameraAbove.View.NEAR, 50.0)
	return world


# The box round a part's own points, as the engine puts them on the screen.
func _drawn(world: RaceWorld, part: Outline.Part) -> Rect2:
	var out := Rect2(world.camera.unproject_position(part.at * part.points[0]), Vector2.ZERO)
	for point in part.points:
		out = out.expand(world.camera.unproject_position(part.at * point))
	return out


# What is counted for a screen with only these covers.
func _counted(world: RaceWorld, covers: Dictionary[String, Rect2]) -> Array:
	var screen := Screen.new()
	screen.size = Vector2(SCREENS[0])
	for name: String in covers:
		_cover(screen, name, covers[name])
	var faults := {}
	_judge(world, (world.cars["you"] as Node3D).position, [screen], "start", faults)
	return faults.keys()


func test_the_screens_are_worked_out_as_the_camera_draws_them() -> void:
	var world := RaceWorld.new()
	await mount(world, SCREENS[0])
	world.update(RaceSession.new(Options.new(), 1))
	for point: Vector3 in [Vector3.ZERO, Vector3(3, 1, -5), Vector3(-8, 0, 4)]:
		var want := world.camera.unproject_position(point)
		var got := _on_screen(world.camera, point, Vector2(SCREENS[0]))
		check(got.distance_to(want) < 0.5, "%s: got %s, want %s" % [point, got, want])


func test_each_part_of_the_car_is_outlined_where_the_engine_draws_its_points() -> void:
	var world := await _start()
	var parts := _outline.parts(world)
	var seen := Outline.seen(world.camera, parts)
	# Body, driver, pointer, the truck's six wheels and the key: the blue player is a bear.
	eq(parts.size(), 10, "parts of the car")
	for i in parts.size():
		var want := _drawn(world, parts[i])
		var got := Outline.around(Outline.to_pixels(Vector2(SCREENS[0])) * seen[i])
		check(got.position.distance_to(want.position) < 0.5 and got.end.distance_to(want.end) < 0.5,
			"%s: got %s, want %s" % [parts[i].name, got, want])
	# The wheels and the key stand where the car holds them: the truck's axles, each wheel 0.86 of 0.55 high.
	var car := (world.cars["you"] as Node3D).transform
	var held: Array[Vector3] = []
	for z: float in [-1.38, 0.55, 1.5]:
		held.append_array([Vector3(-0.97, 0.473, z), Vector3(0.97, 0.473, z)])
	held.append(Vector3(0, 1.0, 2.25))
	for i in held.size():
		var part := parts[3 + i]
		check(part.at.origin.distance_to(car * held[i]) < 0.001, "%s at %s, want %s" % [part.name, part.at.origin,
			car * held[i]])


func test_a_cover_on_the_pointer_counts_and_one_in_the_air_beside_the_car_does_not() -> void:
	var world := await _start()
	var pointer := world.cars["you"].get_node("Marker") as Node3D
	var middle := world.camera.unproject_position(pointer.global_position)
	var parts := _outline.parts(world)
	var whole := _drawn(world, parts[0])
	for part in parts:
		whole = whole.merge(_drawn(world, part))
	# The top left corner of the box round the whole car: no part's own box reaches it.
	var corner := Rect2(whole.position, Vector2(2, 2))
	for part in parts:
		check(not _drawn(world, part).intersects(corner), "%s is in the corner" % part.name)
	eq(_counted(world, {"pointer chip": Rect2(middle - Vector2(2, 2), Vector2(4, 4)), "corner chip": corner}),
		["start 956x440: car behind pointer chip"], "covers met")


func test_an_arrow_covers_its_disc_and_not_the_corners_of_its_box() -> void:
	var world := await _start()
	var parts := _outline.parts(world)
	var whole := _drawn(world, parts[0])
	for part in parts:
		whole = whole.merge(_drawn(world, part))
	# A box of 100 px whose corner reaches 8 px into the car's box: its disc ends 100 / 2 * (sqrt 2 - 1) = 20 px
	# short of that corner on each diagonal, more than the 8 * sqrt 2 = 11 px reached.
	var box := Rect2(whole.position - Vector2(92, 92), Vector2(100, 100))
	eq(_counted(world, {"left arrow": box}), [], "the corner of an arrow's box")
	var pointer := world.cars["you"].get_node("Marker") as Node3D
	var over := Rect2(world.camera.unproject_position(pointer.global_position) - Vector2(50, 50), Vector2(100, 100))
	eq(_counted(world, {"left arrow": over}), ["start 956x440: car behind left arrow"], "an arrow over the pointer")
