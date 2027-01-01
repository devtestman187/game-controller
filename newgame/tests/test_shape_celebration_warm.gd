## The worker task that builds the model during the round, and the warm-up during the count.
extends "res://tests/celebration_case.gd"

const Models := preload("res://scripts/shape/shape_finished_models.gd")
const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")

var _built := false


## A load that takes 0.3 s, so that it is still going when the scene is left.
func _slow() -> ModelData:
	OS.delay_msec(300)
	_built = true
	return Models.load_data("windmill")


func test_leaving_the_scene_while_the_model_is_built_joins_the_task() -> void:
	_built = false
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	await mount(scene, Vector2i(1280, 800))
	scene.celebration.job.loader = _slow
	scene.pick("windmill")
	check(scene.celebration.job.working() and not _built, "the task is still at work")
	scene.get_parent().remove_child(scene)
	check(not scene.celebration.job.working() and _built, "joined on leaving")
	scene.free()
	await settle()


func test_back_joins_the_task() -> void:
	var player := await _playing("windmill", _slow)
	check(player.scene.celebration.job.working(), "a task to join")
	player.scene.go_back()
	check(not player.scene.celebration.job.working(), "joined on Back")


func test_a_model_that_is_not_ready_leaves_the_thick_pieces_and_nothing_waits() -> void:
	var gate := Semaphore.new()
	var player := await _playing("windmill", func() -> ModelData:
		gate.wait()
		return Models.load_data("windmill"))
	var scene := player.scene
	player.finish()
	eq(scene.flow.screen, Flow.Screen.ENDING, "the ending goes on")
	player.wait(96)
	var reveal := scene.celebration.reveal
	check(reveal != null and reveal.model == null, "no model")
	if reveal != null:
		eq(reveal.pieces.filter(func(node: MeshInstance3D) -> bool: return node.visible).size(),
			scene.game.board.lies.size(), "thick pieces")
	gate.post()
	scene.go_back()


func test_the_built_model_is_the_one_shown() -> void:
	var player := await _ending("windmill")
	var reveal := player.scene.celebration.reveal
	check(reveal != null and reveal.model != null, "a model")
	check(player.scene.celebration.job.ready_data() != null, "from the task")


## Every warm-up node is there, is drawn by the scene's camera and lies under where the board is.
func _drawn_under_the_board(scene: Scene, board: Rect2, what: String) -> void:
	var warm := scene.celebration.warm
	eq(warm.map(func(node: Node3D) -> String: return node.name),
		["WarmUp", "FireworksWarmUp", "GlowWarmUp", "MarksWarmUp", "HeadWarmUp", "RingWarmUp",
			"WrongWarmUp"], what + ": all")
	for node in warm:
		check(node.is_visible_in_tree() and node.get_world_3d() == scene.view.camera.get_world_3d(), what + ": drawn")
		var at := node.global_position
		# The board's plate is at height 0 and the camera looks straight down, so below it is covered.
		check(at.y < 0.0 and at.y > 100.0 - scene.view.camera.far, what + ": under, not past the far plane: %s" % at)
		check(board.has_point(Vector2(at.x, at.z)), what + ": within the board's plate: %s" % at)
		var on_screen := scene.view.camera.unproject_position(at)
		check(Rect2(0, 0, 956, 440).has_point(on_screen), what + ": in the camera's view: %s" % on_screen)


func _opened() -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	await mount(scene, Vector2i(956, 440))
	scene.set_process(false)
	await _warmed()
	return scene


## The choice page takes two frames alone and then one for each of the seven.
func _warmed() -> void:
	for i in 2 + 7:
		await tree.process_frame


func _none_left(scene: Scene, what: String) -> void:
	eq(scene.celebration.warm.size(), 0, what + ": none listed")
	eq(scene.find_children("*WarmUp*", "Node3D", true, false).size(), 0, what + ": no node left")


func test_the_count_draws_them_under_the_board() -> void:
	var scene := await _opened()
	scene.pick("windmill")
	await settle()
	_drawn_under_the_board(scene, scene.fit.board_frame, "count")
	Player.new(scene).wait(48)
	await settle()
	eq(scene.flow.screen, Flow.Screen.PLAY, "playing")
	_none_left(scene, "play")


## What the renderer has not seen is compiled while it draws, so the first draw is put behind the choice page,
## before the count.
func test_the_choice_page_draws_them_under_its_paper() -> void:
	var scene := await _opened()
	eq(scene.flow.screen, Flow.Screen.CHOOSE, "on the choice")
	_drawn_under_the_board(scene, Constants.BOARD, "choice")
	var paper := scene.choice.get_child(0) as ColorRect
	check(paper.is_visible_in_tree() and paper.color.a == 1.0, "an opaque paper")
	check(paper.get_global_rect().encloses(Rect2(0, 0, 956, 440)), "over the whole screen: %s" % paper.get_global_rect())


func test_the_other_pages_hold_none_and_the_choice_has_them_again() -> void:
	var scene := await _opened()
	scene.choice.tune.pressed.emit()
	await settle()
	eq(scene.flow.screen, Flow.Screen.TUNE, "settings")
	_none_left(scene, "settings")
	scene.go_back()
	await _warmed()
	_drawn_under_the_board(scene, Constants.BOARD, "back from settings")


## The warm-up node of that name has the material settings and the shadow choice of the mark it stands for.
func _same_kind(scene: Scene, warm_name: String, mark: MeshInstance3D) -> void:
	var warm := scene.find_child(warm_name, true, false) as MeshInstance3D
	check(warm != null, warm_name + ": there")
	if warm == null:
		return
	var its := warm.mesh.surface_get_material(0) as StandardMaterial3D
	var real := mark.mesh.surface_get_material(0) as StandardMaterial3D
	eq([its.shading_mode, its.vertex_color_use_as_albedo, its.vertex_color_is_srgb, its.specular_mode],
		[real.shading_mode, real.vertex_color_use_as_albedo, real.vertex_color_is_srgb, real.specular_mode],
		warm_name + ": the material")
	eq(warm.cast_shadow, mark.cast_shadow, warm_name + ": the shadow")


## The signs are unlit, the toy is lit and the ring at its feet see-through, all without a shadow; no other mesh of
## the choice page is any of them.
func test_the_marks_warm_ups_are_of_the_marks_kinds() -> void:
	var scene := await _opened()
	# The dot is drawn with the signs' material, and its mesh is there before any round.
	_same_kind(scene, "MarksWarmUp", scene.marks.dot)
	_same_kind(scene, "HeadWarmUp", scene.marks.toy.body)
	_same_kind(scene, "RingWarmUp", scene.marks.toy.ring)


## A wrong piece and its X are drawn see-through first when one has lain for 2 s: in the middle of the play.
func test_a_wrong_piece_and_its_x_are_drawn_before_the_play_too() -> void:
	var scene := await _opened()
	scene.pick("windmill")
	var crosses := scene.marks.crosses
	var warm := scene.find_child("WrongWarmUp", true, false) as MeshInstance3D
	check(warm != null and warm.get_child_count() == 1, "a piece and an X")
	if warm == null or warm.get_child_count() != 1:
		return
	var paint := crosses.multimesh.mesh.surface_get_material(0)
	eq(warm.mesh.surface_get_material(0), paint, "the piece's paint")
	var copies := warm.get_child(0) as MultiMeshInstance3D
	eq(copies.multimesh.mesh.surface_get_material(0), paint, "the X's paint")
	eq([copies.multimesh.use_colors, copies.multimesh.visible_instance_count], [crosses.multimesh.use_colors, 1], "one copy")
	eq([warm.cast_shadow, copies.cast_shadow], [crosses.cast_shadow, crosses.cast_shadow], "no shadow")
