## The paint rule of a one-color animal (paint_case.gd) on a small made-up model: a block for each piece of the puzzle
## with the most pieces, a stand, and an eye on the piece placed last.
extends "res://tests/paint_case.gd"

const Mesher := preload("res://tools/models/kit/block_mesher.gd")

## Eleven pieces, the most there are, so the latest timing there is.
const PUZZLE := "windmill"
const WIDE := 3.0


func _block(m: Mesher, part: int, at: Vector2, color: Color) -> void:
	m.part = part
	m.prism(Mesher.ring_points(at, WIDE, 4), Vector3(-2.0, 2.0, 0.3), color)


func _made_up(puzzle: Puzzle, flag: bool) -> ModelData:
	var out := ModelData.new()
	var m := Mesher.new()
	for i in puzzle.pieces.size():
		var at := Vector2(-20.0 + 4.0 * i, 10.0 + 2.0 * i)
		_block(m, i, at, Color.GRAY)
		out.parts.append(puzzle.pieces[i].id)
		out.middles.append(Vector3(at.x, at.y, 0))
		out.back_thick.append(Vector2(0, 8))
	out.parts.append(ModelData.STAND)
	out.middles.append(Vector3.ZERO)
	out.back_thick.append(Vector2.ZERO)
	_block(m, puzzle.pieces.size(), Vector2.ZERO, Color.WHITE)
	m.face = true
	# The piece placed first in _done() is the puzzle's last; the eye sits on it, the worst place for "eyes last".
	_block(m, puzzle.pieces.size() - 1, Vector2(20.0, 30.0), Color.BLACK)
	out.arrays = m.arrays(func(_at: Vector3, _normal: Vector3, _of: int) -> float: return 1.0)
	out.from_piece_colors = flag
	out.ground = -20.0
	out.bounds = AABB(Vector3(-30, -5, -5), Vector3(60, 60, 10))
	return out


func _shown(flag: bool) -> Reveal:
	var puzzle := _puzzle(PUZZLE)
	var reveal := Reveal.new()
	reveal.setup(_done(puzzle), puzzle, StandardMaterial3D.new())
	reveal.add_model(_made_up(puzzle, flag))
	await mount(reveal, Vector2i(100, 100))
	return reveal


func test_each_part_swells_in_its_pieces_color_and_is_painted_over_before_the_fireworks() -> void:
	var reveal := await _shown(true)
	var puzzle := _puzzle(PUZZLE)
	eq(puzzle.pieces.size(), 11, "the most pieces")
	_check_paint(reveal, puzzle, _done(puzzle))


func test_a_model_without_the_mark_keeps_its_own_paint_all_along() -> void:
	var reveal := await _shown(false)
	for t: float in [1.4, 1.9, 6.0]:
		reveal.pose(t)
		eq(reveal.model.material.get_shader_parameter("paint_parts"), 0, "parts in a piece's color at %.1f" % t)


func test_the_light_size_takes_the_pieces_colors_too() -> void:
	var puzzle := _puzzle(PUZZLE)
	var data := _made_up(puzzle, true)
	data.light_arrays = data.arrays
	var model := ToyModel.new(data.light())
	var colors: Array[Color] = []
	for piece in puzzle.pieces:
		colors.append(piece.color)
	colors.append(Color(0, 0, 0, 0))
	model.set_piece_colors(colors)
	var paint: Variant = model.material.get_shader_parameter("part_paint")
	var red := -1.0
	if paint != null:
		var rows: PackedVector4Array = paint
		red = rows[0].x
	eq(red, puzzle.pieces[0].color.r, "first color's red")
	model.free()
