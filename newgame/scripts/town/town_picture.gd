## The statue of a puzzle that has no finished model: its pieces as a plain thick picture standing on the stand.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Stand := preload("res://scripts/town/town_stand.gd")

## The most the picture is wide or high, in the stand's units.
const MOST := 40.0
const THICK := 9.0
## Each piece stands this far in front of the one before, so that overlapping pieces do not flicker.
const STEP := 0.5
const CIRCLE_CORNERS := 20
const SIDE_SHADE := 0.22


static func add(m: Models.Mesher, puzzle: Puzzle) -> void:
	var shapes: Array[PackedVector2Array] = []
	var box := Rect2()
	for piece in puzzle.pieces:
		var corners := _corners(piece)
		if shapes.is_empty():
			box = Rect2(corners[0], Vector2.ZERO)
		for corner in corners:
			box = box.expand(corner)
		shapes.append(corners)
	if shapes.is_empty():
		return
	var scale := MOST / maxf(box.size.x, box.size.y)
	# The board's y grows downwards: the lowest corner stands on the stand.
	var foot := Vector2(box.get_center().x, box.end.y)
	for i in shapes.size():
		var up := PackedVector2Array()
		for corner in shapes[i]:
			up.append(Vector2(corner.x - foot.x, foot.y - corner.y) * scale + Vector2(0, Stand.HIGH + 0.5))
		_slab(m, up, i * STEP, puzzle.pieces[i].color)


static func _corners(piece: Piece) -> PackedVector2Array:
	var outline := piece.outline
	if outline.kind != Outline.Kind.CIRCLE:
		return outline.placed(piece.target, piece.target_angle_deg)
	var out := PackedVector2Array()
	for i in CIRCLE_CORNERS:
		out.append(piece.target + Vector2.from_angle(TAU * i / CIRCLE_CORNERS) * outline.radius)
	return out


static func _slab(m: Models.Mesher, shape: PackedVector2Array, forward: float, color: Color) -> void:
	var front := THICK * 0.5 + forward
	var back := -THICK * 0.5
	var cut := Geometry2D.triangulate_polygon(shape)
	for t in range(0, cut.size(), 3):
		m.flat(_at(shape[cut[t]], front), _at(shape[cut[t + 1]], front), _at(shape[cut[t + 2]], front), color,
			Vector3.BACK)
	var middle := Vector2.ZERO
	for corner in shape:
		middle += corner / shape.size()
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var away := (b - a).orthogonal()
		if away.dot((a + b) * 0.5 - middle) < 0.0:
			away = -away
		m.quad([_at(a, front), _at(b, front), _at(b, back), _at(a, back)], color.darkened(SIDE_SHADE),
			Vector3(away.x, away.y, 0).normalized())


static func _at(flat: Vector2, depth: float) -> Vector3:
	return Vector3(flat.x, flat.y, depth)
