## How the small toy shapes of a race are painted: unlit in their own colors, seen from both sides, see-through only where
## they fade, and turned to the camera only where they are flat and stand. Dirt's and drift's marks are one flat piece.
extends "res://tests/case.gd"

const Dirt := preload("res://scripts/race/race_dirt_meshes.gd")
const Drift := preload("res://scripts/race/race_drift_meshes.gd")
const Effects := preload("res://scripts/race/race_effect_meshes.gd")
const Leaves := preload("res://scripts/race/race_leaves.gd")
const SkyShow := preload("res://scripts/race/race_podium_sky.gd")


func _painted(shape: String, mesh: Mesh, fades: bool, turned: bool) -> void:
	var paint := mesh.surface_get_material(0) as StandardMaterial3D
	check(paint != null, "%s has a paint" % shape)
	if paint == null:
		return
	eq(paint.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED, "%s: unlit" % shape)
	check(paint.vertex_color_use_as_albedo and paint.vertex_color_is_srgb, "%s: in its own colors" % shape)
	eq(paint.cull_mode, BaseMaterial3D.CULL_DISABLED, "%s: from both sides" % shape)
	eq(paint.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA if fades else BaseMaterial3D.TRANSPARENCY_DISABLED,
		"%s: see-through" % shape)
	eq(paint.billboard_mode, BaseMaterial3D.BILLBOARD_ENABLED if turned else BaseMaterial3D.BILLBOARD_DISABLED,
		"%s: turned to the camera" % shape)
	eq(paint.billboard_keep_scale, turned, "%s: keeps its size when turned" % shape)


func test_each_shape_is_unlit_and_only_what_fades_is_see_through() -> void:
	_painted("clod", Dirt.kept_clod(), false, false)
	_painted("dust", Dirt.kept_dust(), true, false)
	_painted("wheel mark", Dirt.kept_mark(), true, false)
	_painted("skid mark", Drift.kept_mark(), true, false)
	_painted("smoke", Drift.kept_smoke(), true, true)
	_painted("blue spark", Drift.kept_blue(), false, true)
	_painted("orange spark", Drift.kept_orange(), false, true)
	_painted("flame", Drift.kept_flame(), false, false)
	_painted("star", Effects.kept_star(), false, false)
	_painted("arrow", Effects.kept_arrow(), false, false)
	_painted("puff", Effects.kept_puff(), false, false)
	_painted("leaf", Leaves.kept_leaf(), false, false)
	var sky := SkyShow.new(30.0, [Color.WHITE])
	sky.build_confetti()
	_painted("confetti", (sky.get_child(1) as MultiMeshInstance3D).multimesh.mesh, false, false)
	sky.free()


func test_a_mark_is_a_flat_piece_of_one_by_one_in_its_own_color() -> void:
	for spec: Array in [[Dirt.kept_mark(), Dirt.MARK], [Drift.kept_mark(), Drift.MARK]]:
		var mesh: ArrayMesh = spec[0]
		var ink: Color = spec[1]
		var arrays := mesh.surface_get_arrays(0)
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		eq(corners.size(), 6, "corners of two triangles")
		var box := AABB(corners[0], Vector3.ZERO)
		for corner in corners:
			box = box.expand(corner)
		eq(box, AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 0.0, 1.0)), "1 wide along x and 1 long along z")
		for i in corners.size():
			# A mesh keeps its normals in 16 bits a number.
			check(normals[i].distance_to(Vector3.UP) < 0.0001, "facing up: %s" % normals[i])
			eq(colors[i].to_html(), ink.to_html(), "its color")
