## The bursts use the wide screen around the close board, and the windmill has a little light of its own at dusk.
extends "res://tests/celebration_case.gd"

const Picture := preload("res://tests/test_shape_reveal_picture.gd")
const ToyModel := preload("res://scripts/shape/models/toy_model.gd")

const SCREENS: Array[Vector2i] = [Vector2i(956, 440),Vector2i(1280, 800), Vector2i(1920, 1080)]
## The board is 80 units wide around its middle.
const BOARD_EDGE := 40.0
## Reaches before this change: what "bigger" is measured against.
const OLD_REACH: Array[float] = [19.0, 15.0, 18.0]
## How far each burst's sparks go left and right of its middle, times its reach: a ball 1.07; the ring 1.31 and 1.27.
const LEFT: Array[float] = [1.07, 1.31, 1.07]
const RIGHT: Array[float] = [1.07, 1.27, 1.07]
## Samples a side over a burst's disc.
const SAMPLES := 40


func _on(puzzle: String, size: Vector2i) -> Player:
	var player := await _ending(puzzle)
	(player.scene.get_viewport() as SubViewport).size = size
	await settle()
	player.scene._layout()
	return player


func _places(scene: Scene) -> PackedVector4Array:
	var paint := scene.celebration.reveal.fireworks.material_override as ShaderMaterial
	return paint.get_shader_parameter("place")


func _on_screen(scene: Scene, stage: Vector2) -> Vector2:
	var middle := Constants.BOARD.get_center()
	return scene.view.camera.unproject_position(Vector3(middle.x + stage.x, 0.0, middle.y - stage.y))


func _check_on_screen(scene: Scene, n: int, what: String, with_top := true) -> void:
	var place := _places(scene)[n]
	var screen := Rect2(Vector2.ZERO, Vector2((scene.get_viewport() as SubViewport).size))
	var points: Array[Vector2] = [Vector2(-LEFT[n], 0), Vector2(RIGHT[n], 0)]
	if with_top:
		points.append(Vector2(0, 1.07))
	for point in points:
		var shown := _on_screen(scene, Vector2(place.x, place.y) + point * place.w)
		check(screen.has_point(shown), "%s burst %d: %s on %s" % [what, n, shown, screen.size])


func test_the_bursts_stay_on_the_screen_at_every_size() -> void:
	for size in SCREENS:
		var player := await _on("windmill", size)
		# 48 steps of 0.0625 s are 3 s: the view is closest.
		player.wait(48)
		for n in 3:
			_check_on_screen(player.scene, n, str(size))
		# 5.25 s: the gold one's last moment, on the way home. Its top has sunk far down by then.
		player.wait(36)
		_check_on_screen(player.scene, 2, "%s gliding home" % size, false)
		unmount()


func test_the_bursts_open_bigger_and_wider_than_the_board() -> void:
	for size: Vector2i in [SCREENS[0], SCREENS[2]]:
		var player := await _on("windmill", size)
		var at := _places(player.scene)
		for n in 3:
			check(at[n].w > OLD_REACH[n], "%s burst %d reaches %.1f" % [size, n, at[n].w])
		check(at[0].x - at[0].w < -BOARD_EDGE - 10.0, "%s pink reaches past the board: %s" % [size, at[0]])
		# The sun's stalk stands 24 units right of the middle, the sails end 13 right and the hub is at (-5, 11). The
		# board is the picture alone, so the closest view ends about 38 units above the middle and the gold one, of
		# reach 19, opens at 16 or more.
		check(at[1].x >= 36.0, "%s blue right of the stalk: %s" % [size, at[1]])
		check(at[2].y >= 16.0 and at[2].x - at[2].w >= 9.0, "%s gold high and clear of the hub: %s" % [size, at[2]])
		unmount()


func test_at_most_a_quarter_of_the_blue_burst_is_behind_the_picture() -> void:
	var boxes := Picture.new()
	for puzzle: String in ["windmill", "robot"]:
		for size in SCREENS:
			var player := await _on(puzzle, size)
			player.wait(56)
			var reveal := player.scene.celebration.reveal
			var box: AABB = boxes._pieces_box(reveal) if reveal.model == null else boxes._model_box(reveal.model)
			var place := _places(player.scene)[1]
			var middle := reveal.fireworks.burst_at()[1]
			var disc := 0
			var covered := 0
			for i in SAMPLES * SAMPLES:
				var way := Vector2(i % SAMPLES, i / SAMPLES) / (SAMPLES - 1.0) * 2.0 - Vector2.ONE
				if way.length() > 1.0:
					continue
				var p := Vector2(middle.x, middle.z) + way * place.w * 1.07
				disc += 1
				covered += int(p.x > box.position.x and p.x < box.end.x and p.y > box.position.z and p.y < box.end.z)
			check(covered <= disc / 4, "%s %s: %d of %d covered" % [puzzle, size, covered, disc])
			# Behind the toy: its lit windows stand well over the sparks, which fly up to 1 over their stage.
			if reveal.model != null:
				var lowest := _lowest_window(reveal.model)
				check(lowest > middle.y + 1.0, "%s: windows from %.1f, sparks at %.1f" % [puzzle, lowest, middle.y])
			unmount()


## The height of the windmill's lowest window corner; windows are the corners that glow fully.
func _lowest_window(model: ToyModel) -> float:
	var toy := model.get_node("Toy") as MeshInstance3D
	var arrays := (toy.mesh as ArrayMesh).surface_get_arrays(0)
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var flags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var lowest := INF
	for i in corners.size():
		if flags[i].y > 0.9:
			lowest = minf(lowest, (toy.global_transform * corners[i]).y)
	return lowest


func test_the_toys_tint_follows_the_new_places() -> void:
	var player := await _on("windmill", SCREENS[0])
	var reveal := player.scene.celebration.reveal
	var at: PackedVector3Array = reveal.model.material.get_shader_parameter("burst_at")
	var place := _places(player.scene)[1]
	var middle := Constants.BOARD.get_center()
	check(at[1].is_equal_approx(Vector3(middle.x + place.x, 3.0, middle.y - place.y)), "tint from %s, burst %s" % [at[1], place])
	check(place.x > 30.0, "a new place: %s" % place)


func test_the_windmill_has_a_fifth_of_the_boats_own_light_at_dusk_and_none_by_day() -> void:
	var player := await _on("windmill", SCREENS[0])
	var paint := player.scene.celebration.reveal.model.material
	eq(paint.get_shader_parameter("own_light"), 0.0, "by day")
	player.wait(48)
	eq(paint.get_shader_parameter("own_light"), 1.0, "at dusk")
	# The boat's pieces shine 0.11 + 0.4 of their own luminance; a fifth of that.
	check(is_equal_approx(paint.get_shader_parameter("own_least"), 0.022), "floor")
	check(is_equal_approx(paint.get_shader_parameter("own_share"), 0.08), "share")
	# 96 steps are 6 s.
	player.wait(48)
	eq(paint.get_shader_parameter("own_light"), 0.0, "day again")
