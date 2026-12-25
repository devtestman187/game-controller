## A real window run of the race page at 1280x720, posed at the start of a race, which prints one line of the mean
## color of some parts of the picture, for test_rally_looks.gd to compare the two renderers.
## godot --path newgame --rendering-method mobile --script res://tests/measure_rally_look.gd
extends SceneTree

const RaceScene := preload("res://scripts/race/race_scene.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Look := preload("res://tests/look_parts.gd")
const SIZE := Vector2i(1280, 720)
## Parts of the picture (x, y, wide, high in pixels).
const PARTS := {"road": Rect2i(700, 250, 60, 40), "grass": Rect2i(900, 600, 60, 60), "tree": Rect2i(120, 375, 40, 30),
	"brick_roof": Rect2i(365, 500, 30, 20), "mustard_roof": Rect2i(405, 325, 30, 20),"car": Rect2i(590, 605, 40, 15),
	"driver": Rect2i(578, 515, 45, 30)}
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
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var scene := RaceScene.new()
	# The player's saved graphics settings must not change the picture.
	scene.graphics = Graphics.new(FakeFile.new())
	view.add_child(scene)
	root.add_child(view)
	scene.set_process(false)
	_stand_at_the_start(scene)
	for i in 4:
		await RenderingServer.frame_post_draw
	print("MEASURE_LOOK renderer=%s%s" % [RenderingServer.get_current_rendering_method(),
		Look.line(view.get_texture().get_image(), PARTS)])
	quit(0)


## The cars on their places, the countdown just over.
func _stand_at_the_start(scene: RaceScene) -> void:
	scene.start_race()
	var session := scene.session
	while session.countdown_left_s() > 0.0:
		session.advance(0.1, Steer.Kind.NONE)
	# A time that went back starts the camera anew, with no easing from the last moment.
	session.sim.time_s -= 1000.0
	scene.world.update(session)
	session.sim.time_s += 1000.0
	scene.world.update(session)
	# The first call shows "Go!", the second is long enough that it has left.
	for i in 2:
		scene.hud.refresh(session, Steer.Kind.NONE, 2.0)
