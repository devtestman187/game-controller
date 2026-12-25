## The carving kit of the one-color animals (tools/models/kit/carved_skin.gd and piece_split.gd), on a made-up bar of
## two stones over two square pieces.
extends "res://tests/case.gd"

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Carved := preload("res://tools/models/kit/carved_skin.gd")
const Split := preload("res://tools/models/kit/piece_split.gd")
const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")


## Two squares of 10, centers at (20, 30) and (44, 30) on the board. Their box is x 15 to 49 and ends at y 35, so in
## model units (x from the box's middle, y up from its foot) the centers are (-12, 5) and (12, 5).
func _pieces() -> Puzzle:
	var out := Puzzle.new()
	for spot: Array in [["left", 20.0], ["right", 44.0]]:
		var piece := Piece.new()
		piece.id = spot[0]
		piece.outline = Outline.new(Outline.Kind.RECT, Outline.rect_corners(10, 10))
		var x: float = spot[1]
		piece.target = Vector2(x, 30)
		out.pieces.append(piece)
	return out


func _built(little: bool) -> Array:
	Mesher.small = little
	var m := Mesher.new()
	var skin := Carved.new()
	skin.egg(Vector3(-8, 6, 0), Vector3(11, 6, 6), Color.BLUE)
	skin.egg(Vector3(8, 6, 0), Vector3(11, 6, 6), Color.BLUE)
	skin.lay(m, Vector3(-23, -4, -10), Vector3(23, 16, 10), 2.2)
	Split.new(_pieces()).split(m, 0)
	Mesher.small = false
	return m.arrays(func(_at: Vector3, _n: Vector3, _part: int) -> float: return 1.0)


func _count(arrays: Array) -> int:
	if arrays[Mesh.ARRAY_INDEX] == null:
		return 0
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	return index.size() / 3


func test_a_face_goes_to_the_piece_whose_outline_is_nearest() -> void:
	var split := Split.new(_pieces())
	# At x -3 the left square's edge (-7) is 4 away and the right one's (7) is 10; at x 1 they are 8 and 6.
	eq(split.part_at(Vector3(-3, 5, 0)), 0, "part at x -3")
	eq(split.part_at(Vector3(1, 5, 4)), 1, "part at x 1")


func test_no_face_has_corners_in_two_parts() -> void:
	var arrays := _built(false)
	var seen: Array[int] = [0, 0]
	var torn := 0
	var wrong := 0
	if _count(arrays) > 0:
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for i in range(0, index.size(), 3):
			var part := int(marks[index[i]].x)
			torn += int(marks[index[i + 1]].x != part or marks[index[i + 2]].x != part)
			var mid := (points[index[i]] + points[index[i + 1]] + points[index[i + 2]]) / 3.0
			# The two squares mirror each other, so the line between their shares is x = 0.
			wrong += int(absf(mid.x) > 0.01 and part != int(mid.x > 0.0))
			seen[part] += 1
	check(seen[0] > 0 and seen[1] > 0, "faces per part: got %s, want some in both" % [seen])
	eq(torn, 0, "faces with corners in two parts")
	eq(wrong, 0, "faces not in the nearer piece's part")


func test_the_light_size_is_within_its_limit_and_has_fewer_faces() -> void:
	var big := _count(_built(false))
	var little := _count(_built(true))
	check(little > 0 and little <= ModelData.MAX_LIGHT_TRIANGLES, "light triangles: got %d" % little)
	check(little < big, "light %d, want under the big size's %d" % [little, big])


## An animal the size of the dragon must thin as a small one does: asked for 100 faces, the light size keeps 0.6 of
## them, 60, and has no light edges, so each face is one triangle.
func test_a_large_skin_thins_to_the_faces_asked_for() -> void:
	Mesher.small = true
	var m := Mesher.new()
	var skin := Carved.new()
	skin.most_faces = 100
	skin.egg(Vector3(-14, 18, 0), Vector3(20, 16, 16), Color.BLUE)
	skin.egg(Vector3(14, 26, 0), Vector3(18, 20, 14), Color.BLUE)
	skin.lay(m, Vector3(-38, -2, -20), Vector3(36, 50, 20), 2.5)
	Mesher.small = false
	var faces := m.corner_count() / 3
	check(faces > 0 and faces <= 60, "light faces of a large skin: got %d, want 1 to 60" % faces)


func test_the_same_input_gives_the_same_mesh() -> void:
	var one := _built(false)
	var two := _built(false)
	check(_count(one) > 0, "triangles: got 0, want some")
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		check(one[slot] == two[slot], "array %d differs between two builds" % slot)


func test_the_parts_are_the_pieces_at_their_places_and_the_stand() -> void:
	var data := ModelData.new()
	Split.new(_pieces()).parts_into(data)
	eq(data.parts, PackedStringArray(["left", "right", ModelData.STAND]), "parts")
	eq(data.middles.slice(0, 2), PackedVector3Array([Vector3(-12, 5, 0), Vector3(12, 5, 0)]), "middles")
	eq(data.back_thick.size(), 3, "back and thickness for each part")
