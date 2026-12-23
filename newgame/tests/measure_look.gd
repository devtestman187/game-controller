## A real window run of Shape Race at 1280x720, posed at one moment each of the windmill's ending and the boat's,
## which prints one line of the mean color of some parts of those pictures, for test_shape_looks.gd to compare the
## two renderers.
## godot --path newgame --rendering-method mobile --script res://tests/measure_look.gd
extends SceneTree

const Player := preload("res://tests/shape_player.gd")
const Look := preload("res://tests/look_parts.gd")
const SIZE := Vector2i(1280, 720)
## Full dusk, the model standing and two fireworks in the sky.
const AT_S := 2.8
## Parts of each picture (x, y, wide, high in pixels). "sparks" holds the blue firework.
const WINDMILL := {"stone": Rect2i(640, 480, 60, 55), "roof": Rect2i(630, 320, 40, 30), "sail": Rect2i(555, 320, 25, 50),
	"base": Rect2i(600, 622, 100, 16), "board": Rect2i(290, 600, 60, 60), "sky": Rect2i(40, 600, 60, 60),
	"sparks": Rect2i(920, 300, 230, 180)}
const BOAT := {"boat_hull": Rect2i(540, 530, 100, 35), "boat_mast": Rect2i(622, 390, 16, 80),
	"boat_sail": Rect2i(570, 440, 30, 35), "boat_blue_sail": Rect2i(665, 440, 50, 45),
	"boat_wave_blue": Rect2i(420, 590, 100, 25), "boat_wave_green": Rect2i(740, 615, 100, 20),
	"boat_board": Rect2i(700, 150, 60, 60)}
const LIMIT_S := 60.0
const DEAL_SEED := 1

var _line := ""
var _view: SubViewport


func _initialize() -> void:
	create_timer(LIMIT_S).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("MEASURE_NO_SCREEN")
		quit(0)
		return
	var player := await _picked("windmill")
	await _ending(player)
	await _shoot(WINDMILL)
	player = await _picked("boat")
	await _ending(player)
	await _shoot(BOAT)
	print("MEASURE_LOOK renderer=%s%s" % [RenderingServer.get_current_rendering_method(), _line])
	quit(0)


## A fresh scene in a view of its own, with this puzzle picked and its count over.
func _picked(puzzle: String) -> Player:
	if _view != null:
		_view.queue_free()
	_view = SubViewport.new()
	_view.size = SIZE
	_view.msaa_3d = Viewport.MSAA_2X
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var scene: Player.Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	_view.add_child(scene)
	root.add_child(_view)
	await _frames(3)
	scene.set_process(false)
	var player := Player.new(scene)
	# The deal comes from the global dice: the same start in both renderers.
	seed(DEAL_SEED)
	scene.pick(puzzle)
	await _frames(3)
	player.wait(48)
	return player


## Places every piece and poses the ending at AT_S.
func _ending(player: Player) -> void:
	player.finish()
	await _frames(3)
	player.scene.celebration.reveal.pose(AT_S)


func _shoot(parts: Dictionary) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	_line += Look.line(_view.get_texture().get_image(), parts)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
