## A real window run of the ending at 1280x720, posed at one moment, which prints one line of the mean color of
## some parts of the picture, for test_shape_looks.gd to compare the two renderers.
## godot --path newgame --rendering-method mobile --script res://tests/measure_look.gd
extends SceneTree

const Player := preload("res://tests/shape_player.gd")
const SIZE := Vector2i(1280, 720)
## Full dusk, the windmill standing and two fireworks in the sky.
const AT_S := 2.8
## Parts of the picture at that moment (x, y, wide, high in pixels). "sparks" holds the blue firework.
const PARTS := {"stone": Rect2i(640, 480, 60, 55), "roof": Rect2i(630, 320, 40, 30), "sail": Rect2i(555, 320, 25, 50),
	"base": Rect2i(600, 622, 100, 16), "board": Rect2i(290, 600, 60, 60), "sky": Rect2i(40, 600, 60, 60),
	"sparks": Rect2i(920, 300, 230, 180)}
const LIMIT_S := 60.0


func _initialize() -> void:
	create_timer(LIMIT_S).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("MEASURE_NO_SCREEN")
		quit(0)
		return
	var view := SubViewport.new()
	view.size = SIZE
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var scene: Player.Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	view.add_child(scene)
	root.add_child(view)
	await _frames(3)
	scene.set_process(false)
	var player := Player.new(scene)
	scene.pick("windmill")
	await _frames(3)
	player.wait(48)
	player.finish()
	await _frames(3)
	scene.celebration.reveal.pose(AT_S)
	await _frames(4)
	await RenderingServer.frame_post_draw
	_report(view.get_texture().get_image())
	quit(0)


func _report(picture: Image) -> void:
	var line := "MEASURE_LOOK renderer=%s" % RenderingServer.get_current_rendering_method()
	for part: String in PARTS:
		var box: Rect2i = PARTS[part]
		var sum := Vector3.ZERO
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var color := picture.get_pixel(x, y)
				sum += Vector3(color.r, color.g, color.b)
		var mean := sum * (255.0 / box.get_area())
		line += " %s=%d,%d,%d" % [part, roundi(mean.x), roundi(mean.y), roundi(mean.z)]
	print(line)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
