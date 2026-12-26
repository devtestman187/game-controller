## Several hands on one board's shelf: each hand's frame in its own player's color, and no cell for two of them.
## Players 0 and 2 build on the left board, so they are its hands.
extends "res://tests/shape_big_case.gd"

const Shelf := preload("res://scripts/shape/shape_shelf.gd")

## The darker wood of an empty cell.
const EMPTY := Color("#c9b08d")

var _game: Match
var _view: BigView
var _shelf: Shelf


func _set_up() -> void:
	var layout := layout_for(TV, 2)
	_game = new_match(layout)
	_view = view_of(_game, layout)
	_shelf = _game.boards[0].frames.shelf


func _point(players: Dictionary[int, int]) -> void:
	for player in players:
		_game.hand_of(player).pointer = _shelf.cells[players[player]].get_center()
	_view.show_match(_game, 0.0)


## How many vertices of the left shelf's marks have this color on this cell. Its frame lies on its edge, and the next
## cell's starts 0.014 of a cell further out.
func _painted(color: Color, cell: int) -> int:
	var mesh: Mesh = _view.boards[0].shelf.mesh
	if mesh == null:
		return 0
	var inside := _shelf.cells[cell].grow(_shelf.cell * 0.01)
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var count := 0
	for i in points.size():
		var c := colors[i]
		if Vector3(c.r - color.r, c.g - color.g, c.b - color.b).length() < 0.02 \
				and inside.has_point(Vector2(points[i].x, points[i].z)):
			count += 1
	return count


func _press(players: Array[int]) -> void:
	var controls: Array[Controls] = []
	for player in 4:
		var one := Controls.new()
		one.grab = player in players
		controls.append(one)
	_game.step(0.0, controls)
	_view.show_match(_game, 0.0)


func test_each_hand_frames_its_cell_in_its_players_color() -> void:
	_set_up()
	_point({0: 0, 2: 1})
	var first := looks(4)[0].ink()
	var second := looks(4)[2].ink()
	check(_painted(first, 0) > 0, "the first player's frame on cell 0")
	check(_painted(second, 1) > 0, "the second player's frame on cell 1")
	eq([_painted(first, 1), _painted(second, 0)], [0, 0], "and neither on the other's")


func test_no_frame_stays_after_the_match() -> void:
	_set_up()
	_point({0: 0, 2: 1})
	_game.phase = Match.Phase.OVER
	_view.end(1)
	_view.show_match(_game, 0.0)
	eq([_painted(looks(4)[0].ink(), 0), _painted(looks(4)[2].ink(), 1)], [0, 0], "frames")


func test_two_frames_on_one_cell_are_both_seen() -> void:
	_set_up()
	_point({0: 2, 2: 2})
	check(_painted(looks(4)[0].ink(), 2) > 0, "the first player's")
	check(_painted(looks(4)[2].ink(), 2) > 0, "the second player's")


func test_of_two_hands_on_one_cell_the_first_to_press_gets_its_piece() -> void:
	_set_up()
	_point({0: 2, 2: 2})
	_press([2])
	eq(_game.hand_of(2).held, _shelf.pieces[2], "who pressed has it")
	var board := _game.boards[0]
	var moved := board.cell_for(0)
	check(moved != 2 and moved >= 0, "the other's frame moves on: %d" % moved)
	check(_painted(EMPTY, 2) > 0, "an empty cell")
	eq(_painted(looks(4)[0].ink(), 2), 0, "no frame left on it")
	check(_painted(looks(4)[0].ink(), moved) > 0, "framed where it went")


## The train's one board has its shelf beside it, two cells wide: too narrow for four in a row. A toy is 8.8 units wide
## and 11.5 high, so two of them are apart with 8.8 between their feet across or 11.5 down.
func test_four_winners_in_a_narrow_shelf_stand_clear_of_each_other() -> void:
	var layout := layout_for(TV, 1, "train")
	var game := new_match(layout, [0, 0, 0, 0], "train")
	var view := view_of(game, layout)
	check(not layout.shelf_below, "beside")
	game.phase = Match.Phase.OVER
	view.end(0)
	view.show_match(game, 0.1)
	for piece in view.boards[0].pieces:
		piece.visible = false
	for i in 40:
		view.show_match(game, 0.1)
	for a in 4:
		check(game.boards[0].frames.tray_frame.has_point(view.hands[a].toy.spot()), "toy %d in the shelf" % a)
		for b in range(a + 1, 4):
			var apart := (view.hands[a].toy.spot() - view.hands[b].toy.spot()).abs()
			check(apart.x > 8.7 or apart.y > 11.4, "toys %d and %d: %s apart" % [a, b, apart])


func test_two_presses_at_once_take_two_pieces() -> void:
	_set_up()
	_point({0: 2, 2: 2})
	_press([0, 2])
	eq(_game.hand_of(0).held, _shelf.pieces[2], "the lower seat has the cell's piece")
	var other := _game.hand_of(2).held
	check(other >= 0 and other != _shelf.pieces[2], "the other has another: %d" % other)
