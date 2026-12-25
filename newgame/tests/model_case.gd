## What every finished model must fulfill. A model's own test extends this and names its puzzle in _id(); the model is
## found by that name (tools/models/<id>.gd and data/shape/models/<id>.res).
extends "res://tests/paint_case.gd"

const FinishedModels := preload("res://scripts/shape/shape_finished_models.gd")
const Sizes := preload("res://tools/models/kit/model_sizes.gd")

const WINNER := Color("#e84393")
## With the pieces thick and not yet handed over: the rise begins at 0.95 s and thickening takes 0.5 s.
const THICK_S := 1.45
## A part's middle is where the game holds and swells it, not always its exact center. Measured over the 18 models, in
## model units, across the screen (x, y): each middle is within 8.6 of its corners' box center or centroid (butterfly
## antennae, boat waves) and at most 3.3 outside its corners' box (butterfly antennae).
const MIDDLE_NEAR := 9.0
const MIDDLE_OUT := 3.5


func _id() -> String:
	return ""


func _piece_ids() -> Array[String]:
	var out: Array[String] = []
	for piece in _puzzle(_id()).pieces:
		out.append(piece.id)
	return out


## The model's data, or null after a failed check.
func _data() -> ModelData:
	var data := FinishedModels.load_data(_id()) as ModelData
	check(data != null and data.fits(_piece_ids()), "%s data: got %s, want parts for %s" % [_id(), data, _piece_ids()])
	return data if data != null and data.fits(_piece_ids()) else null


## A reveal with the model, or null after a failed check.
func _shown_reveal(trophy := Color(0, 0, 0, 0)) -> Reveal:
	if _data() == null:
		return null
	var puzzle := _puzzle(_id())
	var reveal := await _reveal(puzzle, _done(puzzle), true, trophy)
	check(reveal.model != null, "a model in the reveal: got null")
	return reveal if reveal.model != null else null


## Each part's corner count, in the parts' order; UV.x is a corner's part.
func _corners(data: ModelData) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(data.parts.size())
	var marks: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
	for mark in marks:
		out[int(mark.x + 0.5)] += 1
	return out


func test_every_piece_has_a_part_with_triangles() -> void:
	var data := _data()
	if data == null:
		return
	var counts := _corners(data)
	var ids := _piece_ids()
	ids.append(ModelData.STAND)
	for id in ids:
		check(counts[data.parts.find(id)] > 0, "corners for %s: got 0, want some" % id)
	eq(data.parts.size(), _piece_ids().size() + 1, "parts: the pieces and the stand")


## Where the parts stand is worked out from the middles, so only the corners can tell a wrong one.
func test_each_parts_middle_is_by_its_own_corners() -> void:
	var data := _data()
	if data == null:
		return
	var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
	var counts := _corners(data)
	for part in data.parts.size():
		var low := Vector2(INF, INF)
		var high := -low
		var sum := Vector2.ZERO
		for i in points.size():
			if int(marks[i].x + 0.5) == part:
				var at := Vector2(points[i].x, points[i].y)
				low = low.min(at)
				high = high.max(at)
				sum += at
		var middle := Vector2(data.middles[part].x, data.middles[part].y)
		var near := minf(middle.distance_to((low + high) / 2.0), middle.distance_to(sum / maxi(counts[part], 1)))
		var out := middle.distance_to(middle.clamp(low, high))
		check(near <= MIDDLE_NEAR and out <= MIDDLE_OUT, "%s: middle %s, %.1f from its corners' center and %.1f "
			% [data.parts[part], middle, near, out] + "outside their box %s to %s" % [low, high])


func test_the_triangles_are_within_the_limit_in_one_draw() -> void:
	var reveal := await _shown_reveal()
	if reveal == null:
		return
	var meshes := reveal.model.find_children("*", "MeshInstance3D", true, false)
	eq(meshes.size(), 1, "mesh instances")
	var toy := reveal.model.get_node("Toy") as MeshInstance3D
	eq(toy.mesh.get_surface_count(), 1, "surfaces")
	eq(toy.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "one shadow")
	var corners: PackedInt32Array = (toy.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var triangles := corners.size() / 3
	check(triangles > 0 and triangles <= ModelData.MAX_TRIANGLES, "triangles: got %d" % triangles)
	eq(reveal.model.data.triangles, triangles, "the count in the data")


func test_the_parts_start_on_their_pieces_and_end_at_their_places() -> void:
	var reveal := await _shown_reveal()
	if reveal == null:
		return
	var puzzle := _puzzle(_id())
	var done := _done(puzzle)
	var data := reveal.model.data
	reveal.pose(THICK_S)
	for piece in puzzle.pieces:
		var lies := _on_stand(reveal, _node(reveal, done, piece.id)).origin
		var part := reveal.model.part(piece.id).position + reveal.model.position
		var gap := Vector2(lies.x - part.x, lies.y - part.y).length()
		check(gap < 0.1, "%s: piece at %s, its part at %s" % [piece.id, lies, part])
	reveal.pose(Reveal.LENGTH_S)
	check(reveal.model.visible, "the model shows at the end")
	for i in data.parts.size():
		var node := reveal.model.part(data.parts[i])
		var home := Transform3D(Basis.IDENTITY, data.middles[i] + Vector3.UP * data.base_height)
		check(node.transform.is_equal_approx(home), "%s: got %s, want %s" % [data.parts[i], node.transform, home])
	for node in reveal.pieces:
		check(not node.visible, "a piece that handed over is gone")


func test_the_model_and_its_trophy_stay_in_the_picture() -> void:
	for trophy: Color in [Color(0, 0, 0, 0), WINNER]:
		var reveal := await _shown_reveal(trophy)
		if reveal == null:
			return
		_check_inside("%s %s" % [_id(), trophy.a], _puzzle(_id()), _boxes(reveal))
		unmount()


func test_the_trophys_stand_wears_the_winners_color() -> void:
	var reveal := await _shown_reveal(WINNER)
	if reveal == null:
		return
	eq(reveal.model.material.get_shader_parameter("winner"), Vector4(WINNER.r, WINNER.g, WINNER.b, 1.0), "winner")
	var data := reveal.model.data
	var marks: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
	var stand := data.parts.find(ModelData.STAND)
	var accented := 0
	for mark in marks:
		accented += int(int(mark.x + 0.5) == stand and mark.y > 0.0)
	check(accented > 0, "accented corners on the stand: got %d" % accented)


func test_a_one_color_model_paints_as_its_rule_says_and_others_not_at_all() -> void:
	var reveal := await _shown_reveal()
	if reveal == null:
		return
	if reveal.model.data.from_piece_colors:
		var puzzle := _puzzle(_id())
		_check_paint(reveal, puzzle, _done(puzzle))
		return
	reveal.pose(THICK_S)
	eq(reveal.model.material.get_shader_parameter("paint_parts"), 0, "parts in a piece's color")


## Per part, how many corners carry what a small model must not lose: the winner's color, a window's light, what only
## a trophy has, and the face.
func _marked(data: ModelData) -> Array[Vector4i]:
	var out: Array[Vector4i] = []
	out.resize(data.parts.size())
	var marks: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
	var more: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV2]
	for i in marks.size():
		out[int(marks[i].x + 0.5)] += Vector4i(int(marks[i].y > 0.0), int(more[i].y > 0.9), int(more[i].x > 0.5),
			int(more[i].x < -0.5))
	return out


func test_the_light_size_has_every_part_and_keeps_its_accents_and_glow() -> void:
	var data := _data()
	if data == null:
		return
	var small := data.light() as ModelData
	check(small.fits(_piece_ids()), "light data: does not fit %s" % [_piece_ids()])
	var counts := _corners(small)
	var big := _marked(data)
	var kept := _marked(small)
	for i in data.parts.size():
		check(counts[i] > 0, "light corners for %s: got 0, want some" % data.parts[i])
		for k in 4:
			check(big[i][k] == 0 or kept[i][k] > 0, "%s mark %d: got 0 in the light size" % [data.parts[i], k])


func test_the_light_size_is_within_its_limit_in_one_draw() -> void:
	var data := _data()
	if data == null:
		return
	var toy_model := ToyModel.new(data.light())
	eq(toy_model.find_children("*", "MeshInstance3D", true, false).size(), 1, "light mesh instances")
	var toy := toy_model.get_node("Toy") as MeshInstance3D
	eq(toy.mesh.get_surface_count(), 1, "light surfaces")
	var corners: PackedInt32Array = (toy.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var triangles := corners.size() / 3
	check(triangles > 0 and triangles <= ModelData.MAX_LIGHT_TRIANGLES,
		"light triangles: got %d, want 1 to %d" % [triangles, ModelData.MAX_LIGHT_TRIANGLES])
	eq(toy_model.data.triangles, triangles, "the count in the light data")
	toy_model.free()


func test_the_light_size_stays_in_the_models_box() -> void:
	var data := _data()
	if data == null:
		return
	var small := data.light() as ModelData
	var box := small.bounds.grow(0.001)
	var outside := 0
	var points: PackedVector3Array = small.arrays[Mesh.ARRAY_VERTEX]
	for point in points:
		outside += int(not box.has_point(point))
	check(not points.is_empty() and outside == 0, "light corners outside %s: got %d, want 0" % [box, outside])


func test_the_saved_data_is_a_fresh_build() -> void:
	var saved := _data()
	if saved == null:
		return
	var built := Sizes.build(load("res://tools/models/%s.gd" % _id()))
	var names: Array[String] = []
	for property in built.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and property["usage"] & PROPERTY_USAGE_STORAGE:
			names.append(property["name"])
	check(names.has("arrays") and names.has("middles"), "stored fields: %s" % [names])
	for field in names:
		check(saved.get(field) == built.get(field), "%s differs from a fresh build; run tools/build_model.gd" % field)
