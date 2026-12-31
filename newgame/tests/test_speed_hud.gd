## The speed scene's HUD (lap, 8 heads in place order, one line), the final numbers and the size of the driver heads.
extends "res://tests/case.gd"

const Flags := preload("res://scripts/flags.gd")
const Readability := preload("res://tests/readability.gd")
const Speed := preload("res://scripts/speed.gd")
const Hud := preload("res://scripts/hud.gd")
const PHONE := Vector2i(844, 390)
## The player colors, written out: a driver's head is its car's color, lightened by 0.45.
const PLAYERS: Array[String] = ["#3494f3", "#f58703", "#8124bd", "#1acfbe", "#c8499d", "#f6c924", "#f20000",
	"#2a8448"]


func _scene(size: Vector2i, args: Array = []) -> Speed:
	var scene: Speed = (load("res://scenes/speed.tscn") as PackedScene).instantiate()
	scene.set("flags", Flags.parse(PackedStringArray(args)))
	await mount(scene, size)
	scene.set_process(false)
	return scene


func test_hud_and_final_numbers_are_readable_at_all_sizes() -> void:
	for size: Vector2i in SIZES:
		var scene := await _scene(size, ["--seconds=20"])
		scene.set_time(12.0)
		var racing: Dictionary = Readability.check(scene, Vector2(size))
		eq(racing.faults, [] as Array[String], "HUD at %s" % size)
		eq(racing.seen, 3, "HUD texts and Back at %s" % size)
		scene.advance(9.0)
		await settle()
		var done: Dictionary = Readability.check(scene, Vector2(size))
		eq(done.faults, [] as Array[String], "final numbers at %s" % size)
		check(done.seen >= 11, "%d texts with the final numbers at %s" % [done.seen, size])
		unmount()


func test_hud_shows_the_lap_and_the_heads_in_place_order() -> void:
	var scene := await _scene(PHONE)
	for t: float in [2.0, 31.0, 200.0]:
		scene.set_time(t)
		var order: Array[int] = scene.places()
		var shown: Array[int] = []
		for head: Hud.Head in scene.hud.heads:
			shown.append(head.car)
		eq(shown, order, "heads at %.0f s" % t)
		eq(scene.hud.lap_label.text, "Lap %d" % scene.lap(order[0]), "lap at %.0f s" % t)
	check(scene.lap(scene.places()[0]) > 5, "laps are not capped at 5")


func test_hud_heads_are_at_least_29_px_and_sit_inside_the_loop() -> void:
	for size: Vector2i in SIZES:
		var scene := await _scene(size)
		eq(scene.hud.heads.size(), 8, "heads")
		for head: Control in scene.hud.heads:
			check(minf(head.size.x, head.size.y) >= 29.0, "head %s at %s" % [head.size, size])
		var box: Rect2 = scene.hud.board.get_global_rect()
		for x in 5:
			for y in 5:
				var p := box.position + box.size * Vector2(x, y) / 4.0
				var from: Vector3 = scene.camera.project_ray_origin(p)
				var ray: Vector3 = scene.camera.project_ray_normal(p)
				var ground := from - ray * (from.y / ray.y)
				# Inner road edge: centerline half size 24 x 12, corner radius 8, road half width 3.2.
				var q := Vector2(absf(ground.x) - 16.0, absf(ground.z) - 4.0)
				var off := q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - 8.0
				check(off < -3.2, "the board covers the road at %s of %s" % [p, size])
		unmount()


func test_every_driver_head_is_at_least_29_px_on_a_phone() -> void:
	var scene := await _scene(PHONE)
	var heads: Array[PackedVector3Array] = []
	for i in 8:
		var mesh := (scene.cars[i].get_node("Driver") as MeshInstance3D).mesh as ArrayMesh
		var arrays := mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var want := Color(PLAYERS[i]).lightened(0.45)
		var points := PackedVector3Array()
		for v in vertices.size():
			var c := colors[v]
			if absf(c.r - want.r) + absf(c.g - want.g) + absf(c.b - want.b) < 0.02:
				points.append(vertices[v])
		check(points.size() > 100, "head of car %d found" % i)
		heads.append(points)
	var smallest := INF
	for step in 140:
		scene.set_time(step / 10.0)
		for i in 8:
			var driver: Node3D = scene.cars[i].get_node("Driver")
			var box := Rect2(scene.camera.unproject_position(driver.global_transform * heads[i][0]), Vector2.ZERO)
			for p in heads[i]:
				box = box.expand(scene.camera.unproject_position(driver.global_transform * p))
			smallest = minf(smallest, minf(box.size.x, box.size.y))
	print("HEAD smallest_px=%.1f at 844x390" % smallest)
	check(smallest >= 29.0, "smallest head %.1f px" % smallest)


func test_the_final_numbers_are_up_before_finished_and_name_the_renderer() -> void:
	var scene := await _scene(PHONE, ["--seconds=2"])
	var seen := []
	scene.finished.connect(func() -> void: seen.append(scene.find_child("SpeedPanel", true, false) != null))
	check(scene.find_child("SpeedPanel", true, false) == null, "no panel while running")
	scene.advance(2.1)
	eq(seen, [true], "panel up when finished is sent")
	var line: String = scene.final_line
	var method := RenderingServer.get_current_rendering_method()
	check(line.begins_with("SPEED-FINAL scene=speed "), line)
	check(line.contains(" renderer=%s/" % method), "renderer in use %s: %s" % [method, line])
	for key: String in [" sent=", " received=", " trip_ms=", " work_ms=4", " shadows=1"]:
		check(line.contains(key), "'%s' missing: %s" % [key, line])
	var text := ""
	for row: Label in scene.find_child("SpeedPanel", true, false).get_children():
		text += row.text + "\n"
	check(text.contains("sent ") and text.contains("received ") and text.contains("trip "), text)
	check(text.contains(method), text)
