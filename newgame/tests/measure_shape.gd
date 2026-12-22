## A real window run of the Shape Race scene at 1920x1080 with its busiest puzzle and every mark on, which prints one
## line of the engine's frame counts (shadow passes and the clock included).
## godot --path newgame --script res://tests/measure_shape.gd
extends SceneTree

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
## The warning clock, at the top of its pulse.
const LEFT_S := 9.0
const PULSE_AT_S := 0.25


func _initialize() -> void:
	create_timer(30.0).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1920, 1080)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	view.add_child(scene)
	root.add_child(view)
	scene.set_process(false)
	_busiest(scene)
	for i in 6:
		await RenderingServer.frame_post_draw
	print("MEASURE draws=%d prims=%d renderer=%s" % [
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.get_current_rendering_method()])
	quit(0)


## The windmill (the most pieces): one piece in hand over its target (ready) with a hint, all the others wrong.
func _busiest(scene: Scene) -> void:
	scene.start(Loader.new().load_puzzle("windmill"))
	var board := scene.game.board
	for i in board.lies.size():
		var lie := board.lies[i]
		lie.state = Lie.State.WRONG
		lie.pos = Constants.BOARD.position + Vector2(10 + 20 * (i % 4), 12 + 24 * floorf(i / 4.0))
	board.held = 0
	board.lies[0].state = Lie.State.HELD
	board.lies[0].pos = board.target_at(0)
	board.lies[0].angle_deg = scene.game.board.puzzle.pieces[0].target_angle_deg
	board.pointer = board.lies[0].pos
	scene.game.hint_slot = 0
	scene.game.time_left_s = LEFT_S
	scene.time_s = PULSE_AT_S
	scene.show_state()
