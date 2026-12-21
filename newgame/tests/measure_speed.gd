## A real window run of the speed scene at 1920x1080 that prints one line of the engine's frame counts.
## godot --path newgame --script res://tests/measure_speed.gd -- [user flags]
## The counts include the shadow passes and the HUD. They are the most seen over several scene times.
extends SceneTree

const Flags := preload("res://scripts/flags.gd")
const Speed := preload("res://scripts/speed.gd")
const TIMES: Array[float] = [0.0, 1.3, 2.9, 4.6, 7.2]


func _initialize() -> void:
	create_timer(30.0).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1920, 1080)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var scene: Speed = (load("res://scenes/speed.tscn") as PackedScene).instantiate()
	scene.flags = Flags.parse(OS.get_cmdline_user_args())
	view.add_child(scene)
	root.add_child(view)
	scene.set_process(false)
	var draws := 0
	var prims := 0
	for t in TIMES:
		scene.set_time(t)
		for i in 4:
			await RenderingServer.frame_post_draw
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		prims = maxi(prims, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	print("MEASURE draws=%d prims=%d renderer=%s" % [draws, prims, RenderingServer.get_current_rendering_method()])
	quit(0)
