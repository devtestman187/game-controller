## The finished windmill: named by the registry, one part for each piece, one mesh and one draw, built in two halves of
## which the first is safe on a worker thread.
extends "res://tests/case.gd"

const FinishedModels := preload("res://scripts/shape/shape_finished_models.gd")
const Windmill := preload("res://scripts/shape/models/windmill.gd")
const ModelArrays := preload("res://scripts/shape/models/model_arrays.gd")
## The plan's limit for one model.
const MAX_TRIANGLES := 5000
const MAX_FILE_LINES := 300
const FOLDER := "res://scripts/shape/models/"


## The ids of the puzzle's pieces, read from the puzzle's own file.
func _piece_ids() -> Array[String]:
	var text := FileAccess.get_file_as_string("res://data/shape/windmill.json")
	var puzzle: Dictionary = JSON.parse_string(text)
	var out: Array[String] = []
	for piece: Dictionary in puzzle["pieces"]:
		var id: String = piece["id"]
		out.append(id)
	return out


func _model(winner := Color(0, 0, 0, 0)) -> Windmill:
	return Windmill.new(Windmill.build_arrays(), winner)


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child in node.get_children():
		if child is MeshInstance3D:
			out.append(child as MeshInstance3D)
		out.append_array(_meshes(child))
	return out


func _rows(model: Windmill) -> PackedVector4Array:
	var value: Variant = model.material.get_shader_parameter("rows")
	if value is PackedVector4Array:
		return value
	return PackedVector4Array()


func test_the_registry_names_a_model_for_the_windmill() -> void:
	check(FinishedModels.BY_ID.has("windmill"), "a model for windmill")
	var path: String = FinishedModels.BY_ID.get("windmill", "")
	check(path != "" and ResourceLoader.exists(path), "the named file exists: '%s'" % path)


func test_the_puzzle_has_a_part_for_every_piece() -> void:
	var ids := _piece_ids()
	eq(ids.size(), 11, "pieces in the windmill")
	var model := _model()
	var data := Windmill.build_arrays()
	var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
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
			var at := node.position - Vector3.UP * Windmill.BASE_HEIGHT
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
		check(triangles > 0 and triangles <= MAX_TRIANGLES, "triangles: %d" % triangles)
		eq(model.triangle_count(), triangles, "the count the model tells")
	model.free()


func test_the_arrays_half_runs_on_a_worker_thread_and_makes_no_node() -> void:
	var here := Windmill.build_arrays()
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var box: Array[ModelArrays] = []
	var task := WorkerThreadPool.add_task(func() -> void: box.append(Windmill.build_arrays()))
	WorkerThreadPool.wait_for_task_completion(task)
	eq(Performance.get_monitor(Performance.OBJECT_NODE_COUNT), nodes, "nodes after the task")
	eq(box.size(), 1, "results")
	if box.size() == 1:
		var points: PackedVector3Array = box[0].arrays[Mesh.ARRAY_VERTEX]
		check(not points.is_empty(), "the task's arrays have corners")
		check(box[0].arrays == here.arrays, "the same arrays as on the main thread")
		eq(box[0].triangles, here.triangles, "the same count")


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


func test_the_sails_turn_by_one_number() -> void:
	var model := _model()
	model.sail_angle = 0.5
	# Clockwise from the front is a negative turn around the axle that points out to the front.
	eq(model.material.get_shader_parameter("sail_angle"), -0.5, "the shader's turn")
	model.free()


func test_the_model_files_are_under_300_lines() -> void:
	var files := DirAccess.get_files_at(FOLDER)
	check(files.has("windmill.gd"), "the folder is read")
	for file in files:
		if file.ends_with(".gd") or file.ends_with(".gdshader"):
			var lines := FileAccess.get_file_as_string(FOLDER + file).trim_suffix("\n").split("\n").size()
			check(lines <= MAX_FILE_LINES, "%s: %d lines" % [file, lines])
