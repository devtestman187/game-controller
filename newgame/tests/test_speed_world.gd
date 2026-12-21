## The speed scene's world and cars. Sizes here are written out by hand: the loop is a rounded rectangle of
## centerline half size 24 x 12 with corner radius 8, the road 6.4 wide, so one lap is 80 + 16 * PI units.
extends "res://tests/case.gd"

const Flags := preload("res://scripts/flags.gd")
const Speed := preload("res://scripts/speed.gd")
const ROAD_HALF := 3.2
const CAR_HALF := Vector2(1.2, 1.9)


func _scene(args: Array = [], size := Vector2i(1280, 800)) -> Speed:
	var scene: Speed = (load("res://scenes/speed.tscn") as PackedScene).instantiate()
	scene.set("flags", Flags.parse(PackedStringArray(args)))
	# Off before it enters the tree: real frames never move the scene, only the test does.
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	await mount(scene, size)
	return scene


## Signed distance of a ground point from the road's centerline.
func _off_center(p: Vector3) -> float:
	var q := Vector2(absf(p.x) - 16.0, absf(p.z) - 4.0)
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - 8.0


func _triangles(mesh: Mesh) -> int:
	var total := 0
	for s in (mesh as ArrayMesh).get_surface_count():
		var arrays := (mesh as ArrayMesh).surface_get_arrays(s)
		# No index array reads as an empty one.
		var index := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			index = arrays[Mesh.ARRAY_INDEX]
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var count := index.size() if index.size() > 0 else vertices.size()
		total += count / 3
	return total


func _node_triangles(node: Node) -> int:
	var total := 0
	if node is MeshInstance3D:
		total += _triangles((node as MeshInstance3D).mesh)
	for child in node.get_children():
		total += _node_triangles(child)
	return total


func _poses(scene: Speed) -> Array:
	var out := []
	for car: Node3D in scene.cars:
		out.append(car.global_transform)
	out.append(scene.rabbit.global_transform)
	for i in scene.wheels.multimesh.instance_count:
		out.append(scene.wheels.multimesh.get_instance_transform(i))
	return out


func test_eight_cars_each_with_a_driver() -> void:
	var scene := await _scene()
	eq(scene.cars.size(), 8, "cars")
	eq(scene.wheels.multimesh.instance_count, 32, "wheels")
	eq(scene.keys.multimesh.instance_count, 8, "wind-up keys")
	for car: Node3D in scene.cars:
		check(car.is_inside_tree(), "car in the tree")
		check(car.get_node_or_null("Driver") is MeshInstance3D, "driver on " + str(car.name))


func test_each_car_is_under_3000_triangles() -> void:
	var scene := await _scene()
	var wheel := _triangles(scene.wheels.multimesh.mesh)
	var key := _triangles(scene.keys.multimesh.mesh)
	for car: Node3D in scene.cars:
		var total := _node_triangles(car) + 4 * wheel + key
		check(total <= 3000, "%s has %d triangles" % [car.name, total])
		check(total >= 300, "%s has only %d triangles" % [car.name, total])


func test_window_run_stays_under_triangle_and_draw_limits() -> void:
	var out := []
	# The window run measures the renderer this test run asked for.
	var method := RenderingServer.get_current_rendering_method()
	var code := OS.execute(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"),
		"--rendering-method", method, "--script", "res://tests/measure_speed.gd"], out, true)
	var found := RegEx.create_from_string("MEASURE draws=(\\d+) prims=(\\d+) renderer=(\\w+)").search(
		"\n".join(PackedStringArray(out)))
	eq(code, 0, "window run exit code")
	check(found != null, "window run printed its counts")
	if found == null:
		return
	eq(found.get_string(3), method, "renderer of the window run")
	var draws := found.get_string(1).to_int()
	var prims := found.get_string(2).to_int()
	print(found.get_string(0))
	check(draws <= 150, "draws %d over 150" % draws)
	check(prims <= 60000, "triangles %d over 60000" % prims)
	# A run that drew nothing must not pass: 8 cars of at least 300 triangles, each its own draw.
	check(draws >= 10, "draws %d: nothing was drawn" % draws)
	check(prims >= 2400, "triangles %d: nothing was drawn" % prims)


func test_cars_stay_on_the_road_for_a_whole_lap_except_in_a_jump() -> void:
	var scene := await _scene()
	var turned: Array[float] = []
	var last: Array[float] = []
	var jumps: Array[int] = []
	var air := 0
	var samples := 0
	var worst := 0.0
	turned.resize(8)
	last.resize(8)
	jumps.resize(8)
	# 14 s: a lap (130 units) at any speed from 10 units a second up.
	for step in 14 * 30 + 1:
		scene.set_time(step / 30.0)
		for i in 8:
			var car: Node3D = scene.cars[i]
			var at := car.global_position
			var angle := atan2(at.z, at.x)
			if step > 0:
				turned[i] += angle_difference(last[i], angle)
			last[i] = angle
			samples += 1
			if scene.airborne(i):
				air += 1
				jumps[i] += 1
				continue
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var p := car.global_transform * Vector3(corner.x * CAR_HALF.x, 0.0, corner.y * CAR_HALF.y)
				worst = maxf(worst, absf(_off_center(p)))
	check(worst <= ROAD_HALF, "a car corner is %.2f from the centerline, road half width %.1f" % [worst, ROAD_HALF])
	for i in 8:
		check(turned[i] >= TAU, "car %d drove %.2f rad, less than a lap" % [i, turned[i]])
		check(jumps[i] > 0, "car %d never jumped" % i)
	check(air < samples / 5, "airborne %d of %d samples" % [air, samples])


func test_a_jumping_car_is_high_and_over_the_road() -> void:
	var scene := await _scene()
	var highest := 0.0
	for step in 14 * 30:
		scene.set_time(step / 30.0)
		for i in 8:
			if scene.airborne(i):
				var at: Vector3 = scene.cars[i].global_position
				highest = maxf(highest, at.y)
				check(absf(_off_center(at)) <= ROAD_HALF, "jump leaves the road at %s" % at)
				check(absf(at.x) <= 16.0, "jump reaches a corner at %s" % at)
	check(highest >= 2.0, "highest jump %.2f" % highest)


func test_the_same_time_gives_the_same_picture() -> void:
	var one := await _scene()
	one.set_time(37.5)
	var want := _poses(one)
	var two := await _scene()
	for t: float in [3.0, 90.0, 12.25, 37.5]:
		two.set_time(t)
	eq(_poses(two), want, "poses at 37.5 s")
	two.set_time(38.0)
	check(_poses(two)[0] != want[0], "car 0 moved in half a second")


func test_the_whole_loop_is_in_view() -> void:
	for size: Vector2i in SIZES + [Vector2i(844, 390)]:
		var scene := await _scene([], size)
		var outside := 0
		for x: float in [-27.2, -16.0, 0.0, 16.0, 27.2]:
			for z: float in [-15.2, -4.0, 4.0, 15.2]:
				# The four extreme corners of the bounding box are off the rounded road.
				if absf(x) > 20.0 and absf(z) > 10.0:
					continue
				var p: Vector2 = scene.camera.unproject_position(Vector3(x, 0, z))
				if not Rect2(Vector2.ZERO, Vector2(size)).has_point(p):
					outside += 1
		eq(outside, 0, "road points outside the screen at %s" % size)
		var left: Vector2 = scene.camera.unproject_position(Vector3(-27.2, 0, 0))
		var right: Vector2 = scene.camera.unproject_position(Vector3(27.2, 0, 0))
		var top: Vector2 = scene.camera.unproject_position(Vector3(0, 0, -15.2))
		var bottom: Vector2 = scene.camera.unproject_position(Vector3(0, 0, 15.2))
		var filled := maxf((right.x - left.x) / size.x, (bottom.y - top.y) / size.y)
		check(filled >= 0.75, "the loop fills only %.2f of %s" % [filled, size])
		unmount()


func test_shadows_msaa_and_scale_flags_are_applied() -> void:
	var scene := await _scene()
	eq(scene.sun.shadow_enabled, true, "shadows on by default")
	eq(scene.get_viewport().msaa_3d, Viewport.MSAA_2X, "default msaa")
	unmount()
	scene = await _scene(["--shadows=0", "--msaa=4", "--scale=0.5"])
	eq(scene.sun.shadow_enabled, false, "--shadows=0")
	eq(scene.get_viewport().msaa_3d, Viewport.MSAA_4X, "--msaa=4")
	eq(scene.get_viewport().scaling_3d_scale, 0.5, "--scale=0.5")
	var viewport := scene.get_viewport()
	scene.get_parent().remove_child(scene)
	eq(viewport.msaa_3d, Viewport.MSAA_DISABLED, "msaa put back when the scene leaves")
	eq(viewport.scaling_3d_scale, 1.0, "scale put back when the scene leaves")
	scene.free()


func test_finished_is_sent_once_when_the_seconds_are_over() -> void:
	# Every real frame is slow while the scene loads, so any real time that reaches the scene shows up below.
	var stall := func() -> void: OS.delay_msec(150)
	tree.process_frame.connect(stall)
	var scene := await _scene(["--seconds=2"])
	tree.process_frame.disconnect(stall)
	eq(scene.time, 0.0, "scene time before the test moves it")
	var sent := [0]
	scene.finished.connect(func() -> void: sent[0] += 1)
	scene.advance(1.9)
	eq(sent[0], 0, "not before the time")
	scene.advance(0.2)
	scene.advance(5.0)
	eq(sent[0], 1, "once")
