## The winner's board as the celebration takes it. shape_celebration.gd and the reveal work on playing alone's picture
## (shape_view.gd); this is one in name only, never in the tree, which passes on to one board node of the big screen's
## picture and to its one sun and sky. The camera stays where it is: a glide to the winner would push the other board
## off the screen.
extends "res://scripts/shape/shape_view.gd"

const Node3DBoard := preload("res://scripts/shape/shape_board_node.gd")

var _board: Node3DBoard
var _sun: DirectionalLight3D
var _sky: Environment
var _open := Rect2()


## `open`: the part of the field, from this board's (0, 0), that the fireworks may fill.
func stand_for(board: Node3DBoard,sun: DirectionalLight3D, sky: Environment, open: Rect2) -> void:
	_board = board
	_sun = sun
	_sky = sky
	_open = open
	pieces = board.pieces


func sun_light() -> DirectionalLight3D:
	return _sun


func surroundings() -> Environment:
	return _sky


func show_lines(shown: bool) -> void:
	if is_instance_valid(_board):
		_board.show_lines(shown)


func fade_lines(gone: float) -> void:
	_board.fade_lines(gone)


func come_closer(_weight: float) -> void:
	pass


func close_shows() -> Rect2:
	return _open


func held_from_close() -> Transform3D:
	return Transform3D.IDENTITY
