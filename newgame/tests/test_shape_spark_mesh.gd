## The fireworks' cheap cards: a spark's mesh covers its head, its glint's arms and its tail without covering empty sky
## or drawing a part twice, and the shader does per pixel only what that kind of spark needs.
extends "res://tests/case.gd"

const SparkMesh := preload("res://scripts/shape/shape_spark_mesh.gd")
const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")
const SHADER_FILE := "res://scripts/shape/shape_fireworks.gdshader"
## The vertex's part, as written in UV2.x: the octagon's corners, an arm's foot and tip, the tail's strip.
const CORNER := 0
const FOOT := 1
const TIP := 2
const TAIL := 3
## A made-up card: head radius 1, arms from there to 2, half as wide as 0.2 at the foot and 0.05 at the tip.
const RADIUS := 1.0
const REACH := 2.0
const FOOT_HALF := 0.2
const TIP_HALF := 0.05
## tan(22.5 degrees): half an octagon's side over its distance from the middle.
const DIAGONAL := 0.41421356


func _arrays() -> Array:
	return SparkMesh.mesh().surface_get_arrays(0)


## The head's and arms' triangles, their corners put where the shader puts them for the made-up card.
func _head() -> Array[PackedVector2Array]:
	var arrays := _arrays()
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var across: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var parts: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var out: Array[PackedVector2Array] = []
	for first in range(0, index.size(), 3):
		var triangle := PackedVector2Array()
		for i in 3:
			var n := index[first + i]
			var part := int(parts[n].x)
			if part == TAIL:
				break
			var far := REACH if part == TIP else RADIUS
			var half: float = [DIAGONAL * RADIUS, FOOT_HALF, TIP_HALF][part]
			triangle.append(Vector2(at[n].x, at[n].y) * far + across[n] * half)
		if triangle.size() == 3:
			out.append(triangle)
	return out


func _area(triangles: Array[PackedVector2Array]) -> float:
	var sum := 0.0
	for t in triangles:
		sum += absf((t[1] - t[0]).cross(t[2] - t[0])) / 2.0
	return sum


func test_head_and_arms_are_an_octagon_and_four_thin_arms() -> void:
	# Octagon: 8 tan(22.5) r r = 3.31371. Each arm: length 1 x (0.2 + 0.05) = 0.25; four are 1.
	var area := _area(_head())
	check(absf(area - 4.31371) < 0.001, "area: got %.5f, want 4.31371" % area)


func test_no_point_of_head_or_arms_is_covered_twice() -> void:
	var triangles := _head()
	var twice := 0
	var bare := 0
	# Off the lines x = 0, y = 0 and the diagonals, where triangles meet.
	for i in 90:
		for j in 90:
			var p := Vector2(-2.2 + i * 0.0487 + 0.0013, -2.2 + j * 0.0491 + 0.0029)
			var hits := 0
			for t in triangles:
				if Geometry2D.point_is_inside_triangle(p, t[0], t[1], t[2]):
					hits += 1
			var q := p.abs()
			var inside := maxf(q.x, q.y) < 0.99 and q.x + q.y < 1.40
			twice += int(hits > 1)
			bare += int(inside and hits == 0)
	eq(twice, 0, "points covered twice")
	eq(bare, 0, "points of the octagon not covered")


func test_the_tail_is_a_strip_of_its_own_drawn_after_the_head() -> void:
	var arrays := _arrays()
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var parts: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kinds: Array[bool] = []
	var rows: Array[int] = []
	for first in range(0, index.size(), 3):
		var tail := 0
		for i in 3:
			var n := index[first + i]
			if int(parts[n].x) == TAIL:
				tail += 1
				if not rows.has(int(at[n].y)):
					rows.append(int(at[n].y))
		check(tail == 0 or tail == 3, "triangle %d mixes the tail and the head" % int(first / 3.0))
		kinds.append(tail == 3)
	rows.sort()
	# Rows 1 to 6 of the old card: row 0 lay ahead of the spark, where no tail is.
	eq(rows, [1, 2, 3, 4, 5, 6] as Array[int], "the tail's rows")
	eq(kinds.count(true), 10, "the tail's triangles")
	eq(kinds.find(true), kinds.size() - 10, "they come last")


func test_the_fireworks_and_their_warm_up_use_the_spark_mesh() -> void:
	var want: PackedVector3Array = _arrays()[Mesh.ARRAY_VERTEX]
	var node := Fireworks.new()
	var warm := Fireworks.warm_up_node()
	for each: MultiMeshInstance3D in [node, warm]:
		var got: PackedVector3Array = each.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		eq(got, want, "%s mesh" % each.name)
	node.free()
	warm.free()


## The shader's code, without comments, from one function's line to the next function.
func _stage(name: String) -> PackedStringArray:
	var out := PackedStringArray()
	var inside := false
	for line in FileAccess.get_file_as_string(SHADER_FILE).split("\n"):
		var code := line.get_slice("//", 0)
		if code.begins_with("void "):
			inside = code.begins_with("void %s()" % name)
		if inside:
			out.append(code.strip_edges())
	return out


func test_a_pixel_pays_for_a_power_and_dice_only_in_the_golden_grains() -> void:
	var lines := _stage("fragment")
	check(lines.size() > 10, "the fragment stage is there")
	var powers := PackedStringArray()
	var dice := PackedStringArray()
	for line in lines:
		if line.contains("pow("):
			powers.append(line.get_slice("=", 0).strip_edges())
		if line.contains("dice("):
			dice.append(line.get_slice("=", 0).strip_edges())
	eq(powers, PackedStringArray(["tail"]), "lines with a power")
	eq(dice, PackedStringArray(["float chance", "float flick"]), "lines with dice, both in the grains")


func test_a_spark_dimmer_than_one_step_collapses() -> void:
	var code := "\n".join(_stage("vertex"))
	var shader := FileAccess.get_file_as_string(SHADER_FILE)
	check(shader.contains("const float LEAST = 1.0 / 255.0;"), "one step of brightness is named")
	check(code.contains("max(light.x, max(light.y, light.z)) < LEAST"), "and a darker spark is not alive")
