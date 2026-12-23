## The board's target lines fade as the rise begins instead of vanishing: for about 0.3 s one mesh of the lines alone
## lies over the plain board, its color on the way from the ink to the board's cream.
extends "res://tests/reveal_case.gd"

const View := preload("res://scripts/shape/shape_view.gd")

const INK := Color("#333333")
const CREAM := Color("#fff1d6")


func _ending() -> Array:
	var view := View.new(true)
	await mount(view, Vector2i(100, 100))
	var puzzle := _puzzle("windmill")
	view.show_puzzle(puzzle)
	var reveal := await _reveal(puzzle, _done(puzzle))
	reveal.take_over(view)
	return [view, reveal]


## The meshes shown on the view besides the board and the tray and the pieces.
func _fading(view: View) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in view.get_children():
		if node is MeshInstance3D and node != view.board and node != view.tray and not node in view.pieces:
			if (node as MeshInstance3D).visible:
				out.append(node)
	return out


## How far the color is from the ink to the cream, 0 to 1, by its red.
func _gone(mesh: MeshInstance3D) -> float:
	var paint := mesh.material_override as BaseMaterial3D
	return inverse_lerp(INK.r, CREAM.r, paint.albedo_color.r)


func test_the_lines_fade_for_about_a_third_of_a_second_with_one_mesh() -> void:
	var both := await _ending()
	var view: View = both[0]
	var reveal: Reveal = both[1]
	# The rise begins at 0.95 s.
	reveal.pose(0.9)
	eq(_fading(view).size(), 0, "no second mesh before the rise")
	var before := -0.01
	for t: float in [0.99, 1.1, 1.21]:
		reveal.pose(t)
		var shown := _fading(view)
		eq(shown.size(), 1, "one mesh of lines at %s s" % t)
		if shown.size() != 1:
			return
		eq(shown[0].cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "and no shadow pass")
		check(_gone(shown[0]) > before and _gone(shown[0]) < 1.0, "fainter at %s s: %.2f" % [t, _gone(shown[0])])
		before = _gone(shown[0])
	reveal.pose(1.35)
	eq(_fading(view).size(), 0, "gone after the fade")


func test_leaving_in_the_middle_of_the_fade_shows_the_lined_board_alone() -> void:
	var both := await _ending()
	var view: View = both[0]
	var reveal: Reveal = both[1]
	var lined := view.board.mesh
	reveal.pose(1.1)
	reveal.leave()
	eq(view.board.mesh, lined, "the lines are on the board again")
	eq(_fading(view).size(), 0, "and nothing over it")
