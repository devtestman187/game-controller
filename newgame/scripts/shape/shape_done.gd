## What the ending step is handed about a finished picture.
extends RefCounted

const Round := preload("res://scripts/shape/shape_round.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Placed := preload("res://scripts/shape/shape_placed.gd")
const Same := preload("res://scripts/shape/shape_done.gd")

var puzzle_id: String
## In the order they were placed.
var pieces: Array[Placed] = []
## Whose board: the player's number, from 0.
var player: int
var color: Color


static func of(game: Round, of_player: int, player_color: Color) -> Same:
	return of_board(game.board, of_player, player_color)


## The same for one board of a match.
static func of_board(board: Board, of_player: int, player_color: Color) -> Same:
	var out := Same.new()
	out.puzzle_id = board.puzzle.id
	out.player = of_player
	out.color = player_color
	for i in board.placed_order:
		var lie := board.lies[i]
		out.pieces.append(Placed.new(board.puzzle.pieces[i], lie.pos, lie.angle_deg))
	return out
