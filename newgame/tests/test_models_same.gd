## models.gd works out each corner of a shape once and shares it: every corner, normal and color must come out as they
## did when each triangle had its own (models_before.gd), in the same order and to the last bit. And how many there are,
## counted by hand.
extends "res://tests/case.gd"

const Models := preload("res://scripts/models.gd")
const Before := preload("res://tests/models_before.gd")

const PAINT := Color(0.25, 0.5, 0.75)
const AT := Vector3(0.3, -1.7, 2.9)
## Sizes as the game uses them: plain, thin, mirrored, and so small that a side nearly vanishes.
const SIZES_3D: Array[Vector3] = [Vector3.ONE, Vector3(0.34, 0.22, 0.42), Vector3(12.5, 0.05, 3.1), Vector3(-1, 2, 0.7),
	Vector3(1e-4, 1, 1e-4)]


static func _turns() -> Array[Basis]:
	return [Basis.IDENTITY, Basis(Vector3.RIGHT, 0.7), Basis(Vector3(1, 2, -3).normalized(), 2.1),
		Basis.from_scale(Vector3(1, 1, -2))]


# The first corner that differs, or -1.
func _first_unlike(got: PackedByteArray, want: PackedByteArray, bytes_each: int) -> int:
	if got == want:
		return -1
	for i in mini(got.size(), want.size()):
		if got[i] != want[i]:
			return i / bytes_each
	return mini(got.size(), want.size()) / bytes_each


func _same(shape: StringName, given: Array) -> void:
	var what := "%s %s" % [shape, given]
	var now := Models.Mesher.new()
	var before := Before.new()
	now.callv(shape, given)
	before.callv(shape, given)
	check(before.points.size() > 0, what + ": the old one has corners")
	# As bytes: 0.0 and -0.0 count as different, and no almost-equal passes.
	eq(_first_unlike(now._points.to_byte_array(), before.points.to_byte_array(), 12), -1, what + ": first other corner")
	eq(_first_unlike(now._normals.to_byte_array(), before.normals.to_byte_array(), 12), -1, what + ": first other normal")
	eq(_first_unlike(now._colors.to_byte_array(), before.colors.to_byte_array(), 16), -1, what + ": first other color")


func test_a_ball_keeps_every_corner() -> void:
	for radii in SIZES_3D:
		for detail: Vector2i in [Vector2i(10, 6), Vector2i(14, 9), Vector2i(3, 1), Vector2i(7, 2)]:
			# A whole ball, a dome, and a cap.
			for to_angle: float in [PI, PI * 0.5, 0.9]:
				if detail.y == 1 and to_angle == PI:
					# One ring from pole to pole has no side at all.
					continue
				_same(&"ball", [AT, radii, PAINT, detail, to_angle])


func test_a_box_keeps_every_corner() -> void:
	for size in SIZES_3D + ([Vector3(1, 0, 1)] as Array[Vector3]):
		for turn in _turns():
			_same(&"box", [AT, size, PAINT, turn])


func test_a_cylinder_keeps_every_corner() -> void:
	# Straight, leaning in, leaning out, and a cone to a tip.
	for shape: Vector3 in [Vector3(1, 1, 2), Vector3(0.78, 0.6, 0.95), Vector3(0.2, 0.9, 0.14), Vector3(0.5, 0, 1.3)]:
		for segments: int in [3, 7, 12]:
			for turn in _turns():
				_same(&"cylinder", [AT, shape, PAINT, segments, turn])


func test_loose_triangles_keep_every_corner() -> void:
	var p: PackedVector3Array = [Vector3.ZERO, Vector3(1, 0, 0), Vector3(0, 0, 1)]
	for out: Vector3 in [Vector3.UP, Vector3.DOWN]:
		_same(&"tri", [p, PAINT, PackedVector3Array([out, out, out])])
		_same(&"flat", [p[0], p[1], p[2], PAINT, out])
		_same(&"flat", [p[0], p[2], p[1], PAINT, out])
	# Two corners in one place: no way out at all.
	_same(&"flat", [p[0], p[1], p[1], PAINT, Vector3.UP])


## Few corners: the engine warns of each that has no way out, and makes its normal zero.
func test_a_shape_with_no_size_one_way_or_no_normals_keeps_every_corner() -> void:
	_same(&"ball", [AT, Vector3(1, 0, 1), PAINT, Vector2i(4, 3), PI])
	_same(&"cylinder", [AT, Vector3(1, 1, 0), PAINT, 3])
	_same(&"cylinder", [AT, Vector3(1, 0.5, 0), PAINT, 3])
	# Normals handed in that are no numbers: no comparison with them is true.
	var none := Vector3(NAN, NAN, NAN)
	_same(&"tri", [PackedVector3Array([AT, AT + Vector3.RIGHT, AT + Vector3.BACK]), PAINT,
		PackedVector3Array([none, none, none])])


func test_the_triangles_of_each_shape() -> void:
	var count := func(shape: Callable) -> int:
		var m := Models.Mesher.new()
		shape.call(m)
		return m.triangles()
	# Two for each of 14 x 9 faces, but one in the top and in the bottom ring: 2 x 126 - 28.
	eq(count.call(func(m: Models.Mesher) -> void: m.ball(AT, Vector3.ONE, PAINT, Vector2i(14, 9))), 224, "ball")
	# A dome's lowest ring has no pole, so only the top ring is single: 2 x 24 - 8.
	eq(count.call(func(m: Models.Mesher) -> void: m.ball(AT, Vector3.ONE, PAINT, Vector2i(8, 3), 1.5)), 40, "dome")
	eq(count.call(func(m: Models.Mesher) -> void: m.box(AT, Vector3.ONE, PAINT)), 12, "box")
	# A side of two, and one on each end; a cone has one on its side and no upper end.
	eq(count.call(func(m: Models.Mesher) -> void: m.cylinder(AT, Vector3.ONE, PAINT, 7)), 28, "cylinder")
	eq(count.call(func(m: Models.Mesher) -> void: m.cylinder(AT, Vector3(1, 0, 1), PAINT, 7)), 14, "cone")
