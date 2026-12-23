## The ending's fireworks: one draw, moved by one number from the script, evening colors only, inside the picture.
## The stage is x right, y up, z toward the viewer; the game turns it flat on the board, around the board's middle.
extends "res://tests/case.gd"

const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")
const Fit := preload("res://scripts/shape/shape_fit.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Library := preload("res://tools/puzzle_library.gd")
const SHADER_FILE := "res://scripts/shape/shape_fireworks.gdshader"
## The board Rect2(16, 13, 80, 72) has its middle at (56, 49).
const MIDDLE := Vector3(56, 0, 49)
## The game's camera: straight down from 100, near 1, far 130.
const CAMERA_HEIGHT := 100.0
## Phones first, then tablet, TV and an old tablet.
const VIEWS: Array[Vector3i] = [Vector3i(956, 440, 1), Vector3i(844, 390, 1), Vector3i(640, 356, 1),
	Vector3i(1280, 800, 0), Vector3i(1920, 1080, 0), Vector3i(1024, 768, 0)]


func _paint(node: MultiMeshInstance3D) -> ShaderMaterial:
	return node.material_override as ShaderMaterial


func _places(node: Fireworks) -> PackedVector4Array:
	var value: Variant = _paint(node).get_shader_parameter("place")
	if value is PackedVector4Array:
		return value
	return PackedVector4Array()


## Mounted under a parent that lays the stage flat on the board, as the game will.
func _on_the_board() -> Fireworks:
	var stand := Node3D.new()
	stand.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), MIDDLE)
	var out := Fireworks.new()
	stand.add_child(out)
	await mount(stand, Vector2i(100, 100))
	return out


func _windmill() -> Puzzle:
	for puzzle: Puzzle in Library.read("res://data/shape").puzzles:
		if puzzle.id == "windmill":
			return puzzle
	return null


## The part of the field a screen shows left of where the end card stands (the tray's place).
func _open_field(puzzle: Puzzle, row: Vector3i) -> Rect2:
	var view := Vector2(row.x, row.y)
	var layout := Fit.of(puzzle, view, Rect2(Vector2.ZERO, view), row.z == 1).layout
	var from := -layout.origin / layout.px_per_unit
	var to := (view - layout.origin) / layout.px_per_unit
	var card := (layout.tray.position.x - layout.origin.x) / layout.px_per_unit
	return Rect2(from, Vector2(card - from.x, to.y - from.y))


func test_all_sparks_are_one_multimesh_and_one_draw() -> void:
	var node := Fireworks.new()
	# Balls of 116 and 46, 100, 96; a ring of 46; each of 3 a rocket, a core and 26 bits of litter; 64 crackles.
	eq(node.multimesh.instance_count, 116 + 46 + 100 + 46 + 96 + 3 * (2 + 26) + 64, "sparks")
	eq(node.get_child_count(), 0, "no second node to draw")
	check(node.multimesh.mesh != null and node.multimesh.mesh.get_surface_count() == 1, "one surface")
	eq(node.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow draw")
	node.free()


func test_bursts_are_at_least_half_a_second_apart() -> void:
	var node := Fireworks.new()
	var places := _places(node)
	eq(places.size(), 3, "fireworks")
	var opens: Array[float] = []
	for place in places:
		opens.append(place.z)
	opens.sort()
	for i in range(1, opens.size()):
		check(opens[i] - opens[i - 1] >= 0.5, "gap %.2f s" % (opens[i] - opens[i - 1]))
	node.free()


func test_no_more_than_three_bursts_open_within_one_second() -> void:
	# WCAG 2.3.1 allows three flashes a second, and each opening is one.
	for from in Fireworks.PLACES:
		var opens := 0
		for place in Fireworks.PLACES:
			if place.z >= from.z and place.z <= from.z + 1.0:
				opens += 1
		check(opens <= 3, "%d open within 1 s from %.2f s" % [opens, from.z])


## The shader's lines, without their comments, that hold the text.
func _lines_with(text: String) -> Array[String]:
	var out: Array[String] = []
	for line in FileAccess.get_file_as_string(SHADER_FILE).split("\n"):
		var code := line.get_slice("//", 0)
		if code.contains(text):
			out.append(code.strip_edges())
	return out


func test_grains_and_stars_blink_at_most_three_times_a_second() -> void:
	var node := Fireworks.new()
	# Lowest and highest rate, in blinks a second.
	for name: String in ["grain_hz", "star_hz"]:
		var value: Variant = _paint(node).get_shader_parameter(name)
		check(value is Vector2, "%s is given by the script: %s" % [name, value])
		if value is Vector2:
			var rate: Vector2 = value
			check(rate.x > 0.0 and rate.x <= rate.y and rate.y <= 3.0, "%s %s" % [name, rate])
	# The grains' and the stars' lines use these rates, and nothing else reads "now". Two faster clocks run on a
	# spark's own age and are known: the rocket's litter (30 a second) and the crackle's short glints.
	var grains := _lines_with("float flick =")
	check(grains.size() == 1 and grains[0].contains("grain_hz"), "the grains' line: %s" % [grains])
	var stars := _lines_with("float beat =")
	check(stars.size() == 1 and stars[0].contains("star_hz"), "the stars' line: %s" % [stars])
	var clocked := _lines_with("now").filter(func(line: String) -> bool:
		return not line.begins_with("uniform") and not line.begins_with("float t = now - where.z"))
	eq(clocked, grains, "lines that read the time")
	node.free()


func test_nothing_is_drawn_before_the_first_rocket_or_after_the_last_spark() -> void:
	var node := Fireworks.new()
	# The first rocket climbs 0.62 s and opens at 2.1: it starts at 1.48. The last burst opens at 3.34 and its
	# sparks live 1.9 s at most: 5.24.
	for row: Vector2 in [Vector2(0.0, 0), Vector2(1.47, 0), Vector2(1.49, 1), Vector2(3.0, 1), Vector2(5.23, 1),
			Vector2(5.25, 0), Vector2(60.0, 0)]:
		node.set_time(row.x)
		eq(node.visible, row.y == 1.0, "drawn at %.2f s" % row.x)
	node.free()


func test_setting_the_time_sets_one_number_and_builds_nothing() -> void:
	var node := Fireworks.new()
	var sparks := node.multimesh
	var mesh := sparks.mesh
	node.set_time(2.5)
	eq(_paint(node).get_shader_parameter("now"), 2.5, "the shader's time")
	var objects := Performance.get_monitor(Performance.OBJECT_COUNT)
	for i in 100:
		node.set_time(i * 0.06)
	eq(Performance.get_monitor(Performance.OBJECT_COUNT), objects, "objects after 100 pictures")
	check(node.multimesh == sparks and sparks.mesh == mesh, "the same sparks")
	# A skip goes back and forth: the number follows.
	node.set_time(1.6)
	eq(_paint(node).get_shader_parameter("now"), 1.6, "an earlier time again")
	node.free()


func test_the_shader_has_no_clock_of_its_own_and_no_day_colors() -> void:
	var code := ""
	for line in FileAccess.get_file_as_string(SHADER_FILE).split("\n"):
		code += line.get_slice("//", 0) + "\n"
	check(code.contains("uniform float now"), "takes its time from the script")
	check(RegEx.create_from_string("\\bTIME\\b").search(code) == null, "no TIME")
	check(not code.contains("daylight"), "no day look")
	var node := Fireworks.new()
	var first: Variant = _paint(node).get_shader_parameter("paint_a")
	# The evening colors: pink #ff2650, blue #12b8ff, gold #ff9a1c.
	eq(first, PackedVector3Array([Vector3(1.0, 38.0 / 255.0, 80.0 / 255.0), Vector3(18.0 / 255.0, 184.0 / 255.0, 1.0),
		Vector3(1.0, 154.0 / 255.0, 28.0 / 255.0)]), "evening colors")
	node.free()


func test_the_ring_stays_inside_the_picture_left_of_the_end_card() -> void:
	var node := await _on_the_board()
	var places := _places(node)
	eq(places.size(), 3, "fireworks")
	if places.size() != 3:
		return
	var ring := places[1]
	# The ring: 46 sparks at 1.38 x (1.015 at most) the reach, braked to 0.98 of it by the end of their life.
	var radius := ring.w * 1.38 * 1.015 * 0.98
	# Tilted 1.12 toward the viewer and 0.42 sideways, a point at angle a lies at
	# x = 0.913 cos a - 0.178 sin a, y = 0.408 cos a + 0.398 sin a, times 1 + 0.09 sin a for its depth:
	# x from -0.946 to 0.920, y from -0.534 to 0.606. It sinks 7.4 in its 1.45 s. A spark's dot is 0.3 wide.
	var low := Vector3(ring.x - 0.946 * radius - 0.3, ring.y - 0.534 * radius - 7.4 - 0.3, 0.0)
	var high := Vector3(ring.x + 0.920 * radius + 0.3, ring.y + 0.606 * radius + 0.3, 0.0)
	var a := node.global_transform * low
	var b := node.global_transform * high
	var puzzle := _windmill()
	for row in VIEWS:
		var open := _open_field(puzzle, row)
		# Up on the stage is up on the screen: the field's y grows downward.
		var box := Rect2(Vector2(a.x, b.z), Vector2(b.x - a.x, a.z - b.z))
		check(open.encloses(box), "%dx%d: ring %s in %s" % [row.x, row.y, box, open])


func test_every_ball_opens_inside_the_picture() -> void:
	var node := await _on_the_board()
	var places := _places(node)
	eq(places.size(), 3, "fireworks")
	var puzzle := _windmill()
	for i in places.size():
		# A ball's widest spark: 1.06 x the reach, and 1.006 for the depth.
		var radius := places[i].w * 1.06 * 1.006
		var middle := node.global_transform * Vector3(places[i].x, places[i].y, 0.0)
		var box := Rect2(middle.x - radius, middle.z - radius, 2.0 * radius, 2.0 * radius)
		for row in VIEWS:
			var open := _open_field(puzzle, row)
			check(open.encloses(box), "%dx%d burst %d: %s in %s" % [row.x, row.y, i, box, open])


func test_the_culling_box_covers_all_sparks_under_a_turned_parent() -> void:
	var node := await _on_the_board()
	var places := _places(node)
	eq(places.size(), 3, "fireworks")
	var box := node.custom_aabb
	for place in places:
		# The widest burst is the ring's firework (1.40 x the reach); the largest card is 4.7.
		var out := place.w * 1.41 + 4.7
		check(box.has_point(Vector3(place.x - place.w * 1.07 - 2.3, place.y + place.w * 1.07 + 2.3, 1.0)),
			"top left of %s in %s" % [place, box])
		check(box.position.y <= -38.0 - 2.3, "the rockets' start at -38")
		check(box.end.x >= minf(place.x + out, place.x + place.w * 1.3 + 2.3), "right of %s" % place)
	# Sparks fly at 0.2 to 1.0 above the stage.
	check(box.position.z <= 0.2 and box.end.z >= 1.0, "depth %s" % box)
	var world := node.global_transform * box
	var nearest := CAMERA_HEIGHT - world.end.y
	var farthest := CAMERA_HEIGHT - world.position.y
	check(nearest >= 1.0 and farthest <= 130.0, "from %.1f to %.1f before the camera" % [nearest, farthest])


func test_the_bursts_places_are_given_in_the_world() -> void:
	var node := await _on_the_board()
	var places := _places(node)
	var spots := node.burst_at()
	eq(spots.size(), 3, "spots")
	for i in mini(spots.size(), places.size()):
		# Turned flat: stage x stays, stage up becomes the world's -z.
		var want := Vector3(56.0 + places[i].x, 0.0, 49.0 - places[i].y)
		check(spots[i].is_equal_approx(want), "burst %d: got %s, want %s" % [i, spots[i], want])


func test_the_tint_on_the_windmill_flares_and_fades() -> void:
	var node := Fireworks.new()
	var pink := Vector3(1.0, 38.0 / 255.0, 80.0 / 255.0)
	# 0.1 s after the pink ball opens: 1.7 (1 - e^-1.4) e^-0.23 = 1.7 x 0.753403 x 0.794534 = 1.01762.
	var lights := node.burst_light(2.2, 1.0)
	check(lights[0].is_equal_approx(pink * 1.01762), "pink at dusk: %s" % lights[0])
	eq(lights[1], Vector3.ZERO, "blue has not opened")
	eq(lights[2], Vector3.ZERO, "gold has not opened")
	check(node.burst_light(2.2, 0.5)[0].is_equal_approx(pink * 0.50881), "half dusk, half tint")
	eq(node.burst_light(2.2, 0.0)[0], Vector3.ZERO, "none by day")
	eq(node.burst_light(1.0, 1.0)[0], Vector3.ZERO, "none before")
	# 1.0 s after gold opens: 1.7 x (1 - e^-14) x e^-2.3 = 0.17044; #ff9a1c.
	var gold := Vector3(1.0, 154.0 / 255.0, 28.0 / 255.0)
	check(node.burst_light(4.34, 1.0)[2].is_equal_approx(gold * 0.17044), "gold: %s" % node.burst_light(4.34, 1.0)[2])
	node.free()


func test_the_warm_up_stand_in_draws_one_spark_with_the_same_shader() -> void:
	var stand_in := Fireworks.warm_up_node()
	var node := Fireworks.new()
	var paint := stand_in.material_override as ShaderMaterial
	check(paint != null and paint.shader == _paint(node).shader, "the same shader")
	var small := stand_in.multimesh
	check(small != null and small.instance_count == 1, "one spark")
	if small != null:
		check(small.use_colors and small.use_custom_data, "the same numbers a spark")
		check(stand_in.visible, "it is drawn")
	stand_in.free()
	node.free()
