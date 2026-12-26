## What the toys of the big screen do as the match goes: right, wrong and put down once each, then at the end the
## winners cheer and the others clap. When the celebration takes a board over, its toys go on in the tray.
extends "res://tests/shape_big_case.gd"

const Moments := preload("res://scripts/shape/worker_moments.gd")
const Faces := preload("res://scripts/shape/worker_faces.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")

const FRAME_S := 0.05


func _set_up(sides: Array[int] = [0, 1, 0, 1]) -> Array:
	var game := new_match(null, sides)
	var view := view_of(game, null)
	view.show_match(game, FRAME_S)
	return [game, view]


static func _run(view: BigView, game: Match, seconds: float) -> void:
	for i in roundi(seconds / FRAME_S):
		view.show_match(game, FRAME_S)


func test_each_happening_of_a_hand_is_shown_once() -> void:
	var set_up := _set_up()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	var toy := view.hands[0].toy
	for row: Array in [[Hand.Happening.PLACED, Faces.Face.DELIGHTED], [Hand.Happening.WRONG, Faces.Face.OOPS]]:
		game.hand_of(0).note(row[0])
		_run(view, game, 0.2)
		eq(toy.moments.face, row[1], "shown")
		_run(view, game, 1.0)
		check(toy.moments.face != row[1], "over")
		_run(view, game, 1.0)
		check(toy.moments.face != row[1], "not again")


## Which arms each of the four players' toys has after the end with this winner.
func _arms(sides: Array[int], winner: int) -> Array:
	var set_up := _set_up(sides)
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	game.phase = Match.Phase.OVER
	view.end(winner)
	_run(view, game, 0.3)
	var out: Array = []
	for player in 4:
		check(seen(view.hands[player].toy, view), "toy %d is there" % player)
		check(not seen(view.hands[player].dot, view), "no dot %d" % player)
		out.append(view.hands[player].toy.moments.arms)
	return out


func test_the_winners_cheer_and_the_others_clap() -> void:
	var cheer := Moments.Arms.RAISED
	var clap := Moments.Arms.CLAP
	eq(_arms([0, 1, 0, 1], 0), [cheer, clap, cheer, clap], "left wins")
	eq(_arms([0, 1, 0, 1], 1), [clap, cheer, clap, cheer], "right wins")
	eq(_arms([0, 1, 0, 1], Match.NOBODY), [clap, clap, clap, clap], "a draw")
	eq(_arms([0, 0, 0, 0], 0), [cheer, cheer, cheer, cheer], "one board finished")


func test_the_toys_of_a_board_the_celebration_took_go_to_its_tray() -> void:
	var set_up := _set_up()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	game.phase = Match.Phase.OVER
	view.end(0)
	_run(view, game, 0.1)
	# The celebration shows its own picture in the flat pieces' place.
	for piece in view.boards[0].pieces:
		piece.visible = false
	_run(view, game, 0.5)
	var tray := game.boards[0].frames.tray_frame
	for player in 4:
		var toy := view.hands[player].toy
		check(seen(toy, view), "toy %d" % player)
		eq(tray.has_point(toy.spot()), player % 2 == 0, "toy %d in the tray at %s" % [player, toy.spot()])


func test_a_new_picture_starts_without_an_end() -> void:
	var set_up := _set_up()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	view.end(0)
	view.build(game, _whole(2, TV), TV, looks(4))
	view.show_match(game, FRAME_S)
	for player in 4:
		eq(view.hands[player].toy.moments.arms, Moments.Arms.HOLD, "toy %d" % player)
