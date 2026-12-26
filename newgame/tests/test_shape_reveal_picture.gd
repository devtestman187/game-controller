## No part, piece or burst leaves the picture, on a phone, a tablet and a TV, for every puzzle at every sampled time.
extends "res://tests/picture_case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")


## A screen alone keeps its model inside what the closest camera shows: beside a shelf the closest view is no wider
## than the picture needs.
func test_a_finished_round_keeps_the_model_in_the_closest_view() -> void:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.phone = true
	await mount(scene, Vector2i(956, 440))
	scene.set_process(false)
	scene.start(_puzzle("windmill"))
	for lie in scene.game.board.lies:
		lie.state = 4 # Locked: the picture is complete.
	for i in 3:
		scene._process(0.05)
	var reveal := scene.celebration.reveal
	if reveal == null or reveal.model == null:
		check(false, "no model in the ending")
		return
	reveal.pose(1.7)
	var box := _model_box(reveal.model)
	var shown := scene.view.close_shows()
	check(shown.grow(0.01).encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)),
		"model %s in %s" % [box, shown])


func test_the_windmill_and_its_trophy_stay_in_the_picture() -> void:
	var puzzle := _puzzle("windmill")
	for trophy: Color in [Color(0, 0, 0, 0), Color("#e84393")]:
		var reveal := await _reveal(puzzle, _done(puzzle), true, trophy)
		check(reveal.model != null, "a model")
		# As the game does on a screen alone: the model keeps to what both the round's view and the closest one show,
		# here of the narrowest screen.
		reveal.keep_in(_screen(puzzle, VIEWS[0]).intersection(_seen(puzzle, VIEWS[0], Reveal.LENGTH_S / 2.0)))
		_check_inside("windmill %s" % trophy.a, puzzle, _boxes(reveal))
		unmount()


func test_every_puzzle_without_a_model_stays_in_the_picture() -> void:
	for id in Loader.new().library_ids():
		var puzzle := _puzzle(id)
		var reveal := await _reveal(puzzle, _done(puzzle), false)
		_check_inside(id, puzzle, _boxes(reveal))
		unmount()


func test_the_bursts_open_inside_every_puzzles_picture() -> void:
	for id in Loader.new().library_ids():
		var puzzle := _puzzle(id)
		var reveal := await _reveal(puzzle, _done(puzzle), false)
		for row in VIEWS:
			reveal.frame(_view(row), _layout(puzzle, row).layout)
			var open := _open_field(puzzle, row)
			var places: PackedVector4Array = (reveal.fireworks.material_override as ShaderMaterial).get_shader_parameter(
				"place")
			var at := reveal.fireworks.burst_at()
			var size := reveal.fireworks.global_transform.basis.get_scale().x
			eq(at.size(), 3, "bursts")
			for n in at.size():
				# A ball's widest spark: 1.06 x its reach. The second one's ring, worked out in test_shape_fireworks, goes
				# 1.31 x left and 1.27 x right.
				var radius := places[n].w * 1.07 * size
				var box := Rect2(at[n].x - radius, at[n].z - radius, 2.0 * radius, 2.0 * radius)
				if n == 1:
					box.position.x = at[n].x - 1.31 * places[n].w * size
					box.size.x = 2.58 * places[n].w * size
				check(open.grow(0.01).encloses(box), "%s %dx%d burst %d: %s in %s" % [id, row.x, row.y, n, box, open])
			# A narrow picture makes the fireworks smaller in the world, but the zoom keeps them big on the screen: the
			# first ball, 38 units across at full size, stays at least a third of the screen's height.
			var across := 38.0 * size * _layout(puzzle, row).layout.px_per_unit
			check(across >= row.y / 3.0, "%s %dx%d: fireworks %.0f px across" % [id, row.x, row.y, across])
		unmount()
