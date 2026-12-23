## The worker task that builds the model during the round, and the warm-up during the count.
extends "res://tests/celebration_case.gd"

const Windmill := preload("res://scripts/shape/models/windmill.gd")
const ModelArrays := preload("res://scripts/shape/models/model_arrays.gd")
const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")

var _built := false


## A build that takes 0.3 s, so that it is still going when the scene is left.
func _slow() -> ModelArrays:
	OS.delay_msec(300)
	_built = true
	return Windmill.build_arrays()


func test_leaving_the_scene_while_the_model_is_built_joins_the_task() -> void:
	_built = false
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	await mount(scene, Vector2i(1280, 800))
	scene.celebration.job.builder = _slow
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
	var player := await _playing("windmill", func() -> ModelArrays:
		gate.wait()
		return Windmill.build_arrays())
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
	check(player.scene.celebration.job.ready_arrays() != null, "from the task")


func test_the_count_draws_the_model_and_the_fireworks_under_the_board() -> void:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	await mount(scene, Vector2i(956, 440))
	scene.set_process(false)
	scene.pick("windmill")
	await settle()
	var warm := scene.celebration.warm
	eq(warm.map(func(node: Node3D) -> String: return node.name), ["WarmUp", "FireworksWarmUp", "GlowWarmUp"], "all")
	for node in warm:
		check(node.is_visible_in_tree() and node.get_world_3d() == scene.view.camera.get_world_3d(), "drawn")
		var at := node.global_position
		# The board's plate is at height 0 and the camera looks straight down, so below it is covered.
		check(at.y < 0.0 and at.y > 100.0 - scene.view.camera.far, "under the board, not past the far plane: %s" % at)
		check(scene.fit.board_frame.has_point(Vector2(at.x, at.z)), "within the board's plate: %s" % at)
		var on_screen := scene.view.camera.unproject_position(at)
		check(Rect2(0, 0, 956, 440).has_point(on_screen), "in the camera's view: %s" % on_screen)
	Player.new(scene).wait(48)
	await settle()
	eq(scene.flow.screen, Flow.Screen.PLAY, "playing")
	eq(scene.celebration.warm.size(), 0, "gone in play")
	eq(scene.find_children("*WarmUp", "Node3D", true, false).size(), 0, "no node left")
