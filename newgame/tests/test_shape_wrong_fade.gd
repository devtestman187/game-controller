## A piece dropped in a wrong place: its X stands for 2 s, then fades in 0.4 s while the piece turns see-through and
## reddish. Playing alone and on both boards of a match, each piece by its own play time.
extends "res://tests/shape_big_case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const BoardNode := preload("res://scripts/shape/shape_board_node.gd")
const Crosses := preload("res://scripts/shape/shape_crosses.gd")
const Look := preload("res://scripts/shape/shape_wrong_look.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Library := preload("res://tools/puzzle_library.gd")
const Readability := preload("res://tests/readability.gd")
const Vision := preload("res://tests/color_vision.gd")

const STEP_S := 0.05
const CLOSE := 0.001
## What is no text has to stand out this much (WCAG 2.1, 1.4.11).
const LEAST_CONTRAST := 3.0
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const ON := GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Playing alone, the windmill, with the pieces put down wrong here.
func _alone(wrong: Array[int]) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.phone = true
	scene.tv = false
	await mount(scene, Vector2i(956, 440))
	scene.set_process(false)
	scene.start(Loader.new().load_puzzle("windmill"))
	for piece in wrong:
		_put_wrong(scene.game.board, piece)
	scene.show_state()
	return scene


func _put_wrong(board: Board, piece: int) -> void:
	board.lies[piece].state = Lie.State.WRONG
	board.lies[piece].pos = board.frames.board_frame.get_center() + Vector2(8.0 * piece - 20.0, 0)


func _play(scene: Scene, seconds: float) -> void:
	for i in roundi(seconds / STEP_S):
		scene._process(STEP_S)


func _play_match(game: Match, view: BigView, seconds: float) -> void:
	var still: Array[Controls] = []
	for player in game.player_count():
		still.append(Controls.new())
	for i in roundi(seconds / STEP_S):
		game.step(STEP_S, still)
		view.show_match(game, STEP_S)


## X: how strong the piece's X is, -1 without one. Piece: how far it has changed, 0 in its own paint.
func _check_look(node: BoardNode, crosses: Crosses, piece: int, want: Vector2, when: String) -> void:
	var at := crosses.pieces.find(piece)
	var strength := crosses.strengths[at] if at >= 0 else -1.0
	check(absf(strength - want.x) < CLOSE, "%s: X %s, want %s" % [when, strength, want.x])
	var shape := node.pieces[piece]
	var changed := shape.material_override != null
	var gone: float = shape.get_instance_shader_parameter(Look.GONE) if changed else 0.0
	check(absf(gone - want.y) < CLOSE, "%s: piece changed %s, want %s" % [when, gone, want.y])
	eq(shape.cast_shadow, OFF if want.y > 0.0 else ON, when + ": its shadow")


func _check_alone(scene: Scene, piece: int, want: Vector2, when: String) -> void:
	_check_look(scene.view, scene.marks.crosses, piece, want, when)


## Half way is 2.0 + 0.4 / 2 = 2.2 s.
func test_alone_the_x_stands_two_seconds_and_then_fades_into_the_piece() -> void:
	var scene := await _alone([1])
	_check_alone(scene, 1, Vector2(1, 0), "as it is dropped")
	_play(scene, 1.95)
	_check_alone(scene, 1, Vector2(1, 0), "at 1.95 s")
	_play(scene, 0.25)
	_check_alone(scene, 1, Vector2(0.5, 0.5), "at 2.2 s")
	check(scene.marks.crosses.visible, "half an X is drawn")
	_play(scene, 0.25)
	_check_alone(scene, 1, Vector2(0, 1), "at 2.45 s")
	check(not scene.marks.crosses.visible, "no X is drawn")
	_play(scene, 8.0)
	_check_alone(scene, 1, Vector2(0, 1), "much later")
	check(has_color(scene.marks.signs.mesh, Shapes.WRONG), "the red line stays")


func test_each_piece_has_its_own_time() -> void:
	var scene := await _alone([1])
	_play(scene, 1.0)
	_put_wrong(scene.game.board, 3)
	_play(scene, 1.2)
	_check_alone(scene, 1, Vector2(0.5, 0.5), "the first at 2.2 s")
	_check_alone(scene, 3, Vector2(1, 0), "the second at 1.2 s")
	_play(scene, 1.0)
	_check_alone(scene, 1, Vector2(0, 1), "the first at 3.2 s")
	_check_alone(scene, 3, Vector2(0.5, 0.5), "the second at 2.2 s")


func test_picked_up_it_has_its_own_color_at_once_and_dropped_wrong_again_a_new_x() -> void:
	var scene := await _alone([1])
	_play(scene, 3.0)
	_check_alone(scene, 1, Vector2(0, 1), "see-through")
	var board := scene.game.board
	var lie := board.lies[1]
	lie.state = Lie.State.HELD
	board.held = 1
	board.pointer = lie.pos
	scene.show_state()
	check(scene.view.pieces[1].material_override == null, "its own color in the hand")
	eq(scene.marks.crosses.pieces.size(), 0, "no X in the hand")
	board.held = -1
	lie.state = Lie.State.WRONG
	scene.show_state()
	_check_alone(scene, 1, Vector2(1, 0), "dropped again")
	_play(scene, 2.2)
	_check_alone(scene, 1, Vector2(0.5, 0.5), "2.2 s later")


func test_only_a_wrong_piece_changes() -> void:
	for state: Lie.State in [Lie.State.LOOSE, Lie.State.LOCKED, Lie.State.ON_SHELF]:
		var scene := await _alone([1])
		_play(scene, 3.0)
		scene.game.board.lies[1].state = state
		_play(scene, 3.0)
		_check_alone(scene, 1, Vector2(-1, 0), "state %d" % state)


func test_a_pause_does_not_count() -> void:
	var scene := await _alone([1])
	_play(scene, 1.95)
	scene.paused = true
	_play(scene, 5.0)
	scene.show_state()
	_check_alone(scene, 1, Vector2(1, 0), "paused")
	scene.paused = false
	_play(scene, 0.25)
	_check_alone(scene, 1, Vector2(0.5, 0.5), "0.25 s after the pause")


func test_time_up_gives_the_piece_its_color_back() -> void:
	var scene := await _alone([1])
	_play(scene, 3.0)
	_check_alone(scene, 1, Vector2(0, 1), "see-through")
	scene.game.time_left_s = STEP_S / 2.0
	_play(scene, 1.0)
	eq(scene.game.phase, Round.Phase.TIME_UP, "over")
	check(scene.view.pieces[1].material_override == null, "its own color under the card")
	check(not scene.marks.crosses.is_visible_in_tree(), "no X")


func test_a_match_fades_each_board_by_itself_and_stops_at_its_end() -> void:
	var layout := layout_for(TV, 2)
	var game := new_match(layout)
	var view := view_of(game, layout)
	_put_wrong(game.boards[0], 1)
	_play_match(game, view, 1.0)
	_put_wrong(game.boards[1], 2)
	_play_match(game, view, 1.2)
	_check_look(view.boards[0], view.marks[0].crosses, 1, Vector2(0.5, 0.5), "left at 2.2 s")
	_check_look(view.boards[1], view.marks[1].crosses, 2, Vector2(1, 0), "right at 1.2 s")
	_check_look(view.boards[1], view.marks[1].crosses, 1, Vector2(-1, 0), "the left one's twin")
	_play_match(game, view, 2.0)
	_check_look(view.boards[0], view.marks[0].crosses, 1, Vector2(0, 1), "left at 4.2 s")
	_check_look(view.boards[1], view.marks[1].crosses, 2, Vector2(0, 1), "right at 3.2 s")
	check(has_color(view.marks[0].wrong.mesh, Shapes.WRONG), "the red line stays")
	game.time_left_s = STEP_S / 2.0
	_play_match(game, view, STEP_S)
	eq(game.phase, Match.Phase.OVER, "over")
	for side in 2:
		_check_look(view.boards[side], view.marks[side].crosses, side + 1, Vector2(0, 0), "side %d at the end" % side)


## A side that is wholly away stops the match.
func test_waiting_for_a_side_that_is_away_does_not_count() -> void:
	var layout := layout_for(TV, 2)
	var game := new_match(layout)
	var view := view_of(game, layout)
	_put_wrong(game.boards[0], 1)
	_play_match(game, view, 1.95)
	game.leave(1)
	game.leave(3)
	_play_match(game, view, 3.0)
	_check_look(view.boards[0], view.marks[0].crosses, 1, Vector2(1, 0), "waiting")
	game.come_back(1)
	_play_match(game, view, 0.25)
	_check_look(view.boards[0], view.marks[0].crosses, 1, Vector2(0.5, 0.5), "0.25 s later")


func test_fading_builds_no_mesh_and_what_stands_writes_nothing() -> void:
	var layout := layout_for(TV, 2)
	var game := new_match(layout)
	var view := view_of(game, layout)
	_put_wrong(game.boards[0], 1)
	_play_match(game, view, 1.0)
	var signs := view.marks[0]
	var meshes: Array[Mesh] = [signs.wrong.mesh, signs.crosses.multimesh.mesh, view.boards[0].pieces[1].mesh]
	eq(signs.crosses.writes, 1, "the X was written once")
	_play_match(game, view, 1.2)
	check(signs.crosses.writes > 1, "it fades")
	_play_match(game, view, 1.0)
	var writes := signs.crosses.writes
	_play_match(game, view, 1.0)
	eq(signs.crosses.writes, writes, "nothing written once it is gone")
	eq([signs.wrong.mesh, signs.crosses.multimesh.mesh, view.boards[0].pieces[1].mesh] as Array[Mesh], meshes, "meshes")


func test_all_boards_and_signs_share_the_one_paint() -> void:
	var scene := await _alone([1, 3])
	_play(scene, 3.0)
	eq(scene.view.pieces[1].material_override, scene.view.pieces[3].material_override, "both pieces")
	eq(scene.marks.crosses.multimesh.mesh.surface_get_material(0), scene.view.pieces[1].material_override, "and the X")


static func _contrast(a: Color, b: Color) -> float:
	var x := Readability._lum(a)
	var y := Readability._lum(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)


## To every kind of eye the red line stands out of the board, and the board's own lines show through every piece. The
## sets of Colorblind mode change the players' colors only, so this one line has to do in all of them.
func test_a_see_through_piece_is_told_from_the_board_by_its_line_and_the_boards_lines_under_it() -> void:
	var kinds: Array[String] = ["normal"]
	kinds.append_array(Vision.KINDS)
	var colors: Array[Color] = []
	for puzzle in Library.read("res://data/shape").puzzles:
		for piece in puzzle.pieces:
			if not colors.has(piece.color):
				colors.append(piece.color)
	check(colors.size() >= 10, "%d piece colors" % colors.size())
	for kind in kinds:
		var eye := func(color: Color) -> Color: return color if kind == "normal" else Vision.seen(color, kind)
		var line: Color = eye.call(Shapes.WRONG)
		var on_board := _contrast(line, eye.call(Kit.CREAM))
		print("WRONG-LINE %s: %.2f to 1 on the board" % [kind, on_board])
		check(on_board >= LEAST_CONTRAST, "%s: line on the board %.2f" % [kind, on_board])
		for color in colors:
			var paint := Color(color.lerp(Shapes.WRONG, Look.RED_SHARE), Look.OPACITY)
			var through := _contrast(eye.call(Kit.CREAM.blend(paint)), eye.call(Kit.INK.blend(paint)))
			check(through >= LEAST_CONTRAST, "%s, %s: a board line under it %.2f" % [kind, color.to_html(false), through])
