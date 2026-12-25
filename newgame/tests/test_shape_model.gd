## The finished models' contract in the game, on the windmill: found by file name, one part for each piece, one mesh and
## one draw, parts and spin moved by the shader, and a missing or broken data file never a stop.
extends "res://tests/reveal_case.gd"

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Builder := preload("res://tools/models/windmill.gd")
const MAX_FILE_LINES := 300

## The folders whose model files are measured: the two roots, and every folder under them.
func _folders() -> Array[String]:
	var out: Array[String] = []
	for root: String in ["res://tools/models/", "res://scripts/shape/models/"]:
		out.append_array(_walk(root))
	return out


## The folder and every folder under it, each with its slash.
func _walk(root: String) -> Array[String]:
	var out: Array[String] = [root]
	for dir: String in DirAccess.get_directories_at(root):
		out.append_array(_walk(root + dir + "/"))
	return out


## The ids of the puzzle's pieces, read from the puzzle's own file.
func _piece_ids() -> Array[String]:
	var text := FileAccess.get_file_as_string("res://data/shape/windmill.json")
	var puzzle: Dictionary = JSON.parse_string(text)
	var out: Array[String] = []
	for piece: Dictionary in puzzle["pieces"]:
		var id: String = piece["id"]
		out.append(id)
	return out


func _model() -> ToyModel:
	return ToyModel.new(Models.load_data("windmill"))


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child in node.get_children():
		if child is MeshInstance3D:
			out.append(child as MeshInstance3D)
		out.append_array(_meshes(child))
	return out


func _rows(model: ToyModel) -> PackedVector4Array:
	var value: Variant = model.material.get_shader_parameter("rows")
	if value is PackedVector4Array:
		return value
	return PackedVector4Array()


## A file of this test run's own folder, as a model's data.
func _file(id: String, bytes: PackedByteArray) -> String:
	DirAccess.make_dir_recursive_absolute(RunFolder.path)
	var folder := RunFolder.path + "/"
	var file := FileAccess.open(Models.path_of(id, folder), FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	return folder


func test_the_windmills_data_is_found_by_its_file_name() -> void:
	eq(Models.path_of("windmill"), "res://data/shape/models/windmill.res", "path")
	check(Models.load_data("windmill") != null, "windmill: got null, want its data")
	eq(Models.missing(["windmill", "no such puzzle"] as Array[String]), ["no such puzzle"] as Array[String], "without a model")


func test_a_missing_or_broken_data_file_gives_nothing() -> void:
	eq(Models.load_data("no such puzzle"), null, "missing")
	var folder := _file("junk", "not a resource".to_utf8_buffer())
	eq(Models.load_data("junk", folder), null, "junk")
	eq(Models.load_data("empty", _file("empty", PackedByteArray())), null, "empty")
	eq(ResourceSaver.save(Resource.new(), Models.path_of("other", folder)), OK, "saved")
	eq(Models.load_data("other", folder), null, "another kind of resource")


func test_data_without_a_part_for_a_piece_leaves_the_plain_ending() -> void:
	var short := Builder.build()
	short.parts[short.parts.find("door")] = "chimney"
	var puzzle := _puzzle("windmill")
	var reveal := await _reveal(puzzle, _done(puzzle), false)
	reveal.add_model(short)
	eq(reveal.model, null, "no model")


func test_the_puzzle_has_a_part_for_every_piece() -> void:
	var ids := _piece_ids()
	eq(ids.size(), 11, "pieces in the windmill")
	var model := _model()
	var points: PackedVector3Array = model.data.arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = model.data.arrays[Mesh.ARRAY_TEX_UV]
	for id in ids:
		var node := model.part(id)
		check(node != null and String(node.name) == id, "a node named " + id)
		var index := model.part_index(id)
		var box := AABB()
		var count := 0
		for i in points.size():
			if int(marks[i].x) == index:
				box = AABB(points[i], Vector3.ZERO) if count == 0 else box.expand(points[i])
				count += 1
		check(count > 0, "triangles for " + id)
		if node != null:
			var at := node.position - Vector3.UP * model.data.base_height
			check(box.grow(2.0).has_point(at), "%s: node at %s is at its part %s" % [id, at, box])
	check(model.part("chimney") == null, "no node for a piece the puzzle lacks")
	model.free()


func test_one_mesh_one_surface_at_most_5000_triangles() -> void:
	var model := _model()
	var meshes := _meshes(model)
	eq(meshes.size(), 1, "mesh instances")
	if meshes.size() == 1:
		var mesh := meshes[0].mesh as ArrayMesh
		eq(mesh.get_surface_count(), 1, "surfaces")
		var corners: PackedInt32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		var triangles := int(corners.size() / 3.0)
		check(triangles > 0 and triangles <= ModelData.MAX_TRIANGLES, "triangles: %d" % triangles)
		eq(model.data.triangles, triangles, "the count the data tells")
	model.free()


func test_the_build_and_the_load_run_on_a_worker_thread_and_make_no_node() -> void:
	var here := Builder.build()
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var box: Array[ModelData] = []
	var task := WorkerThreadPool.add_task(func() -> void:
		box.append(Builder.build())
		box.append(Models.load_data("windmill")))
	WorkerThreadPool.wait_for_task_completion(task)
	eq(Performance.get_monitor(Performance.OBJECT_NODE_COUNT), nodes, "nodes after the task")
	eq(box.size(), 2, "results")
	if box.size() == 2:
		var points: PackedVector3Array = box[0].arrays[Mesh.ARRAY_VERTEX]
		check(not points.is_empty(), "the task's arrays have corners")
		check(box[0].arrays == here.arrays, "the same arrays as on the main thread")
		eq(box[0].triangles, here.triangles, "the same count")
		check(box[1] != null and box[1].arrays == here.arrays, "the loaded arrays")


func test_moving_a_part_node_moves_only_its_part() -> void:
	var model := _model()
	var ids := _piece_ids()
	ids.append("extra")
	for id in ids:
		var node := model.part(id)
		if node == null:
			check(false, "a node named " + id)
			continue
		var home := node.position
		node.position = home + Vector3(1, 2, 3)
		model.place_parts()
		var rows := _rows(model)
		eq(rows.size(), 36, "rows")
		for i in rows.size():
			# Three rows of a part's own place; at home they are the identity, moved they carry the step in w.
			var want := Vector4(1, 0, 0, 0) if i % 3 == 0 else (Vector4(0, 1, 0, 0) if i % 3 == 1 else Vector4(0, 0, 1, 0))
			if int(i / 3.0) == model.part_index(id):
				want.w = [1.0, 2.0, 3.0][i % 3]
			check(rows[i].is_equal_approx(want), "%s moved, row %d: got %s, want %s" % [id, i, rows[i], want])
		node.position = home
	model.free()


func test_the_sails_turn_by_one_number_and_only_they_and_the_hub_turn() -> void:
	var model := _model()
	model.sail_angle = 0.5
	# Clockwise from the front is a negative turn around the axle that points out to the front.
	eq(model.material.get_shader_parameter("sail_angle"), -0.5, "the shader's turn")
	var spins: int = model.material.get_shader_parameter("spin_parts")
	for id in _piece_ids():
		var turns := id == "hub" or id.begins_with("sail ")
		eq((spins >> model.part_index(id)) & 1, int(turns), id + " turns")
	model.free()


func test_the_model_files_are_under_300_lines() -> void:
	check(DirAccess.get_files_at("res://tools/models/").has("windmill.gd"), "the folder is read")
	for folder: String in _folders():
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd") or file.ends_with(".gdshader"):
				var lines := FileAccess.get_file_as_string(folder + file).trim_suffix("\n").split("\n").size()
				check(lines <= MAX_FILE_LINES, "%s: %d lines" % [file, lines])


func test_the_folder_scan_goes_into_folders_under_folders() -> void:
	var root := RunFolder.path + "/scan/"
	DirAccess.make_dir_recursive_absolute(root + "a/b")
	eq(_walk(root), [root, root + "a/", root + "a/b/"] as Array[String], "the folders under the root")


func test_the_shader_has_three_rows_a_part_for_the_most_parts() -> void:
	var text := FileAccess.get_file_as_string("res://scripts/shape/models/toy.gdshader")
	var rows := 3 * ModelData.MOST_PARTS
	check(text.contains("rows[%d];" % rows), "rows: got no declaration of %d rows" % rows)
	check(text.contains("part_paint[%d];" % ModelData.MOST_PARTS), "part_paint: got no declaration of %d parts" % ModelData.MOST_PARTS)
