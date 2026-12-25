## How the finished windmill looks: the trophy's accents, the two repairs of the mockup, the lights of the evening and
## the stand-in that warms the shader. Vertex marks: UV is (part, accent), UV2 is (trophy only, glow).
extends "res://tests/case.gd"

const ToyModel := preload("res://scripts/shape/models/toy_model.gd")
const Builder := preload("res://tools/models/windmill.gd")
const BLUE_PLAYER := Color("#2e86de")
## The mockup's trophy: ring, door, balcony trim, the four sail tips, and the flag on the cap.
const ACCENTED: Array[String] = ["cap", "door", "extra", "sail down", "sail left", "sail right", "sail up", "tower"]


func _points() -> PackedVector3Array:
	return Builder.build().arrays[Mesh.ARRAY_VERTEX]


func _marks(which: int) -> PackedVector2Array:
	return Builder.build().arrays[which]


func _winner(model: ToyModel) -> Variant:
	return model.material.get_shader_parameter("winner")


func test_the_trophy_takes_the_winners_color_and_the_plain_model_none() -> void:
	var data := Builder.build()
	var plain := ToyModel.new(data)
	var trophy := ToyModel.new(data, BLUE_PLAYER)
	eq(_winner(plain), Vector4(0, 0, 0, 0), "plain: no winner")
	eq(_winner(trophy), Vector4(BLUE_PLAYER.r, BLUE_PLAYER.g, BLUE_PLAYER.b, 1.0), "trophy: the player's blue")
	plain.free()
	trophy.free()


func test_the_accents_are_where_the_mockup_has_them_and_only_the_cap_has_a_flag() -> void:
	var marks := _marks(Mesh.ARRAY_TEX_UV)
	var extra := _marks(Mesh.ARRAY_TEX_UV2)
	var model := ToyModel.new(Builder.build())
	var accented: Array[String] = []
	var flagged: Array[String] = []
	for id: String in ["cap", "door", "extra", "hub", "meadow left", "meadow right", "sail down", "sail left",
			"sail right", "sail up", "sun", "tower"]:
		var index := model.part_index(id)
		for i in marks.size():
			if int(marks[i].x) != index:
				continue
			if marks[i].y > 0.0 and not accented.has(id):
				accented.append(id)
			if extra[i].x > 0.5 and not flagged.has(id):
				flagged.append(id)
	eq(accented, ACCENTED, "parts with accents")
	eq(flagged, ["cap"] as Array[String], "parts with trophy-only shapes")
	model.free()


func test_no_pale_rim_between_the_ring_and_the_grass() -> void:
	# The grass is GREEN #27AE60 moved 0.55 of the way to #B9DDA8, by hand: (119.3, 199.85, 135.6) / 255.
	var grass := Color(119.3 / 255.0, 199.85 / 255.0, 135.6 / 255.0)
	var points := _points()
	var marks := _marks(Mesh.ARRAY_TEX_UV)
	var colors: PackedColorArray = Builder.build().arrays[Mesh.ARRAY_COLOR]
	var seen := 0
	var palest := 0.0
	for i in points.size():
		var p := points[i]
		var out := Vector2(p.x, p.z).length()
		# The grass's outer edge: radius 21.6 to 21.9, height 0.1 to 0.5, no accent (the ring has one).
		if out > 21.55 and out < 21.95 and p.y > 0.05 and p.y < 0.55 and marks[i].y == 0.0:
			seen += 1
			palest = maxf(palest, colors[i].get_luminance())
	check(seen > 0, "corners at the grass's edge: %d" % seen)
	check(palest <= grass.get_luminance() + 0.01, "edge %.3f is no paler than the grass %.3f" % [palest, grass.get_luminance()])


func test_no_lit_window_hides_behind_the_hanging_sail() -> void:
	var points := _points()
	var glow := _marks(Mesh.ARRAY_TEX_UV2)
	var lit := 0
	var hidden := 0
	for i in points.size():
		if glow[i].y < 0.9:
			continue
		lit += 1
		var p := points[i]
		# The front wall above the balcony, as wide as the sail that hangs before it.
		if absf(p.x) < 3.5 and p.z > 7.0 and p.y > 17.0 and p.y < 28.0:
			hidden += 1
	check(lit > 0, "there are lit windows")
	eq(hidden, 0, "lit corners behind the sail")


func test_the_shutters_show_beside_the_hanging_sail() -> void:
	var points := _points()
	var marks := _marks(Mesh.ARRAY_TEX_UV)
	var left := 0
	var right := 0
	for i in points.size():
		var p := points[i]
		# Part 0 is the tower; the windows are between heights 18.5 and 24.5, the sail reaches 4 to each side.
		if int(marks[i].x) == 0 and marks[i].y > 0.0 and p.y > 18.5 and p.y < 24.5 and p.z > 0.0:
			left += 1 if p.x < -4.5 else 0
			right += 1 if p.x > 4.5 else 0
	check(left > 0 and right > 0, "accented shutters left %d and right %d of the sail" % [left, right])


func test_the_evening_lights_are_two_numbers_that_start_at_the_day_values() -> void:
	var model := ToyModel.new(Builder.build())
	eq(model.material.get_shader_parameter("window_light"), 0.35, "windows by day")
	eq(model.material.get_shader_parameter("cloth_light"), 0.35, "cloth by day")
	model.set_lights(1.0, 0.12)
	eq(model.material.get_shader_parameter("window_light"), 1.0, "windows at dusk")
	eq(model.material.get_shader_parameter("cloth_light"), 0.12, "cloth at dusk")
	model.free()


func test_the_warm_up_stand_in_draws_with_the_models_shader_and_format() -> void:
	var stand_in := ToyModel.warm_up_node()
	var model := ToyModel.new(Builder.build())
	var toy := model.get_node_or_null("Toy") as MeshInstance3D
	check(stand_in != null and toy != null, "a stand-in and a model")
	if stand_in != null and toy != null:
		var paint := stand_in.material_override as ShaderMaterial
		check(paint != null and paint.shader != null, "it has a shader")
		if paint != null:
			eq(paint.shader, model.material.shader, "the model's shader")
		var small := stand_in.mesh as ArrayMesh
		eq(small.surface_get_array_len(0), 3, "one triangle")
		eq(small.surface_get_format(0), (toy.mesh as ArrayMesh).surface_get_format(0), "the same corner format")
	if stand_in != null:
		stand_in.free()
	model.free()
