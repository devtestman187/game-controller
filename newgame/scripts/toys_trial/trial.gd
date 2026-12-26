## The trial page of the animal toys, never part of the game: it shows each picture of pages.gd and, after "--" with
## --shots=<folder>, saves them there, named by the renderer and --suffix=<text>, and quits. Run it as
## godot --path newgame res://scenes/toys_trial.tscn -- --shots=<folder>
extends Control

const Pages := preload("res://scripts/toys_trial/pages.gd")

## The pictures drawn before a page is saved, and how long a page stands on the screen without --shots.
const SETTLE_PICTURES := 6
const PAGE_S := 6.0


func _ready() -> void:
	var shots := ""
	var suffix := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--suffix="):
			suffix = argument.trim_prefix("--suffix=")
	_run(shots, suffix)


func _run(shots: String, suffix: String) -> void:
	var shown := TextureRect.new()
	shown.set_anchors_preset(Control.PRESET_FULL_RECT)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(shown)
	var at := 0
	while shots == "" or at < Pages.NAMES.size():
		var page := Pages.NAMES[at % Pages.NAMES.size()]
		var view := Pages.make(page)
		add_child(view)
		shown.texture = view.get_texture()
		for i in SETTLE_PICTURES:
			await RenderingServer.frame_post_draw
		if shots == "":
			await get_tree().create_timer(PAGE_S).timeout
		else:
			var file := "%s-%s%s.png" % [page, RenderingServer.get_current_rendering_method(), suffix]
			var saved := view.get_texture().get_image().save_png(shots.path_join(file))
			if saved != OK:
				push_error("could not save " + file)
		shown.texture = null
		view.queue_free()
		at += 1
	get_tree().quit()
