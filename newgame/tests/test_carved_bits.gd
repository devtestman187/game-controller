## The small carved pieces of the one-color animals (tools/models/kit/carved_bits.gd and face_bits.gd).
extends "res://tests/case.gd"

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Shapes := preload("res://tools/models/kit/carved_shapes.gd")
const Bits := preload("res://tools/models/kit/carved_bits.gd")
const Face := preload("res://tools/models/kit/face_bits.gd")


## One piece by name, drawn alone by a fresh mesher in the big or the light size.
func _drawn(piece: String, little: bool) -> Array:
	Mesher.small = little
	var m := Mesher.new()
	var here := Transform3D.IDENTITY
	var square: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	match piece:
		"stone":
			Bits.stone(m, here, Vector3(2, 2, 2), Color.RED)
		"horn":
			Bits.horn(m, Vector3.ZERO, Vector3(0, 8, 0), 3.0, Color.RED)
		"leaf":
			Bits.leaf(m, here, Vector3(4, 3, 1), square, Color.RED)
		"collar":
			Bits.collar(m, here, 8.0, 2.0, Color.RED)
		"claws":
			Bits.claws(m, Vector3.ZERO, Vector2(0, 1), 1.5, Color.RED)
		"mark":
			Bits.mark(m, here, 3.0, Color.RED)
		"eye":
			Face.eye(m, here, Basis.IDENTITY, 1.0, Color.GREEN)
		"smile":
			var skin := Shapes.new()
			skin.egg(Vector3.ZERO, Vector3(10, 10, 10), Color.BLUE)
			Face.smile(m, skin, here, Vector2(4, -2), 2.5)
	Mesher.small = false
	check(not m.face, "%s leaves the mesher's face mark set" % piece)
	if m.corner_count() == 0:
		return []
	return m.arrays(func(_at: Vector3, _n: Vector3, _part: int) -> float: return 1.0)


func _count(arrays: Array) -> int:
	if arrays.is_empty():
		return 0
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	return index.size() / 3


func test_each_piece_has_its_triangles_in_both_sizes() -> void:
	# [big, light]. A lathe gives 2 triangles a side for each stretch, 1 where the stretch ends in a point.
	# stone: stretches 1+2+2+1 = 6 a side, 7 sides then 5. horn: 2+2+1 = 5 a side, 6 then 5.
	# collar: 4 stretches = 8 a side, 10 then 7. claws: 3 stones, 6 a side, 5 sides then 4.
	# leaf with 4 corners: 2 faces of 2, walls 8, two chamfers of 8 = 28; light: the 2 faces alone = 4.
	# mark with 7 sides: face 5, walls 14, chamfer 14 = 33; light: the face of 5 sides = 3.
	# eye: 3 a side over rounds of 20, 20, 18, 12, 8 sides = 78; light 13, 13, 12, 8, 5 = 51.
	var want := {"stone": [42, 30], "horn": [30, 25], "collar": [80, 56], "claws": [90, 72], "leaf": [28, 4],
		"mark": [33, 3], "eye": [234, 153]}
	for piece: String in want:
		var both: Array = want[piece]
		eq(_count(_drawn(piece, false)), both[0], "%s triangles" % piece)
		eq(_count(_drawn(piece, true)), both[1], "%s light triangles" % piece)


func test_the_smile_has_fewer_triangles_in_the_light_size() -> void:
	var big := _count(_drawn("smile", false))
	var little := _count(_drawn("smile", true))
	check(little > 0 and little < big, "smile: light %d, want some and under the big size's %d" % [little, big])


func test_eyes_and_smile_are_the_face_and_nothing_else_is() -> void:
	for piece: String in ["stone", "horn", "leaf", "collar", "claws", "mark", "eye", "smile"]:
		var arrays := _drawn(piece, false)
		var marked := 0
		var all := 0
		if not arrays.is_empty():
			var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
			all = marks.size()
			for more in marks:
				marked += int(more.x < -0.5)
		check(all > 0, "%s corners: got 0, want some" % piece)
		eq(marked, all if piece in ["eye", "smile"] else 0, "%s corners marked as face" % piece)


func test_the_smile_lies_on_the_skin() -> void:
	var skin := Shapes.new()
	skin.egg(Vector3.ZERO, Vector3(10, 10, 10), Color.BLUE)
	# A look from the front at (0, 0) meets the egg's front side: its flat face there is at 0.93 of the radius.
	var at := Face.on(skin, Transform3D.IDENTITY, Vector2.ZERO)
	check(absf(at.origin.z - 9.3) < 0.1, "front of the skin: got z %s, want 9.3" % at.origin.z)
