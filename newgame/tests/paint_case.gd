## The rule of a one-color animal (model_data.gd, from_piece_colors): every part swells out in the color of its piece,
## its own paint then runs over it, part by part as the pieces were placed, all before the first firework bursts, and
## the marked face (eyes, smile) comes last.
extends "res://tests/picture_case.gd"

const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")
const ModelData := preload("res://scripts/shape/models/model_data.gd")

## The pieces have not yet begun to hand over; the step between the moments looked at.
const SWEEP_FROM_S := 0.9
const SWEEP_STEP_S := 0.01
## A part this wide, of its full width, has begun to swell.
const SEEN := 0.01


## How much of its own paint a corner shows, 0 (the piece's color) to 1: the toy shader's rule.
func _own_share(model: ToyModel, at: Vector3, marks: Vector2, more: Vector2) -> float:
	var part := int(marks.x + 0.5)
	var parts: Variant = model.material.get_shader_parameter("paint_parts")
	if parts == null or (int(parts) >> part) & 1 == 0:
		return 1.0
	if more.x < -0.5:
		return model.material.get_shader_parameter("face_paint")
	var paint: PackedVector4Array = model.material.get_shader_parameter("part_paint")
	var soft: float = model.material.get_shader_parameter("run_soft")
	return clampf((at.y - paint[part].w) / soft + 0.5, 0.0, 1.0)


## The least and the most own paint of each part's corners (x, y), and in the last entry those of the face's.
func _shares(model: ToyModel) -> Array[Vector2]:
	var arrays := model.data.arrays
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var more: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var out: Array[Vector2] = []
	out.resize(model.data.parts.size() + 1)
	out.fill(Vector2(2.0, -1.0))
	for i in points.size():
		var own := _own_share(model, points[i], marks[i], more[i])
		var k := model.data.parts.size() if more[i].x < -0.5 else int(marks[i].x + 0.5)
		out[k] = Vector2(minf(out[k].x, own), maxf(out[k].y, own))
	return out


func _check_colors(reveal: Reveal, puzzle: Puzzle) -> void:
	var model := reveal.model
	var set_parts: Variant = model.material.get_shader_parameter("paint_parts")
	var parts := 0
	if set_parts != null:
		parts = set_parts
	var paint: Variant = model.material.get_shader_parameter("part_paint")
	eq((parts >> model.part_index(ModelData.STAND)) & 1, 0, "the stand keeps its own paint")
	for piece in puzzle.pieces:
		var k := model.part_index(piece.id)
		eq((parts >> k) & 1, 1, "%s is painted over its piece's color" % piece.id)
		var got := Color.BLACK
		if paint != null:
			got = Color(paint[k].x, paint[k].y, paint[k].z)
		check(got.is_equal_approx(Color(piece.color, 1.0)), "%s: color got %s, want %s" % [piece.id, got, piece.color])


## Looks at the ending moment by moment, up to the first burst.
func _check_paint(reveal: Reveal, puzzle: Puzzle, done: Done) -> void:
	_check_colors(reveal, puzzle)
	var data := reveal.model.data
	var burst_s: float = Fireworks.PLACES[0].z
	var face := data.parts.size()
	var swelled := {}
	var painted := {}
	var face_from := INF
	var parts_done := INF
	var shares: Array[Vector2] = []
	for step in int(round((burst_s - SWEEP_FROM_S) / SWEEP_STEP_S)) + 1:
		var t := SWEEP_FROM_S + step * SWEEP_STEP_S
		reveal.pose(t)
		shares = _shares(reveal.model)
		var all_done := true
		for piece in puzzle.pieces:
			var k := data.parts.find(piece.id)
			if not swelled.has(piece.id) and reveal.model.part(piece.id).scale.x > SEEN:
				swelled[piece.id] = t
				check(shares[k].y == 0.0, "%s begins to swell: own paint got %s, want 0" % [piece.id, shares[k].y])
			if not painted.has(piece.id) and shares[k].y > 0.0:
				painted[piece.id] = t
			all_done = all_done and shares[k].x == 1.0
		if all_done:
			parts_done = minf(parts_done, t)
		if shares[face].y > 0.0:
			face_from = minf(face_from, t)
	for i in done.pieces.size():
		var id := done.pieces[i].piece.id
		check(painted.has(id), "%s: paint began by the first burst" % id)
		if i > 0 and painted.has(id):
			var before := done.pieces[i - 1].piece.id
			check(painted[id] > painted.get(before, INF), "%s painted at %s, after %s at %s"
				% [id, painted[id], before, painted.get(before)])
	for k in shares.size():
		check(shares[k].x == 1.0, "at the first burst part %d (%d is the face): own paint got %s, want 1"
			% [k, face, shares[k].x])
	check(face_from < INF and face_from >= parts_done, "the face comes last: face at %s, parts done at %s"
		% [face_from, parts_done])
