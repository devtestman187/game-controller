## Draws the still pictures that stand before the loading screen does, from that screen's own first picture, so that all
## of them are the same: the engine's start picture (project.godot, boot_splash) and the iPhone app's cover
## (GodotCoverView.swift). Run it again after that picture changes (it needs a window):
##   godot --path newgame --script res://tools/make_splash.gd
extends SceneTree

const Loading := preload("res://scripts/loading_screen.gd")
## As high as the TV, so that there the picture is shown dot for dot; the engine scales it by the screen's height.
const START := "res://assets/splash/start.png"
const START_PX := 1080
## As high as the largest iPhone's safe area: (440 - 21) points of 3 px. The app scales it to its own.
const COVER := "res://../controller_app/ios/Runner/Assets.xcassets/LoadingFaces.imageset/LoadingFaces.png"
const COVER_PX := 1257


func _initialize() -> void:
	_draw_all.call_deferred()


func _draw_all() -> void:
	await _draw(START, START_PX)
	await _draw(COVER, COVER_PX)
	quit()


func _draw(out: String, side: int) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(side, side)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(Loading.new())
	root.add_child(view)
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path(out).simplify_path()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	print("SPLASH saved %s: %d" % [out, image.save_png(path)])
	view.queue_free()
