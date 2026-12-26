## Draws the engine's start picture (project.godot, boot_splash) from the loading screen's own first picture, so that
## the two are the same. Run it again after that picture changes (it needs a window):
##   godot --path newgame --script res://tools/make_splash.gd
extends SceneTree

const Loading := preload("res://scripts/loading_screen.gd")
const OUT := "res://assets/splash/start.png"
## As high as the TV, so that there the picture is shown dot for dot; the engine scales it by the screen's height.
const SIDE_PX := 1080


func _initialize() -> void:
	_draw.call_deferred()


func _draw() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(SIDE_PX, SIDE_PX)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(Loading.new())
	root.add_child(view)
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	print("SPLASH saved %s: %d" % [OUT, image.save_png(OUT)])
	quit()
