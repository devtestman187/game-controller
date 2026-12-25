## Saves finished models' data from their builders:
##   godot --headless --path newgame --script res://tools/build_model.gd -- <id> [<id> ...]
## reads tools/models/<id>.gd and writes data/shape/models/<id>.res, with all sizes. Exit code 1 when one of them fails.
extends SceneTree

const Sizes := preload("res://tools/models/kit/model_sizes.gd")
const FinishedModels := preload("res://scripts/shape/shape_finished_models.gd")


func _initialize() -> void:
	var failed := OS.get_cmdline_user_args().is_empty()
	for id in OS.get_cmdline_user_args():
		failed = not _build(id) or failed
	quit(1 if failed else 0)


func _build(id: String) -> bool:
	var builder := load("res://tools/models/%s.gd" % id) as GDScript
	if builder == null:
		printerr("no builder for " + id)
		return false
	var data := Sizes.build(builder)
	var path := FinishedModels.path_of(id)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error := ResourceSaver.save(data, path, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		printerr("%s: not saved (%s)" % [path, error_string(error)])
		return false
	printerr("%s: %d triangles, %d light, %d tiny, %d bytes" % [path, data.triangles, data.light_triangles,
		data.tiny_triangles, FileAccess.get_file_as_bytes(path).size()])
	return true
