## The line around a piece: as wide everywhere as asked, whatever its corners.
extends "res://tests/case.gd"

const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const Models := preload("res://scripts/models.gd")

const WIDTH := 2.0


func test_a_round_line_has_no_teeth() -> void:
	var round_line := PackedVector2Array()
	for i in 24:
		round_line.append(Vector2.from_angle(TAU * i / 24.0) * 8.0)
	var far := 0.0
	var near := INF
	for point in _points(round_line):
		far = maxf(far, point.length())
		near = minf(near, point.length())
	check(absf(far - 9.0) < 0.05, "smooth outside: %f" % far)
	check(absf(near - 7.0) < 0.05, "smooth inside: %f" % near)


func test_square_and_sharp_corners_are_filled_to_their_tip_either_way_around() -> void:
	var square := PackedVector2Array([Vector2(-5, -5), Vector2(5, -5), Vector2(5, 5), Vector2(-5, 5)])
	var turned := square.duplicate()
	turned.reverse()
	for line: PackedVector2Array in [square, turned]:
		for point in _points(line):
			var at := point.abs()
			check(at.is_equal_approx(Vector2(6, 6)) or at.is_equal_approx(Vector2(4, 4)), "a corner at %s" % point)
	# The tip of a 60 degree corner lies twice the half width out.
	var tip := 0.0
	for point in _points(PackedVector2Array([Vector2.from_angle(0) * 8.0, Vector2.from_angle(TAU / 3.0) * 8.0,
			Vector2.from_angle(TAU * 2.0 / 3.0) * 8.0])):
		tip = maxf(tip, point.length())
	check(absf(tip - 10.0) < 0.01, "a sharp tip: %f" % tip)


func test_a_needle_corner_does_not_shoot_out() -> void:
	for point in _points(PackedVector2Array([Vector2(0, 0), Vector2(20, 0.2), Vector2(0, 0.4)])):
		check(point.x < 20.0 + WIDTH * 2.0, "kept near its corner: %s" % point)


func _points(corners: PackedVector2Array) -> PackedVector2Array:
	var m := Models.Mesher.new()
	Shapes.outline(m, corners, Vector2(WIDTH, 0.0), Color.WHITE)
	var out := PackedVector2Array()
	var vertices: PackedVector3Array = m.mesh(StandardMaterial3D.new()).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for vertex in vertices:
		out.append(Vector2(vertex.x, vertex.z))
	return out
